export type SongSource = 'local' | 'netease';

export enum PlayState {
  IDLE = 'idle',
  PLAYING = 'playing',
  PAUSED = 'paused',
  STOPPED = 'stopped',
  ERROR = 'error',
}

export const DB_NAME: string = 'musicat.db';
export const MUSIC_DIR: string = 'music'; // 相对 filesDir
