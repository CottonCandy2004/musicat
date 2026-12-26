import { describe, it, expect } from '@ohos/hypium';
import { IdUtil } from '../main/ets/common/IdUtil';

export default function idUtilTest() {
  describe('IdUtil', () => {
    it('local_encode_decode', 0, () => {
      const id: string = IdUtil.local(42);
      expect(id).assertEqual('local:42');
      expect(IdUtil.isLocal(id)).assertTrue();
      expect(IdUtil.rawId(id)).assertEqual('42');
    });
    it('netease_encode_decode', 0, () => {
      const id: string = IdUtil.netease('1991110');
      expect(id).assertEqual('netease:1991110');
      expect(IdUtil.isLocal(id)).assertFalse();
      expect(IdUtil.rawId(id)).assertEqual('1991110');
    });
  });
}
