import { Song } from '../domain/model/Song';

@Component
export struct SongList {
  @Prop songs: Song[];
  onPlay: (index: number) => void = () => {};
  onLongPress: (song: Song) => void = () => {};

  build() {
    List({ space: 4 }) {
      ForEach(this.songs, (item: Song, index: number) => {
        ListItem() {
          Row() {
            if (item.coverUrl.length > 0) {
              Image(item.coverUrl)
                .width(44).height(44).borderRadius(4)
                .objectFit(ImageFit.Cover)
                .margin({ right: 10 });
            } else {
              Column()
                .width(44).height(44).borderRadius(4)
                .backgroundColor('#dcdcdc')
                .margin({ right: 10 });
            }
            Column() {
              Text(item.title).fontSize(16).fontColor('#222').maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis });
              Text(`${item.artist} · ${item.album}`).fontSize(12).fontColor('#888').maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis });
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1);
            Text(item.source === 'netease' ? '云' : '本')
              .fontSize(10).fontColor('#fff')
              .backgroundColor(item.source === 'netease' ? '#e60026' : '#3a7afe')
              .borderRadius(4).padding({ left: 5, right: 5, top: 2, bottom: 2 });
          }
          .width('100%').padding({ left: 16, right: 16, top: 10, bottom: 10 });
        }
        .onClick(() => this.onPlay(index))
        .gesture(LongPressGesture().onAction((_event: GestureEvent) => { this.onLongPress(item); }));
      }, (item: Song) => item.id);
    }
    .width('100%').layoutWeight(1);
  }
}
