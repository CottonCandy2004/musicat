import localUnitTest from './LocalUnit.test';
import idUtilTest from './IdUtil.test';
import playerQueueTest from './PlayerQueue.test';
import searchFilterTest from './SearchFilter.test';
import playlistOrderTest from './PlaylistOrder.test';

export default function testsuite() {
  localUnitTest();
  idUtilTest();
  playerQueueTest();
  searchFilterTest();
  playlistOrderTest();
}