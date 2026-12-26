import { Song } from '../model/Song';

export class PlayerQueue {
  private items: Song[] = [];
  private cur: number = -1;

  setQueue(songs: Song[], startIndex: number): void {
    this.items = songs.slice();
    this.cur = songs.length === 0 ? -1 : Math.max(0, Math.min(startIndex, songs.length - 1));
  }
  size(): number { return this.items.length; }
  index(): number { return this.cur; }
  current(): Song | null { return this.cur >= 0 ? this.items[this.cur] : null; }
  list(): Song[] { return this.items.slice(); }

  next(): Song | null {
    if (this.items.length === 0) { return null; }
    this.cur = (this.cur + 1) % this.items.length;
    return this.items[this.cur];
  }
  prev(): Song | null {
    if (this.items.length === 0) { return null; }
    this.cur = (this.cur - 1 + this.items.length) % this.items.length;
    return this.items[this.cur];
  }
  append(song: Song): void {
    this.items.push(song);
    if (this.cur < 0) { this.cur = 0; }
  }
  removeAt(i: number): void {
    if (i < 0 || i >= this.items.length) { return; }
    this.items.splice(i, 1);
    if (this.items.length === 0) { this.cur = -1; }
    else if (i < this.cur) { this.cur -= 1; }
    else if (i === this.cur && this.cur >= this.items.length) { this.cur = this.items.length - 1; }
  }
  jumpTo(i: number): Song | null {
    if (i < 0 || i >= this.items.length) { return null; }
    this.cur = i;
    return this.items[i];
  }
}
