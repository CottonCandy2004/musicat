import { NeteaseRepository } from '../../data/netease/NeteaseRepository';
import { Song } from '../model/Song';
import { Playlist } from '../model/Playlist';
import { Logger } from '../../common/Logger';

export class NeteaseLibraryService {
  static async dailyRecommend(): Promise<Song[]> {
    return NeteaseRepository.getDailyRecommend();
  }

  static async search(keyword: string): Promise<Song[]> {
    if (keyword.trim().length === 0) { return []; }
    return NeteaseRepository.search(keyword.trim(), 30);
  }

  static async userPlaylists(uid: string): Promise<Playlist[]> {
    if (uid.length === 0) { return []; }
    return NeteaseRepository.getUserPlaylists(uid);
  }

  static async playlistTracks(neteasePlaylistId: string): Promise<Song[]> {
    return NeteaseRepository.getPlaylistTracks(neteasePlaylistId);
  }

  static async getPlayUrl(song: Song): Promise<string> {
    try {
      const url = await NeteaseRepository.getSongUrl(song.neteaseId);
      return url;
    } catch (e) {
      Logger.warn(`getPlayUrl failed for ${song.neteaseId}: ${e}`);
      return '';
    }
  }
}
