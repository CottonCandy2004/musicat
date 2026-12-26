import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { NeteaseRepository, QrLoginResult, QrCheckResult } from '../../data/netease/NeteaseRepository';
import { CookieStore } from '../../data/netease/CookieStore';
import { NeteaseUser } from '../model/NeteaseUser';
import { Logger } from '../../common/Logger';

const USER_PREF_NAME: string = 'netease_user';

export type QrStatus = 'waiting' | 'scanned' | 'confirmed' | 'expired' | 'error';

export class NeteaseAuthService {
  static async startQrLogin(): Promise<QrLoginResult> {
    return NeteaseRepository.getQrKey();
  }

  // 直接用浏览器 Cookie 登录（绕过 QR 风控）
  // 支持粘贴完整 Cookie 字符串（含 MUSIC_U=... __csrf=...）或单独的 MUSIC_U 值
  static async loginWithCookieStr(input: string): Promise<boolean> {
    try {
      let musicU = input.trim();
      let csrf = '';
      if (musicU.includes('MUSIC_U=')) {
        const mu = musicU.match(/MUSIC_U=([^;]+)/);
        musicU = mu ? mu[1].trim() : '';
        const cs = input.match(/__csrf=([^;]+)/);
        csrf = cs ? cs[1].trim() : '';
      }
      if (musicU.length === 0) { return false; }
      await CookieStore.setMusicU(musicU, csrf);
      const body = await NeteaseRepository.getUserAccount();
      await NeteaseAuthService.saveUserFromBody(body);
      return true;
    } catch (e) {
      Logger.warn(`loginWithCookieStr error: ${e}`);
      await CookieStore.clear();
      return false;
    }
  }

  static async pollQrStatus(qrKey: string): Promise<QrStatus> {
    try {
      const result: QrCheckResult = await NeteaseRepository.checkQr(qrKey);
      const code = result.code;
      const body = result.body;
      if (code === 801) { return 'waiting'; }
      if (code === 802) { return 'scanned'; }
      if (code === 800) { return 'expired'; }
      if (code === 803 || code === 200) {
        // 登录成功，保存用户信息
        await NeteaseAuthService.saveUserFromBody(body);
        return 'confirmed';
      }
      return 'error';
    } catch (e) {
      Logger.warn(`pollQrStatus error: ${e}`);
      return 'error';
    }
  }

  private static async saveUserFromBody(body: Record<string, Object>): Promise<void> {
    try {
      const profile = body['profile'] as Object as Record<string, Object> | undefined;
      const user = new NeteaseUser();
      if (profile) {
        user.uid = `${profile['userId'] ?? ''}`;
        user.nickname = `${profile['nickname'] ?? ''}`;
        user.avatarUrl = `${profile['avatarUrl'] ?? ''}`;
      }
      // 存 preferences
      const ctx = AppStorage.get<common.UIAbilityContext>('abilityContext')!;
      const prefs = await preferences.getPreferences(ctx, USER_PREF_NAME);
      await prefs.put('uid', user.uid);
      await prefs.put('nickname', user.nickname);
      await prefs.put('avatarUrl', user.avatarUrl);
      await prefs.flush();
      // 写 AppStorage 触发 UI 刷新（uid 非空 = 已登录）
      AppStorage.setOrCreate<NeteaseUser>('neteaseUser', user);
    } catch (e) {
      Logger.warn(`saveUserFromBody error: ${e}`);
    }
  }

  static async restoreSession(): Promise<void> {
    // App 启动时从 preferences 恢复用户信息（如已登录）
    try {
      const loggedIn = await CookieStore.isLoggedIn();
      if (!loggedIn) { return; }
      const ctx = AppStorage.get<common.UIAbilityContext>('abilityContext')!;
      const prefs = await preferences.getPreferences(ctx, USER_PREF_NAME);
      const user = new NeteaseUser();
      user.uid = prefs.getSync('uid', '') as string;
      user.nickname = prefs.getSync('nickname', '') as string;
      user.avatarUrl = prefs.getSync('avatarUrl', '') as string;
      AppStorage.setOrCreate<NeteaseUser>('neteaseUser', user);
    } catch (e) {
      Logger.warn(`restoreSession error: ${e}`);
    }
  }

  static async logout(): Promise<void> {
    await CookieStore.clear();
    // uid 置空表示未登录（空串 sentinel）
    AppStorage.setOrCreate<NeteaseUser>('neteaseUser', new NeteaseUser());
  }

  static async isLoggedIn(): Promise<boolean> {
    return CookieStore.isLoggedIn();
  }
}
