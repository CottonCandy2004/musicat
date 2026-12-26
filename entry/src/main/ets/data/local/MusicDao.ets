import { relationalStore } from '@kit.ArkData';
import { Song } from '../../domain/model/Song';
import { Playlist } from '../../domain/model/Playlist';
import { DbHelper } from './DbHelper';

export class MusicDao {
  static async upsertSong(s: Song): Promise<void> {
    const store = DbHelper.get();
    const vb: relationalStore.ValuesBucket = {
      'id': s.id, 'source': s.source, 'title': s.title, 'artist': s.artist,
      'album': s.album, 'durationMs': s.durationMs, 'uri': s.uri,
      'neteaseId': s.neteaseId, 'coverUrl': s.coverUrl,
    };
    await store.insert('songs', vb, relationalStore.ConflictResolution.ON_CONFLICT_REPLACE);
  }

  static async allSongs(): Promise<Song[]> {
    const store = DbHelper.get();
    const pred = new relationalStore.RdbPredicates('songs');
    pred.orderByAsc('title');
    const rs = await store.query(pred);
    return MusicDao.readSongs(rs);
  }

  static async updateTags(id: string, title: string, artist: string, album: string): Promise<void> {
    const store = DbHelper.get();
    const pred = new relationalStore.RdbPredicates('songs');
    pred.equalTo('id', id);
    const vb: relationalStore.ValuesBucket = { 'title': title, 'artist': artist, 'album': album };
    await store.update(vb, pred);
  }

  static async deleteSong(id: string): Promise<void> {
    const store = DbHelper.get();
    const pred = new relationalStore.RdbPredicates('songs');
    pred.equalTo('id', id);
    await store.delete(pred);
    const tp = new relationalStore.RdbPredicates('playlist_tracks');
    tp.equalTo('songRef', id);
    await store.delete(tp);
  }

  private static readSongs(rs: relationalStore.ResultSet): Song[] {
    const out: Song[] = [];
    while (rs.goToNextRow()) {
      const s = new Song();
      s.id = rs.getString(rs.getColumnIndex('id'));
      s.source = rs.getString(rs.getColumnIndex('source')) as ('local' | 'netease');
      s.title = rs.getString(rs.getColumnIndex('title'));
      s.artist = rs.getString(rs.getColumnIndex('artist'));
      s.album = rs.getString(rs.getColumnIndex('album'));
      s.durationMs = rs.getLong(rs.getColumnIndex('durationMs'));
      s.uri = rs.getString(rs.getColumnIndex('uri'));
      s.neteaseId = rs.getString(rs.getColumnIndex('neteaseId'));
      s.coverUrl = rs.getString(rs.getColumnIndex('coverUrl'));
      out.push(s);
    }
    rs.close();
    return out;
  }

  static async createPlaylist(p: Playlist): Promise<void> {
    const store = DbHelper.get();
    const vb: relationalStore.ValuesBucket = {
      'id': p.id, 'source': p.source, 'name': p.name, 'coverUrl': p.coverUrl,
    };
    await store.insert('playlists', vb, relationalStore.ConflictResolution.ON_CONFLICT_REPLACE);
  }

  static async renamePlaylist(id: string, name: string): Promise<void> {
    const store = DbHelper.get();
    const pred = new relationalStore.RdbPredicates('playlists');
    pred.equalTo('id', id);
    await store.update({ 'name': name } as relationalStore.ValuesBucket, pred);
  }

  static async deletePlaylist(id: string): Promise<void> {
    const store = DbHelper.get();
    const p1 = new relationalStore.RdbPredicates('playlists');
    p1.equalTo('id', id);
    await store.delete(p1);
    const p2 = new relationalStore.RdbPredicates('playlist_tracks');
    p2.equalTo('playlistId', id);
    await store.delete(p2);
  }

  static async allPlaylists(): Promise<Playlist[]> {
    const store = DbHelper.get();
    const pred = new relationalStore.RdbPredicates('playlists');
    const rs = await store.query(pred);
    const out: Playlist[] = [];
    while (rs.goToNextRow()) {
      const id: string = rs.getString(rs.getColumnIndex('id'));
      const pl = new Playlist();
      pl.id = id;
      pl.source = rs.getString(rs.getColumnIndex('source')) as ('local' | 'netease');
      pl.name = rs.getString(rs.getColumnIndex('name'));
      pl.coverUrl = rs.getString(rs.getColumnIndex('coverUrl'));
      pl.trackCount = 0;
      out.push(pl);
    }
    rs.close();
    for (const p of out) { p.trackCount = await MusicDao.trackCount(p.id); }
    return out;
  }

  static async trackCount(playlistId: string): Promise<number> {
    const store = DbHelper.get();
    const pred = new relationalStore.RdbPredicates('playlist_tracks');
    pred.equalTo('playlistId', playlistId);
    const rs = await store.query(pred);
    const n: number = rs.rowCount;
    rs.close();
    return n < 0 ? 0 : n;
  }

  static async tracksOf(playlistId: string): Promise<Song[]> {
    const store = DbHelper.get();
    const sql: string =
      'SELECT s.* FROM playlist_tracks t JOIN songs s ON t.songRef = s.id ' +
      'WHERE t.playlistId = ? ORDER BY t.ord ASC';
    const rs = await store.querySql(sql, [playlistId]);
    return MusicDao.readSongs(rs);
  }

  static async addTrack(playlistId: string, songRef: string): Promise<void> {
    const store = DbHelper.get();
    const dupPred = new relationalStore.RdbPredicates('playlist_tracks');
    dupPred.equalTo('playlistId', playlistId).and().equalTo('songRef', songRef);
    const dupRs = await store.query(dupPred);
    const alreadyExists: number = dupRs.rowCount;
    dupRs.close();
    if (alreadyExists > 0) {
      return;
    }
    const ord: number = await MusicDao.trackCount(playlistId);
    const vb: relationalStore.ValuesBucket = { 'playlistId': playlistId, 'songRef': songRef, 'ord': ord };
    await store.insert('playlist_tracks', vb);
  }

  static async removeTrack(playlistId: string, songRef: string): Promise<void> {
    const store = DbHelper.get();
    const pred = new relationalStore.RdbPredicates('playlist_tracks');
    pred.equalTo('playlistId', playlistId).and().equalTo('songRef', songRef);
    await store.delete(pred);
  }

  static async reorderTracks(playlistId: string, orderedRefs: string[]): Promise<void> {
    const store = DbHelper.get();
    const pred = new relationalStore.RdbPredicates('playlist_tracks');
    pred.equalTo('playlistId', playlistId);
    await store.delete(pred);
    for (let i = 0; i < orderedRefs.length; i++) {
      const vb: relationalStore.ValuesBucket = { 'playlistId': playlistId, 'songRef': orderedRefs[i], 'ord': i };
      await store.insert('playlist_tracks', vb);
    }
  }
}
