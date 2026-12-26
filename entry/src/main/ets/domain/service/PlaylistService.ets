import { Playlist } from '../model/Playlist';
import { Song } from '../model/Song';
import { MusicDao } from '../../data/local/MusicDao';
import { OrderUtil } from './OrderUtil';

export class PlaylistService {
  private static seq: number = 0;

  private static bumpVersion(): void {
    const cur: number = AppStorage.get<number>('playlistVersion') ?? 0;
    AppStorage.setOrCreate<number>('playlistVersion', cur + 1);
  }

  private static newId(name: string): string {
    PlaylistService.seq += 1;
    let hash: number = 0;
    for (let i = 0; i < name.length; i++) { hash = (hash * 31 + name.charCodeAt(i)) | 0; }
    return `local:pl:${PlaylistService.seq}:${hash}`;
  }

  static async create(name: string): Promise<Playlist> {
    const p = new Playlist();
    p.id = PlaylistService.newId(name);
    p.source = 'local';
    p.name = name;
    p.trackCount = 0;
    await MusicDao.createPlaylist(p);
    return p;
  }

  static async rename(id: string, name: string): Promise<void> {
    await MusicDao.renamePlaylist(id, name);
  }

  static async remove(id: string): Promise<void> {
    await MusicDao.deletePlaylist(id);
  }

  static async all(): Promise<Playlist[]> {
    return MusicDao.allPlaylists();
  }

  static async tracks(playlistId: string): Promise<Song[]> {
    return MusicDao.tracksOf(playlistId);
  }

  static async addSong(playlistId: string, songRef: string): Promise<void> {
    await MusicDao.addTrack(playlistId, songRef);
    PlaylistService.bumpVersion();
  }

  static async removeSong(playlistId: string, songRef: string): Promise<void> {
    await MusicDao.removeTrack(playlistId, songRef);
    PlaylistService.bumpVersion();
  }

  static async move(playlistId: string, from: number, to: number): Promise<Song[]> {
    const current: Song[] = await MusicDao.tracksOf(playlistId);
    const refs: string[] = current.map((s: Song) => s.id);
    const reordered: string[] = OrderUtil.move(refs, from, to);
    await MusicDao.reorderTracks(playlistId, reordered);
    PlaylistService.bumpVersion();
    return MusicDao.tracksOf(playlistId);
  }
}
