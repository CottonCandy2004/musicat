import { PlayState } from '../../common/Types';
import { Song } from './Song';

@Observed
export class PlayerState {
  current: Song | null = null;
  state: PlayState = PlayState.IDLE;
  positionMs: number = 0;
  durationMs: number = 0;
  volume: number = 1.0;
  queueLength: number = 0;
  index: number = -1;
}
