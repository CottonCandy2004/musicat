import { Song } from '../../domain/model/Song';

@CustomDialog
export struct TagEditDialog {
  controller: CustomDialogController = new CustomDialogController({ builder: TagEditDialog });
  song: Song = new Song();
  @State title: string = '';
  @State artist: string = '';
  @State album: string = '';
  onConfirm: (title: string, artist: string, album: string) => void = () => {};

  aboutToAppear(): void {
    this.title = this.song.title;
    this.artist = this.song.artist;
    this.album = this.song.album;
  }

  build() {
    Column({ space: 12 }) {
      Text('编辑标签').fontSize(18).fontWeight(FontWeight.Bold);
      TextInput({ text: this.title, placeholder: '标题' })
        .onChange((v: string) => { this.title = v; });
      TextInput({ text: this.artist, placeholder: '艺术家' })
        .onChange((v: string) => { this.artist = v; });
      TextInput({ text: this.album, placeholder: '专辑' })
        .onChange((v: string) => { this.album = v; });
      Row({ space: 16 }) {
        Button('取消').layoutWeight(1).backgroundColor('#ccc')
          .onClick(() => this.controller.close());
        Button('保存').layoutWeight(1)
          .onClick(() => {
            this.onConfirm(this.title, this.artist, this.album);
            this.controller.close();
          });
      }.width('100%');
    }
    .padding(20).width('90%');
  }
}
