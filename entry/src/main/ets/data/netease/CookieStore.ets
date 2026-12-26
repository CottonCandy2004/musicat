import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';

const STORE_NAME: string = 'netease_cookies';

// 从服务器接收的动态字段（os/appver 固定写死，不进循环）
const FIELDS: string[] = ['MUSIC_U', '__csrf'];

export class CookieStore {
  private static async getPrefs(): Promise<preferences.Preferences> {
    const ctx = AppStorage.get<common.UIAbilityContext>('abilityContext')!;
    return preferences.getPreferences(ctx, STORE_NAME);
  }

  // 解析 Set-Cookie 响应头，存储感兴趣的字段
  static async save(setCookieHeader: string): Promise<void> {
    const prefs = await CookieStore.getPrefs();
    // Set-Cookie 可能是逗号分隔的多个，每个格式为 "key=value; Path=/; ..."
    const parts = setCookieHeader.split(',');
    for (const part of parts) {
      const segment = part.trim().split(';')[0].trim();
      const eqIdx = segment.indexOf('=');
      if (eqIdx < 0) { continue; }
      const name = segment.substring(0, eqIdx).trim();
      const value = segment.substring(eqIdx + 1).trim();
      if (FIELDS.includes(name)) {
        await prefs.put(name, value);
      }
    }
    // os / appver 固定值，首次写入
    await prefs.put('os', 'ios');
    await prefs.put('appver', '9.0.65');
    await prefs.flush();
  }

  // 拼成 Cookie: MUSIC_U=xxx; __csrf=yyy; os=ios; appver=9.0.65 格式
  static async load(): Promise<string> {
    const prefs = await CookieStore.getPrefs();
    const pairs: string[] = [];
    for (const key of FIELDS) {
      const val = prefs.getSync(key, '') as string;
      if (val.length > 0) {
        pairs.push(`${key}=${val}`);
      }
    }
    pairs.push('os=ios');
    pairs.push('appver=9.0.65');
    return pairs.join('; ');
  }

  static async clear(): Promise<void> {
    const prefs = await CookieStore.getPrefs();
    for (const key of FIELDS) {
      await prefs.delete(key);
    }
    await prefs.flush();
  }

  static async isLoggedIn(): Promise<boolean> {
    const prefs = await CookieStore.getPrefs();
    const val = prefs.getSync('MUSIC_U', '') as string;
    return val.length > 0;
  }

  static async getCsrf(): Promise<string> {
    const prefs = await CookieStore.getPrefs();
    return prefs.getSync('__csrf', '') as string;
  }

  // 直接写入 MUSIC_U 和可选的 __csrf（Cookie 登录用）
  static async setMusicU(musicU: string, csrf: string): Promise<void> {
    const prefs = await CookieStore.getPrefs();
    await prefs.put('MUSIC_U', musicU.trim());
    if (csrf.length > 0) {
      await prefs.put('__csrf', csrf.trim());
    }
    await prefs.flush();
  }

  // 生成并持久化 52 位大写十六进制设备 ID（对应 go-musicfox 的 sDeviceId）
  static async getSDeviceId(): Promise<string> {
    const prefs = await CookieStore.getPrefs();
    const existing = prefs.getSync('_sDeviceId', '') as string;
    if (existing.length === 52) { return existing; }
    const chars = '0123456789ABCDEF';
    let id = '';
    for (let i = 0; i < 52; i++) {
      id += chars.charAt(Math.floor(Math.random() * 16));
    }
    await prefs.put('_sDeviceId', id);
    await prefs.flush();
    return id;
  }
}
