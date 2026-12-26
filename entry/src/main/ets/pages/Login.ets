import { router } from '@kit.ArkUI';
import { NeteaseAuthService, QrStatus } from '../domain/service/NeteaseAuthService';
import { QrLoginResult } from '../data/netease/NeteaseRepository';
import { Logger } from '../common/Logger';

type LoginMode = 'qr' | 'cookie';

@Entry
@Component
struct LoginPage {
  @State qrUrl: string = '';
  @State status: QrStatus = 'waiting';
  @State loginMode: LoginMode = 'qr';
  @State cookieInput: string = '';
  @State cookieStatus: string = '';
  @State cookieLoading: boolean = false;
  private qrKey: string = '';
  private timer: number = -1;

  async aboutToAppear(): Promise<void> {
    await this.startLogin();
  }

  aboutToDisappear(): void {
    if (this.timer >= 0) {
      clearInterval(this.timer);
      this.timer = -1;
    }
  }

  private async startLogin(): Promise<void> {
    if (this.timer >= 0) {
      clearInterval(this.timer);
    }
    this.status = 'waiting';
    this.qrUrl = '';
    try {
      const loginResult: QrLoginResult = await NeteaseAuthService.startQrLogin();
      this.qrKey = loginResult.key;
      this.qrUrl = loginResult.qrUrl;
      this.timer = setInterval(() => {
        this.poll();
      }, 2000);
    } catch (_e) {
      Logger.warn(`startLogin error: ${_e}`);
      this.status = 'error';
    }
  }

  private poll(): void {
    NeteaseAuthService.pollQrStatus(this.qrKey).then((s: QrStatus) => {
      this.status = s;
      if (s === 'confirmed') {
        clearInterval(this.timer);
        this.timer = -1;
        router.back();
      } else if (s === 'expired' || s === 'error') {
        clearInterval(this.timer);
        this.timer = -1;
      }
    }).catch(() => {});
  }

  private async submitCookieLogin(): Promise<void> {
    const val = this.cookieInput.trim();
    if (val.length === 0) {
      this.cookieStatus = '请粘贴 MUSIC_U 值';
      return;
    }
    this.cookieLoading = true;
    this.cookieStatus = '验证中…';
    const ok = await NeteaseAuthService.loginWithCookieStr(val);
    this.cookieLoading = false;
    if (ok) {
      router.back();
    } else {
      this.cookieStatus = 'Cookie 无效或已过期，请重新获取';
    }
  }

  private statusText(): string {
    if (this.status === 'waiting') { return '等待扫码…'; }
    if (this.status === 'scanned') { return '已扫码，请在手机上确认'; }
    if (this.status === 'confirmed') { return '登录成功！'; }
    if (this.status === 'expired') { return '二维码已过期'; }
    return '出现错误，请重试';
  }

  @Builder
  buildQrMode() {
    if (this.qrUrl.length > 0) {
      QRCode(this.qrUrl)
        .width(220).height(220);
    } else {
      Column()
        .width(220).height(220)
        .backgroundColor('#f0f0f0')
        .justifyContent(FlexAlign.Center);
    }

    Text(this.statusText())
      .fontSize(14).fontColor('#666');

    if (this.status === 'expired' || this.status === 'error') {
      Button('刷新二维码')
        .onClick(() => { this.startLogin().catch(() => {}); });
    }

    Text('或使用 Cookie 登录')
      .fontSize(13).fontColor('#3a7afe')
      .onClick(() => {
        if (this.timer >= 0) {
          clearInterval(this.timer);
          this.timer = -1;
        }
        this.loginMode = 'cookie';
      });
  }

  @Builder
  buildCookieMode() {
    Text('在浏览器登录后，F12 → Application → Cookies → music.163.com\n复制完整 Cookie 字符串粘贴到此处')
      .fontSize(13).fontColor('#555')
      .textAlign(TextAlign.Start);

    TextArea({ placeholder: '_ntes_nuid=...; MUSIC_U=...; __csrf=...', text: this.cookieInput })
      .onChange((val: string) => { this.cookieInput = val; })
      .width('100%')
      .height(100)
      .fontSize(12);

    if (this.cookieStatus.length > 0) {
      Text(this.cookieStatus)
        .fontSize(13)
        .fontColor(this.cookieStatus.includes('成功') ? '#2a9d2a' : '#d94f4f');
    }

    Button(this.cookieLoading ? '验证中…' : '确认登录')
      .enabled(!this.cookieLoading)
      .onClick(() => { this.submitCookieLogin().catch(() => {}); });

    Text('返回扫码登录')
      .fontSize(13).fontColor('#3a7afe')
      .onClick(() => {
        this.loginMode = 'qr';
        this.startLogin().catch(() => {});
      });
  }

  build() {
    Column({ space: 20 }) {
      Text('登录网易云音乐')
        .fontSize(18).fontWeight(FontWeight.Bold);

      if (this.loginMode === 'qr') {
        this.buildQrMode();
      } else {
        this.buildCookieMode();
      }

      Button('返回')
        .backgroundColor(Color.Transparent)
        .fontColor('#3a7afe')
        .onClick(() => { router.back(); });
    }
    .width('100%').height('100%')
    .justifyContent(FlexAlign.Center)
    .padding(32);
  }
}
