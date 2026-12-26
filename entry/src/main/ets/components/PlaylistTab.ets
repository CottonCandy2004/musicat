import { promptAction } from '@kit.ArkUI';
import { Playlist } from '../domain/model/Playlist';
import { Song } from '../domain/model/Song';
import { PlaylistService } from '../domain/service/PlaylistService';
import { PlayerService } from '../domain/service/PlayerService';
import { TextInputDialog } from './dialogs/TextInputDialog';

@Component
export struct PlaylistTab {
  @State playlists: Playlist[] = [];
  @State selected: Playlist | null = null;
  @State tracks: Song[] = [];
  @State renameTarget: string = '';
  @StorageLink('playlistVersion') @Watch('onVersionChanged') playlistVersion: number = 0;

  onVersionChanged(): void {
    this.refresh().catch(() => {});
  }

  private createDialog: CustomDialogController = new CustomDialogController({
    builder: TextInputDialog({
      title: '新建歌单',
      onConfirm: (name: string) => { this.doCreate(name); },
    }),
    autoCancel: true,
  });

  private renameDialog: CustomDialogController = new CustomDialogController({
    builder: TextInputDialog({
      title: '重命名歌单',
      onConfirm: (name: string) => { this.doRename(name); },
    }),
    autoCancel: true,
  });

  async aboutToAppear(): Promise<void> {
    await this.refresh();
  }

  private async refresh(): Promise<void> {
    this.playlists = await PlaylistService.all();
  }

  private async doCreate(name: string): Promise<void> {
    await PlaylistService.create(name);
    await this.refresh();
    promptAction.showToast({ message: `已创建「${name}」` });
  }

  private async doRename(name: string): Promise<void> {
    if (this.renameTarget.length === 0) { return; }
    await PlaylistService.rename(this.renameTarget, name);
    if (this.selected !== null && this.selected.id === this.renameTarget) {
      this.selected.name = name;
    }
    await this.refresh();
    this.renameTarget = '';
  }

  private async openPlaylist(p: Playlist): Promise<void> {
    this.selected = p;
    this.tracks = await PlaylistService.tracks(p.id);
  }

  private async deletePlaylist(p: Playlist): Promise<void> {
    await PlaylistService.remove(p.id);
    if (this.selected !== null && this.selected.id === p.id) {
      this.selected = null;
      this.tracks = [];
    }
    await this.refresh();
  }

  private async moveTrack(from: number, to: number): Promise<void> {
    if (this.selected === null) { return; }
    this.tracks = await PlaylistService.move(this.selected.id, from, to);
  }

  private async removeTrack(songId: string): Promise<void> {
    if (this.selected === null) { return; }
    await PlaylistService.removeSong(this.selected.id, songId);
    this.tracks = await PlaylistService.tracks(this.selected.id);
  }

  private showPlaylistActions(p: Playlist): void {
    this.renameTarget = p.id;
    ActionSheet.show({
      title: p.name,
      message: '',
      sheets: [
        {
          title: '重命名',
          action: () => { this.renameDialog.open(); }
        },
        {
          title: '删除歌单',
          action: () => {
            this.deletePlaylist(p).catch(() => {});
          }
        },
      ]
    });
  }

  @Builder
  PlaylistListView() {
    Column() {
      Row() {
        Text('我的歌单').fontSize(18).fontWeight(FontWeight.Bold).layoutWeight(1);
        Button('新建').onClick(() => { this.createDialog.open(); });
      }.width('100%').padding(12);

      List({ space: 4 }) {
        ForEach(this.playlists, (p: Playlist) => {
          ListItem() {
            Row() {
              Column() {
                Text(p.name).fontSize(16).fontColor('#222');
                Text(`${p.trackCount} 首`).fontSize(12).fontColor('#888');
              }.alignItems(HorizontalAlign.Start).layoutWeight(1);
            }
            .width('100%').padding({ left: 16, right: 16, top: 10, bottom: 10 });
          }
          .onClick(() => { this.openPlaylist(p).catch(() => {}); })
          .gesture(LongPressGesture().onAction((_event: GestureEvent) => {
            this.showPlaylistActions(p);
          }));
        }, (p: Playlist) => p.id);
      }.layoutWeight(1);
    }.width('100%').height('100%');
  }

  @Builder
  PlaylistDetailView() {
    Column() {
      Row() {
        Button('< 返回').backgroundColor(Color.Transparent).fontColor('#3a7afe')
          .onClick(() => { this.selected = null; });
        Text(this.selected !== null ? this.selected.name : '')
          .fontSize(18).fontWeight(FontWeight.Bold)
          .layoutWeight(1).textAlign(TextAlign.Center);
        Button('播放全部').onClick(() => {
          if (this.tracks.length > 0) {
            PlayerService.get().playQueue(this.tracks, 0);
          }
        });
      }.width('100%').padding(12);

      List({ space: 4 }) {
        ForEach(this.tracks, (s: Song, i: number) => {
          ListItem() {
            Row() {
              Text(`${i + 1}. ${s.title}`).layoutWeight(1).maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis });
              Button('↑').backgroundColor(Color.Transparent).fontColor('#222')
                .enabled(i > 0)
                .onClick(() => { this.moveTrack(i, i - 1).catch(() => {}); });
              Button('↓').backgroundColor(Color.Transparent).fontColor('#222')
                .enabled(i < this.tracks.length - 1)
                .onClick(() => { this.moveTrack(i, i + 1).catch(() => {}); });
              Button('移除').fontSize(12).fontColor('#fff').backgroundColor('#e60026')
                .onClick(() => { this.removeTrack(s.id).catch(() => {}); });
            }.width('100%').padding({ left: 16, right: 16, top: 8, bottom: 8 });
          }
          .onClick(() => { PlayerService.get().playQueue(this.tracks, i); });
        }, (s: Song) => s.id);
      }.layoutWeight(1);
    }.width('100%').height('100%');
  }

  build() {
    if (this.selected === null) {
      this.PlaylistListView();
    } else {
      this.PlaylistDetailView();
    }
  }
}
