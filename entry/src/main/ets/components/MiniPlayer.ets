import { router } from '@kit.ArkUI';
import { PlayerState } from '../domain/model/PlayerState';
import { PlayState } from '../common/Types';
import { PlayerService } from '../domain/service/PlayerService';

@Component
export struct MiniPlayer {
  @StorageLink('playerState') ps: PlayerState = new PlayerState();

  build() {
    if (this.ps.current !== null) {
      Row() {
        if (this.ps.current.coverUrl.length > 0) {
          Image(this.ps.current.coverUrl)
            .width(40).height(40).borderRadius(4)
            .objectFit(ImageFit.Cover)
            .margin({ right: 10 });
        } else {
          Column()
            .width(40).height(40).borderRadius(4)
            .backgroundColor('#dcdcdc')
            .margin({ right: 10 });
        }
        Column() {
          Text(this.ps.current.title).fontSize(14).fontColor('#222').maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis });
          Text(this.ps.current.artist).fontSize(11).fontColor('#888').maxLines(1);
        }
        .alignItems(HorizontalAlign.Start).layoutWeight(1)
        .onClick(() => { router.pushUrl({ url: 'pages/Player' }); });

        Button(this.ps.state === PlayState.PLAYING ? '⏸' : '▶')
          .fontSize(18).backgroundColor(Color.Transparent).fontColor('#222')
          .onClick(() => { PlayerService.get().togglePlayPause(); });
        Button('⏭').fontSize(18).backgroundColor(Color.Transparent).fontColor('#222')
          .onClick(() => { PlayerService.get().next(); });
      }
      .width('100%').height(56).padding({ left: 16, right: 16 })
      .backgroundColor('#f3f3f3').border({ width: { top: 1 }, color: '#e0e0e0' });
    }
  }
}
