import { describe, it, expect } from '@ohos/hypium';
import { SongFilter } from '../main/ets/domain/service/SongFilter';
import { Song } from '../main/ets/domain/model/Song';

function s(title: string, artist: string, album: string): Song {
  return new Song({ id: title, title, artist, album });
}

export default function searchFilterTest() {
  describe('SongFilter', () => {
    const data: Song[] = [
      s('Hello', 'Adele', '25'),
      s('Yellow', 'Coldplay', 'Parachutes'),
      s('海阔天空', 'Beyond', '乐与怒'),
    ];
    it('empty_keyword_returns_all', 0, () => {
      expect(SongFilter.filter(data, '').length).assertEqual(3);
    });
    it('match_title_case_insensitive', 0, () => {
      const r = SongFilter.filter(data, 'hello');
      expect(r.length).assertEqual(1);
      expect(r[0].artist).assertEqual('Adele');
    });
    it('match_artist', 0, () => {
      expect(SongFilter.filter(data, 'beyond').length).assertEqual(1);
    });
    it('match_album_substring', 0, () => {
      expect(SongFilter.filter(data, 'para').length).assertEqual(1);
    });
    it('no_match_returns_empty', 0, () => {
      expect(SongFilter.filter(data, 'zzz').length).assertEqual(0);
    });
  });
}
