import { SongSource } from './Types';

export class IdUtil {
  static local(rowId: number): string {
    return `local:${rowId}`;
  }
  static netease(songId: string): string {
    return `netease:${songId}`;
  }
  static isLocal(id: string): boolean {
    return id.startsWith('local:');
  }
  static source(id: string): SongSource {
    return id.startsWith('netease:') ? 'netease' : 'local';
  }
  static rawId(id: string): string {
    const idx: number = id.indexOf(':');
    return idx >= 0 ? id.substring(idx + 1) : id;
  }
}
