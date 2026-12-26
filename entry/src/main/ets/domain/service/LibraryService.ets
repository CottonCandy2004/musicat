import { common } from '@kit.AbilityKit';
import { Song } from '../model/Song';
import { AudioScanner } from '../../data/local/AudioScanner';
import { MusicDao } from '../../data/local/MusicDao';
import { SongFilter } from './SongFilter';
import { Logger } from '../../common/Logger';

export class LibraryService {
  static async rescan(context: common.UIAbilityContext): Promise<Song[]> {
    await AudioScanner.seedFromRawfileIfEmpty(context);
    const scanned: Song[] = await AudioScanner.scan(context);
    for (const s of scanned) { await MusicDao.upsertSong(s); }
    Logger.info(`rescan upserted ${scanned.length}`);
    return MusicDao.allSongs();
  }

  static async list(): Promise<Song[]> {
    return MusicDao.allSongs();
  }

  static async search(keyword: string): Promise<Song[]> {
    const all: Song[] = await MusicDao.allSongs();
    return SongFilter.filter(all, keyword);
  }

  static async editTags(id: string, title: string, artist: string, album: string): Promise<void> {
    await MusicDao.updateTags(id, title, artist, album);
  }

  static async remove(id: string): Promise<void> {
    await MusicDao.deleteSong(id);
  }
}
