import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { DB_NAME } from '../../common/Types';
import { Logger } from '../../common/Logger';

const CREATE_SONGS: string =
  'CREATE TABLE IF NOT EXISTS songs (' +
  'id TEXT PRIMARY KEY, source TEXT, title TEXT, artist TEXT, album TEXT, ' +
  'durationMs INTEGER, uri TEXT, neteaseId TEXT, coverUrl TEXT)';
const CREATE_PLAYLISTS: string =
  'CREATE TABLE IF NOT EXISTS playlists (' +
  'id TEXT PRIMARY KEY, source TEXT, name TEXT, coverUrl TEXT)';
const CREATE_TRACKS: string =
  'CREATE TABLE IF NOT EXISTS playlist_tracks (' +
  'playlistId TEXT, songRef TEXT, ord INTEGER)';

export class DbHelper {
  private static store: relationalStore.RdbStore | null = null;

  static async init(context: common.UIAbilityContext): Promise<relationalStore.RdbStore> {
    if (DbHelper.store) { return DbHelper.store; }
    const cfg: relationalStore.StoreConfig = {
      name: DB_NAME,
      securityLevel: relationalStore.SecurityLevel.S1,
    };
    const store = await relationalStore.getRdbStore(context, cfg);
    await store.executeSql(CREATE_SONGS);
    await store.executeSql(CREATE_PLAYLISTS);
    await store.executeSql(CREATE_TRACKS);
    DbHelper.store = store;
    Logger.info('RDB initialized');
    return store;
  }

  static get(): relationalStore.RdbStore {
    if (!DbHelper.store) { throw new Error('DbHelper not initialized'); }
    return DbHelper.store;
  }
}
