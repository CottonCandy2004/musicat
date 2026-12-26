export class OrderUtil {
  static move<T>(arr: T[], from: number, to: number): T[] {
    const copy: T[] = arr.slice();
    if (from < 0 || from >= copy.length || to < 0 || to >= copy.length) { return copy; }
    const item: T = copy.splice(from, 1)[0];
    copy.splice(to, 0, item);
    return copy;
  }
}
