import { Song } from '../model/Song';

export class SongFilter {
  static filter(songs: Song[], keyword: string): Song[] {
    const kw: string = keyword.trim().toLowerCase();
    if (kw.length === 0) { return songs.slice(); }
    return songs.filter((it: Song) =>
      it.title.toLowerCase().includes(kw) ||
      it.artist.toLowerCase().includes(kw) ||
      it.album.toLowerCase().includes(kw));
  }
}
