import { SongSource } from '../../common/Types';

export class Playlist {
  id: string = '';
  source: SongSource = 'local';
  name: string = '';
  coverUrl: string = '';
  trackCount: number = 0;

  constructor(init?: Partial<Playlist>) {
    if (init) {
      this.id = init.id ?? '';
      this.source = init.source ?? 'local';
      this.name = init.name ?? '';
      this.coverUrl = init.coverUrl ?? '';
      this.trackCount = init.trackCount ?? 0;
    }
  }
}

export class PlaylistTrack {
  playlistId: string = '';
  songRef: string = '';
  order: number = 0;
}
