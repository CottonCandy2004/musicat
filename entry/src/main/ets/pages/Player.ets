import { router } from '@kit.ArkUI';
import { PlayerState } from '../domain/model/PlayerState';
import { PlayState } from '../common/Types';
import { PlayerService } from '../domain/service/PlayerService';

@Entry
@Component
struct Player {
  @StorageLink('playerState') ps: PlayerState = new PlayerState();

  private fmt(ms: number): string {
    const total: number = Math.floor(ms / 1000);
    const m: number = Math.floor(total / 60);
    const s: number = total % 60;
    return `${m}:${s < 10 ? '0' : ''}${s}`;
  }

  build() {
    Column() {
      // 顶部返回
      Row() {
        Button('∨ 收起').backgroundColor(Color.Transparent).fontColor('#222')
          .onClick(() => { router.back(); });
        Blank();
      }.width('100%').padding(12);

      // 封面
      if (this.ps.current !== null && this.ps.current.coverUrl.length > 0) {
        Image(this.ps.current.coverUrl)
          .width(220).height(220).borderRadius(12)
          .objectFit(ImageFit.Cover)
          .margin({ top: 24, bottom: 24 });
      } else {
        Column()
          .width(220).height(220).borderRadius(12)
          .backgroundColor('#dcdcdc').margin({ top: 24, bottom: 24 });
      }

      // 歌名 + 艺术家
      Text(this.ps.current !== null ? this.ps.current.title : '未在播放')
        .fontSize(22).fontWeight(FontWeight.Bold);
      Text(this.ps.current !== null ? this.ps.current.artist : '')
        .fontSize(15).fontColor('#888').margin({ top: 8 });

      // 进度条
      Row() {
        Text(this.fmt(this.ps.positionMs)).fontSize(12).fontColor('#888');
        Slider({
          value: this.ps.positionMs,
          min: 0,
          max: this.ps.durationMs > 0 ? this.ps.durationMs : 1,
        })
          .layoutWeight(1)
          .onChange((v: number, mode: SliderChangeMode) => {
            if (mode === SliderChangeMode.End) {
              PlayerService.get().seekTo(v);
            }
          });
        Text(this.fmt(this.ps.durationMs)).fontSize(12).fontColor('#888');
      }.width('90%').margin({ top: 32 });

      // 播放控制
      Row({ space: 24 }) {
        Button('⏮').fontSize(28).backgroundColor(Color.Transparent).fontColor('#222')
          .onClick(() => { PlayerService.get().prev(); });
        Button(this.ps.state === PlayState.PLAYING ? '⏸' : '▶')
          .fontSize(36).backgroundColor(Color.Transparent).fontColor('#222')
          .onClick(() => { PlayerService.get().togglePlayPause(); });
        Button('⏭').fontSize(28).backgroundColor(Color.Transparent).fontColor('#222')
          .onClick(() => { PlayerService.get().next(); });
      }.margin({ top: 32 });

      // 音量
      Row() {
        Text('音量').fontSize(12).fontColor('#888');
        Slider({ value: this.ps.volume * 100, min: 0, max: 100 })
          .layoutWeight(1)
          .onChange((v: number) => { PlayerService.get().setVolume(v / 100); });
      }.width('90%').margin({ top: 24 });
    }
    .width('100%').height('100%').padding({ top: 24 })
    .alignItems(HorizontalAlign.Center);
  }
}
