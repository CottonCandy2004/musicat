import { describe, it, expect } from '@ohos/hypium';
import { PlayerQueue } from '../main/ets/domain/service/PlayerQueue';
import { Song } from '../main/ets/domain/model/Song';

function song(id: string): Song {
  return new Song({ id, title: id });
}

export default function playerQueueTest() {
  describe('PlayerQueue', () => {
    it('setQueue_starts_at_given_index', 0, () => {
      const q = new PlayerQueue();
      q.setQueue([song('a'), song('b'), song('c')], 1);
      expect(q.current()?.id).assertEqual('b');
      expect(q.size()).assertEqual(3);
    });
    it('next_wraps_to_start', 0, () => {
      const q = new PlayerQueue();
      q.setQueue([song('a'), song('b')], 1);
      expect(q.next()?.id).assertEqual('a');
    });
    it('prev_wraps_to_end', 0, () => {
      const q = new PlayerQueue();
      q.setQueue([song('a'), song('b')], 0);
      expect(q.prev()?.id).assertEqual('b');
    });
    it('append_then_remove_keeps_current', 0, () => {
      const q = new PlayerQueue();
      q.setQueue([song('a'), song('b')], 1);
      q.append(song('c'));
      expect(q.size()).assertEqual(3);
      q.removeAt(0);
      expect(q.current()?.id).assertEqual('b');
      expect(q.index()).assertEqual(0);
    });
    it('empty_queue_returns_null', 0, () => {
      const q = new PlayerQueue();
      expect(q.current()).assertNull();
      expect(q.next()).assertNull();
    });
  });
}
