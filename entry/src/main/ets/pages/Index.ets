import { router, promptAction } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';
import { Song } from '../domain/model/Song';
import { Playlist } from '../domain/model/Playlist';
import { NeteaseUser } from '../domain/model/NeteaseUser';
import { DbHelper } from '../data/local/DbHelper';
import { AudioScanner } from '../data/local/AudioScanner';
import { LibraryService } from '../domain/service/LibraryService';
import { PlaylistService } from '../domain/service/PlaylistService';
import { PlayerService } from '../domain/service/PlayerService';
import { NeteaseAuthService } from '../domain/service/NeteaseAuthService';
import { NeteaseLibraryService } from '../domain/service/NeteaseLibraryService';
import { SongList } from '../components/SongList';
import { MiniPlayer } from '../components/MiniPlayer';
import { PlaylistTab } from '../components/PlaylistTab';
import { TagEditDialog } from '../components/dialogs/TagEditDialog';

@Entry
@Component
struct Index {
  @State activeTab: number = 0;
  @State librarySongs: Song[] = [];
  @State keyword: string = '';
  // uid 为空串表示未登录，避免 @StorageLink 与 nullable union 的兼容问题
  @StorageLink('neteaseUser') @Watch('onLoginChanged') neteaseUser: NeteaseUser = new NeteaseUser();
  @State dailySongs: Song[] = [];
  @State dailyLoaded: boolean = false;
  @State searchResults: Song[] = [];
  @State searchKeyword: string = '';
  @State cloudPlaylists: Playlist[] = [];
  @State cloudPlaylistSongs: Song[] = [];
  @State selectedCloudPlaylist: Playlist | null = null;
  private editing: Song = new Song();

  private tagDialog: CustomDialogController = new CustomDialogController({
    builder: TagEditDialog({
      song: this.editing,
      onConfirm: (t: string, a: string, al: string) => { this.onTagsSaved(t, a, al); },
    }),
    autoCancel: true,
  });

  async aboutToAppear(): Promise<void> {
    const ctx = getContext(this) as common.UIAbilityContext;
    AppStorage.setOrCreate<common.UIAbilityContext>('abilityContext', ctx);
    await AudioScanner.requestPermission(ctx);
    await DbHelper.init(ctx);
    this.librarySongs = await LibraryService.list();
    // 恢复网易云登录态
    await NeteaseAuthService.restoreSession();
  }

  onLoginChanged(): void {
    // 登录/登出时重置推荐和我的 Tab 状态
    this.dailyLoaded = false;
    this.dailySongs = [];
    this.searchResults = [];
    this.cloudPlaylists = [];
    this.selectedCloudPlaylist = null;
  }

  private async loadDailyIfNeeded(): Promise<void> {
    if (this.dailyLoaded || this.neteaseUser.uid.length === 0) { return; }
    this.dailySongs = await NeteaseLibraryService.dailyRecommend();
    this.dailyLoaded = true;
    this.cloudPlaylists = await NeteaseLibraryService.userPlaylists(this.neteaseUser.uid);
  }

  private async rescan(): Promise<void> {
    const ctx = AppStorage.get<common.UIAbilityContext>('abilityContext');
    if (!ctx) { return; }
    this.librarySongs = await LibraryService.rescan(ctx);
    promptAction.showToast({ message: `扫描到 ${this.librarySongs.length} 首` });
  }

  private async onSearch(kw: string): Promise<void> {
    this.keyword = kw;
    this.librarySongs = await LibraryService.search(kw);
  }

  private async onTagsSaved(title: string, artist: string, album: string): Promise<void> {
    await LibraryService.editTags(this.editing.id, title, artist, album);
    this.librarySongs = await LibraryService.search(this.keyword);
  }

  private async showSongActions(song: Song): Promise<void> {
    const playlists: Playlist[] = await PlaylistService.all();
    this.editing.id = song.id;
    this.editing.title = song.title;
    this.editing.artist = song.artist;
    this.editing.album = song.album;
    const sheets: SheetInfo[] = [];
    // 本地歌曲才能编辑标签和删除
    if (song.source === 'local') {
      sheets.push({
        title: '编辑标签',
        action: () => { this.tagDialog.open(); }
      });
      sheets.push({
        title: '从音乐库删除',
        action: () => {
          LibraryService.remove(song.id).then(() => {
            return LibraryService.search(this.keyword);
          }).then((songs: Song[]) => {
            this.librarySongs = songs;
          }).catch(() => {});
        }
      });
    }
    for (const p of playlists) {
      const captured: Playlist = p;
      sheets.push({
        title: `加入：${captured.name}`,
        action: () => {
          PlaylistService.addSong(captured.id, song.id).then(() => {
            promptAction.showToast({ message: `已加入「${captured.name}」` });
          }).catch(() => {});
        }
      });
    }
    ActionSheet.show({
      title: song.title,
      message: song.artist,
      sheets: sheets,
    });
  }

  @Builder
  LibraryTab() {
    Column() {
      Row({ space: 8 }) {
        TextInput({ placeholder: '搜索标题/艺术家/专辑' })
          .layoutWeight(1)
          .onChange((v: string) => { this.onSearch(v); });
        Button('扫描')
          .onClick(() => { this.rescan(); });
      }.width('100%').padding(12);
      SongList({
        songs: this.librarySongs,
        onPlay: (i: number) => { PlayerService.get().playQueue(this.librarySongs, i); },
        onLongPress: (s: Song) => { this.showSongActions(s); },
      });
    }
    .width('100%').height('100%');
  }

  @Builder
  RecommendTab() {
    Column() {
      if (this.neteaseUser.uid.length === 0) {
        Column({ space: 16 }) {
          Text('登录网易云以获取每日推荐')
            .fontSize(16).fontColor('#888');
          Button('扫码登录')
            .onClick(() => { router.pushUrl({ url: 'pages/Login' }); });
        }
        .width('100%').height('100%')
        .justifyContent(FlexAlign.Center);
      } else {
        Column() {
          Row({ space: 12 }) {
            if (this.neteaseUser.avatarUrl.length > 0) {
              Image(this.neteaseUser.avatarUrl)
                .width(36).height(36).borderRadius(18);
            }
            Text(this.neteaseUser.nickname)
              .fontSize(15).layoutWeight(1);
            Button('退出')
              .fontSize(12)
              .onClick(() => {
                NeteaseAuthService.logout().catch(() => {});
              });
          }.width('100%').padding({ left: 16, right: 16, top: 8, bottom: 4 });

          Text('每日推荐')
            .fontSize(18).fontWeight(FontWeight.Bold)
            .width('100%').padding({ left: 16, top: 4, bottom: 4 });

          SongList({
            songs: this.dailySongs,
            onPlay: (i: number) => { PlayerService.get().playQueue(this.dailySongs, i); },
            onLongPress: (s: Song) => { this.showSongActions(s); },
          });
        }.width('100%').height('100%');
      }
    }.width('100%').height('100%');
  }

  @Builder
  MyTab() {
    Column() {
      if (this.neteaseUser.uid.length === 0) {
        Column({ space: 16 }) {
          Text('登录网易云以查看我的歌单')
            .fontSize(16).fontColor('#888');
          Button('扫码登录')
            .onClick(() => { router.pushUrl({ url: 'pages/Login' }); });
        }
        .width('100%').height('100%')
        .justifyContent(FlexAlign.Center);
      } else {
        Column() {
          // 搜索区
          TextInput({ placeholder: '搜索网易云音乐' })
            .width('100%').padding(12)
            .onChange((v: string) => {
              this.searchKeyword = v;
              NeteaseLibraryService.search(v).then((songs: Song[]) => {
                this.searchResults = songs;
              }).catch(() => {});
            });

          if (this.searchKeyword.length > 0) {
            // 搜索结果
            SongList({
              songs: this.searchResults,
              onPlay: (i: number) => { PlayerService.get().playQueue(this.searchResults, i); },
              onLongPress: (s: Song) => { this.showSongActions(s); },
            });
          } else if (this.selectedCloudPlaylist !== null) {
            // 云歌单详情
            Column() {
              Row() {
                Button('< 返回')
                  .backgroundColor(Color.Transparent).fontColor('#3a7afe')
                  .onClick(() => { this.selectedCloudPlaylist = null; });
                Text(this.selectedCloudPlaylist?.name ?? '')
                  .fontSize(16).fontWeight(FontWeight.Bold)
                  .layoutWeight(1).textAlign(TextAlign.Center);
                Button('播放全部')
                  .onClick(() => {
                    if (this.cloudPlaylistSongs.length > 0) {
                      PlayerService.get().playQueue(this.cloudPlaylistSongs, 0);
                    }
                  });
              }.width('100%').padding(12);
              SongList({
                songs: this.cloudPlaylistSongs,
                onPlay: (i: number) => { PlayerService.get().playQueue(this.cloudPlaylistSongs, i); },
                onLongPress: (s: Song) => { this.showSongActions(s); },
              });
            }.width('100%').layoutWeight(1);
          } else {
            // 云歌单列表
            Column() {
              Text('我的歌单（网易云）')
                .fontSize(16).fontWeight(FontWeight.Bold)
                .width('100%').padding({ left: 16, top: 8, bottom: 4 });
              List({ space: 4 }) {
                ForEach(this.cloudPlaylists, (pl: Playlist) => {
                  ListItem() {
                    Row() {
                      if (pl.coverUrl.length > 0) {
                        Image(pl.coverUrl)
                          .width(44).height(44).borderRadius(4).margin({ right: 10 });
                      }
                      Column() {
                        Text(pl.name).fontSize(15).maxLines(1)
                          .textOverflow({ overflow: TextOverflow.Ellipsis });
                        Text(`${pl.trackCount} 首`)
                          .fontSize(12).fontColor('#888');
                      }.alignItems(HorizontalAlign.Start).layoutWeight(1);
                    }
                    .width('100%').padding({ left: 16, right: 16, top: 10, bottom: 10 });
                  }
                  .onClick(() => {
                    this.selectedCloudPlaylist = pl;
                    const rawId = pl.id.replace('netease:', '');
                    NeteaseLibraryService.playlistTracks(rawId).then((songs: Song[]) => {
                      this.cloudPlaylistSongs = songs;
                    }).catch(() => {});
                  });
                }, (pl: Playlist) => pl.id);
              }.layoutWeight(1);
            }.width('100%').layoutWeight(1);
          }
        }.width('100%').height('100%');
      }
    }.width('100%').height('100%');
  }

  build() {
    Column() {
      Tabs({ index: this.activeTab }) {
        TabContent() { this.LibraryTab(); }.tabBar('音乐库');
        TabContent() { PlaylistTab(); }.tabBar('歌单');
        TabContent() { this.RecommendTab(); }.tabBar('推荐');
        TabContent() { this.MyTab(); }.tabBar('我的');
      }
      .layoutWeight(1)
      .onChange((i: number) => {
        this.activeTab = i;
        if (i === 1) {
          const cur: number = AppStorage.get<number>('playlistVersion') ?? 0;
          AppStorage.setOrCreate<number>('playlistVersion', cur + 1);
        }
        if (i === 2) {
          this.loadDailyIfNeeded().catch(() => {});
        }
        if (i === 3 && this.neteaseUser.uid.length > 0 && this.cloudPlaylists.length === 0) {
          NeteaseLibraryService.userPlaylists(this.neteaseUser.uid).then((pls: Playlist[]) => {
            this.cloudPlaylists = pls;
          }).catch(() => {});
        }
      });

      MiniPlayer();
    }
    .width('100%').height('100%');
  }
}
