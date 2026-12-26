import { HttpClient } from './HttpClient';
import { CookieStore } from './CookieStore';
import { Song } from '../../domain/model/Song';
import { Playlist } from '../../domain/model/Playlist';
import { IdUtil } from '../../common/IdUtil';
import { Logger } from '../../common/Logger';

export interface QrLoginResult {
  key: string;
  qrUrl: string;
}

export interface QrCheckResult {
  code: number;
  body: Record<string, Object>;
}

function parseSong(item: Record<string, Object>): Song {
  const song = new Song();
  const rawId = `${item['id'] ?? ''}`;
  song.neteaseId = rawId;
  song.id = IdUtil.netease(rawId);
  song.source = 'netease';
  song.title = `${item['name'] ?? '未知'}`;
  song.durationMs = (item['dt'] as Object as number) || 0;
  song.uri = '';

  const ar = item['ar'] as Object as Array<Record<string, Object>> | undefined;
  if (ar && ar.length > 0) {
    song.artist = `${ar[0]['name'] ?? '未知艺术家'}`;
  } else {
    song.artist = '未知艺术家';
  }

  const al = item['al'] as Object as Record<string, Object> | undefined;
  if (al) {
    song.album = `${al['name'] ?? '未知专辑'}`;
    song.coverUrl = `${al['picUrl'] ?? ''}`;
  } else {
    song.album = '未知专辑';
  }

  return song;
}

function parsePlaylist(item: Record<string, Object>): Playlist {
  const pl = new Playlist();
  const rawId = `${item['id'] ?? ''}`;
  pl.id = IdUtil.netease(rawId);
  pl.source = 'netease';
  pl.name = `${item['name'] ?? ''}`;
  pl.coverUrl = `${item['coverImgUrl'] ?? ''}`;
  pl.trackCount = (item['trackCount'] as Object as number) || 0;
  return pl;
}

export class NeteaseRepository {
  static async getQrKey(): Promise<QrLoginResult> {
    const params: Record<string, string> = {
      'type': '1',
      'noCheckToken': 'true',
    };
    const json = await HttpClient.postWeapi('/weapi/login/qrcode/unikey', params);
    const key = `${json['unikey'] ?? ''}`;
    const sDeviceId = await CookieStore.getSDeviceId();
    const timestamp = new Date().getTime();
    const chainId = `v1_${sDeviceId}_web_login_${timestamp}`;
    const qrUrl = `http://music.163.com/login?codekey=${key}&chainId=${chainId}`;
    const result: QrLoginResult = { key, qrUrl };
    return result;
  }

  static async checkQr(key: string): Promise<QrCheckResult> {
    try {
      const params: Record<string, string> = {
        'type': '1',
        'noCheckToken': 'true',
        'key': key,
      };
      const json = await HttpClient.postWeapi('/weapi/login/qrcode/client/login', params);
      const result: QrCheckResult = { code: 200, body: json };
      return result;
    } catch (e) {
      // checkQr 返回非 200 code 是正常业务状态（801/802/800），需要捕获
      const msg = `${e}`;
      const match = msg.match(/code=(\d+)/);
      const code = match ? parseInt(match[1]) : 0;
      const emptyBody: Record<string, Object> = {};
      const result: QrCheckResult = { code, body: emptyBody };
      return result;
    }
  }

  static async getUserAccount(): Promise<Record<string, Object>> {
    return HttpClient.postWeapi('/weapi/w/nuser/account/get', {});
  }

  static async getDailyRecommend(): Promise<Song[]> {
    try {
      const params: Record<string, string> = {};
      const json = await HttpClient.postWeapi('/weapi/v3/discovery/recommend/songs', params);
      const data = json['data'] as Object as Record<string, Object> | undefined;
      if (!data) { return []; }
      const songs = data['dailySongs'] as Object as Array<Record<string, Object>> | undefined;
      if (!songs) { return []; }
      return songs.map((item: Record<string, Object>) => parseSong(item));
    } catch (e) {
      Logger.warn(`getDailyRecommend failed: ${e}`);
      return [];
    }
  }

  static async search(keyword: string, limit: number): Promise<Song[]> {
    try {
      const params: Record<string, string> = {
        's': keyword,
        'type': '1',
        'limit': `${limit}`,
        'offset': '0',
      };
      const json = await HttpClient.postWeapi('/weapi/search/get', params);
      const result = json['result'] as Object as Record<string, Object> | undefined;
      if (!result) { return []; }
      const songs = result['songs'] as Object as Array<Record<string, Object>> | undefined;
      if (!songs) { return []; }
      return songs.map((item: Record<string, Object>) => parseSong(item));
    } catch (e) {
      Logger.warn(`search failed: ${e}`);
      return [];
    }
  }

  static async getUserPlaylists(uid: string): Promise<Playlist[]> {
    try {
      const params: Record<string, string> = {
        'uid': uid,
        'limit': '50',
        'offset': '0',
      };
      const json = await HttpClient.postWeapi('/weapi/user/playlist', params);
      const list = json['playlist'] as Object as Array<Record<string, Object>> | undefined;
      if (!list) { return []; }
      return list.map((item: Record<string, Object>) => parsePlaylist(item));
    } catch (e) {
      Logger.warn(`getUserPlaylists failed: ${e}`);
      return [];
    }
  }

  static async getPlaylistTracks(neteasePlaylistId: string): Promise<Song[]> {
    try {
      const params: Record<string, string> = {
        'id': neteasePlaylistId,
        'n': '1000',
      };
      const json = await HttpClient.postWeapi('/weapi/v6/playlist/detail', params);
      const playlist = json['playlist'] as Object as Record<string, Object> | undefined;
      if (!playlist) { return []; }
      const tracks = playlist['tracks'] as Object as Array<Record<string, Object>> | undefined;
      if (!tracks || tracks.length === 0) { return []; }
      return tracks.map((item: Record<string, Object>) => parseSong(item));
    } catch (e) {
      Logger.warn(`getPlaylistTracks failed: ${e}`);
      return [];
    }
  }

  static async getSongUrl(neteaseId: string): Promise<string> {
    const params: Record<string, string> = {
      'ids': `[${neteaseId}]`,
      'level': 'standard',
      'encodeType': 'mp3',
    };
    const json = await HttpClient.postWeapi('/weapi/song/enhance/player/url/v1', params);
    const data = json['data'] as Object as Array<Record<string, Object>> | undefined;
    if (!data || data.length === 0) { return ''; }
    return `${data[0]['url'] ?? ''}`;
  }
}
