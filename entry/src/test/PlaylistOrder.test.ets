import { describe, it, expect } from '@ohos/hypium';
import { OrderUtil } from '../main/ets/domain/service/OrderUtil';

export default function playlistOrderTest() {
  describe('OrderUtil', () => {
    it('move_down', 0, () => {
      const r = OrderUtil.move(['a', 'b', 'c', 'd'], 1, 3);
      expect(r.join(',')).assertEqual('a,c,d,b');
    });
    it('move_up', 0, () => {
      const r = OrderUtil.move(['a', 'b', 'c', 'd'], 3, 0);
      expect(r.join(',')).assertEqual('d,a,b,c');
    });
    it('out_of_range_returns_copy', 0, () => {
      const r = OrderUtil.move(['a', 'b'], 5, 0);
      expect(r.join(',')).assertEqual('a,b');
    });
  });
}
