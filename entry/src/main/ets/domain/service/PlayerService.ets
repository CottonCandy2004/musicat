import { media } from '@kit.MediaKit';
import { fileIo } from '@kit.CoreFileKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { PlayerQueue } from './PlayerQueue';
import { Song } from '../model/Song';
import { PlayerState } from '../model/PlayerState';
import { PlayState } from '../../common/Types';
import { Logger } from '../../common/Logger';
import { NeteaseLibraryService } from './NeteaseLibraryService';

export class PlayerService {
  private static _inst: PlayerService | null = null;

  static get(): PlayerService {
    if (!PlayerService._inst) {
      PlayerService._inst = new PlayerService();
    }
    return PlayerService._inst;
  }

  private queue: PlayerQueue = new PlayerQueue();
  private player: media.AVPlayer | null = null;
  private openFd: number = -1;
  private volume: number = 1.0;
  private prepared: boolean = false;

  private publish(state: PlayState, pos: number, dur: number): void {
    const snap = new PlayerState();
    snap.current = this.queue.current();
    snap.state = state;
    snap.positionMs = pos;
    snap.durationMs = dur;
    snap.volume = this.volume;
    snap.queueLength = this.queue.size();
    snap.index = this.queue.index();
    AppStorage.setOrCreate<PlayerState>('playerState', snap);
  }

  private async ensurePlayer(): Promise<media.AVPlayer> {
    if (this.player) {
      return this.player;
    }
    const p = await media.createAVPlayer();
    p.on('stateChange', (st: media.AVPlayerState, reason: media.StateChangeReason) => {
      Logger.info(`AVPlayer state=${st} reason=${reason}`);
      if (st === 'initialized') {
        p.prepare();
      } else if (st === 'prepared') {
        this.prepared = true;
        p.setVolume(this.volume);
        p.play();
      } else if (st === 'playing') {
        this.publish(PlayState.PLAYING, p.currentTime, p.duration);
      } else if (st === 'paused') {
        this.publish(PlayState.PAUSED, p.currentTime, p.duration);
      } else if (st === 'completed') {
        this.next();
      } else if (st === 'stopped') {
        this.publish(PlayState.STOPPED, 0, 0);
      }
    });
    p.on('timeUpdate', (t: number) => {
      this.publish(PlayState.PLAYING, t, p.duration);
    });
    p.on('error', (err: BusinessError) => {
      Logger.error(`AVPlayer error: ${JSON.stringify(err)}`);
      this.publish(PlayState.ERROR, 0, 0);
    });
    this.player = p;
    return p;
  }

  async playQueue(songs: Song[], index: number): Promise<void> {
    this.queue.setQueue(songs, index);
    await this.playCurrent();
  }

  async playCurrent(): Promise<void> {
    const song: Song | null = this.queue.current();
    if (!song) {
      return;
    }
    const p = await this.ensurePlayer();
    if (this.prepared) {
      await p.reset();
      this.prepared = false;
    }
    this.closeFd();
    // 在线歌曲且尚未取得播放 URL，先获取
    if (song.source === 'netease' && song.uri.length === 0) {
      song.uri = await NeteaseLibraryService.getPlayUrl(song);
    }
    if (song.source === 'local' && song.uri.length > 0) {
      const f = fileIo.openSync(song.uri, fileIo.OpenMode.READ_ONLY);
      this.openFd = f.fd;
      p.fdSrc = { fd: f.fd };
    } else if (song.uri.length > 0) {
      p.url = song.uri;
    } else {
      Logger.warn('no playable source');
      return;
    }
  }

  async togglePlayPause(): Promise<void> {
    const p = this.player;
    if (!p) {
      return;
    }
    if (p.state === 'playing') {
      await p.pause();
    } else if (p.state === 'paused' || p.state === 'prepared') {
      await p.play();
    }
  }

  async stop(): Promise<void> {
    const p = this.player;
    if (p && (p.state === 'playing' || p.state === 'paused')) {
      await p.stop();
    }
  }

  async next(): Promise<void> {
    if (this.queue.next()) {
      await this.playCurrent();
    }
  }

  async prev(): Promise<void> {
    if (this.queue.prev()) {
      await this.playCurrent();
    }
  }

  async seekTo(ms: number): Promise<void> {
    const p = this.player;
    if (p && this.prepared) {
      p.seek(ms, media.SeekMode.SEEK_PREV_SYNC);
    }
  }

  setVolume(v: number): void {
    this.volume = Math.max(0, Math.min(1, v));
    if (this.player && this.prepared) {
      this.player.setVolume(this.volume);
    }
    const snap: PlayerState | undefined = AppStorage.get<PlayerState>('playerState');
    if (snap) {
      snap.volume = this.volume;
      AppStorage.setOrCreate<PlayerState>('playerState', snap);
    }
  }

  private closeFd(): void {
    if (this.openFd >= 0) {
      try {
        fileIo.closeSync(this.openFd);
      } catch (e) {
        Logger.warn(`closeFd error: ${JSON.stringify(e)}`);
      }
      this.openFd = -1;
    }
  }
}
