import { SongSource } from '../../common/Types';

export class Song {
  id: string = '';
  source: SongSource = 'local';
  title: string = '';
  artist: string = '';
  album: string = '';
  durationMs: number = 0;
  uri: string = '';
  neteaseId: string = '';
  coverUrl: string = '';

  constructor(init?: Partial<Song>) {
    if (init) {
      this.id = init.id ?? '';
      this.source = init.source ?? 'local';
      this.title = init.title ?? '';
      this.artist = init.artist ?? '';
      this.album = init.album ?? '';
      this.durationMs = init.durationMs ?? 0;
      this.uri = init.uri ?? '';
      this.neteaseId = init.neteaseId ?? '';
      this.coverUrl = init.coverUrl ?? '';
    }
  }
}
