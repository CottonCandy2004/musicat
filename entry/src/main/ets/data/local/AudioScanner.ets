import { fileIo, Environment } from '@kit.CoreFileKit';
import { media } from '@kit.MediaKit';
import { image } from '@kit.ImageKit';
import { common, abilityAccessCtrl, Permissions } from '@kit.AbilityKit';
import { Song } from '../../domain/model/Song';
import { MUSIC_DIR } from '../../common/Types';
import { Logger } from '../../common/Logger';

const AUDIO_EXT: string[] = ['.mp3', '.flac', '.m4a', '.aac', '.wav', '.ogg'];

export class AudioScanner {
  // 申请外部存储读取权限（弹系统授权弹框）
  static async requestPermission(context: common.UIAbilityContext): Promise<void> {
    try {
      const atManager = abilityAccessCtrl.createAtManager();
      const perms: Permissions[] = ['ohos.permission.READ_MEDIA'];
      const result = await atManager.requestPermissionsFromUser(context, perms);
      Logger.info(`permission result: ${JSON.stringify(result.authResults)}`);
    } catch (e) {
      Logger.warn(`requestPermission failed: ${JSON.stringify(e)}`);
    }
  }

  // App 私有沙箱目录（始终可访问，无需权限）
  static musicDirPath(context: common.UIAbilityContext): string {
    const dir: string = `${context.filesDir}/${MUSIC_DIR}`;
    if (!fileIo.accessSync(dir)) {
      fileIo.mkdirSync(dir);
    }
    return dir;
  }

  // 若私有 music 目录为空，从 rawfile 复制样例（兜底演示）
  static async seedFromRawfileIfEmpty(context: common.UIAbilityContext): Promise<void> {
    const dir: string = AudioScanner.musicDirPath(context);
    const existing: string[] = fileIo.listFileSync(dir);
    if (existing.length > 0) {
      return;
    }
    const samples: string[] = ['sample1.mp3'];
    for (const name of samples) {
      try {
        const data: Uint8Array = await context.resourceManager.getRawFileContent(name);
        const dest: string = `${dir}/${name}`;
        const f = fileIo.openSync(dest, fileIo.OpenMode.CREATE | fileIo.OpenMode.READ_WRITE);
        fileIo.writeSync(f.fd, data.buffer as ArrayBuffer);
        fileIo.closeSync(f);
        Logger.info(`seeded ${name}`);
      } catch (e) {
        Logger.warn(`seed ${name} failed: ${JSON.stringify(e)}`);
      }
    }
  }

  // 扫描所有目录：私有沙箱 + 公共外部存储根 + Download
  static async scan(context: common.UIAbilityContext): Promise<Song[]> {
    const out: Song[] = [];

    // 1. 私有沙箱 music/ 目录
    const privateDir: string = AudioScanner.musicDirPath(context);
    await AudioScanner.scanDir(context, privateDir, out);

    // 2. 公共外部存储（需 READ_MEDIA 权限）
    const publicDirs: string[] = AudioScanner.getPublicDirs();
    for (const dir of publicDirs) {
      await AudioScanner.scanDir(context, dir, out);
    }

    Logger.info(`scanned ${out.length} songs total`);
    return out;
  }

  // 获取公共存储目录列表（下载目录 + 存储根目录）
  private static getPublicDirs(): string[] {
    const dirs: string[] = [];
    try {
      // getUserDownloadDir() → e.g. /storage/emulated/0/Download
      const downloadDir: string = Environment.getUserDownloadDir();
      dirs.push(downloadDir);
      // 存储根目录 = Download 目录的父目录（/storage/emulated/0/）
      const lastSlash: number = downloadDir.lastIndexOf('/');
      if (lastSlash > 0) {
        dirs.push(downloadDir.substring(0, lastSlash));
      }
    } catch (e) {
      Logger.warn(`getPublicDirs failed: ${JSON.stringify(e)}`);
    }
    return dirs;
  }

  // 扫描单个目录（非递归，只扫一层），把找到的音频追加到 out
  private static async scanDir(context: common.UIAbilityContext, dir: string, out: Song[]): Promise<void> {
    if (!fileIo.accessSync(dir)) {
      return;
    }
    let names: string[];
    try {
      names = fileIo.listFileSync(dir);
    } catch (e) {
      Logger.warn(`listFileSync failed for ${dir}: ${JSON.stringify(e)}`);
      return;
    }
    for (const name of names) {
      const lower: string = name.toLowerCase();
      if (!AUDIO_EXT.some((ext: string) => lower.endsWith(ext))) {
        continue;
      }
      const path: string = `${dir}/${name}`;
      const song: Song = await AudioScanner.readMeta(context, path, name);
      out.push(song);
    }
    Logger.info(`scanDir ${dir}: found ${names.length} entries`);
  }

  private static async saveCover(
    context: common.UIAbilityContext,
    pixelMap: image.PixelMap,
    songPath: string
  ): Promise<string> {
    const coversDir: string = `${context.cacheDir}/covers`;
    if (!fileIo.accessSync(coversDir)) {
      fileIo.mkdirSync(coversDir);
    }
    const safeId: string = songPath.replace(/[^a-zA-Z0-9]/g, '_');
    const coverPath: string = `${coversDir}/${safeId}.jpg`;
    const packer = image.createImagePacker();
    const packOpts: image.PackingOption = { format: 'image/jpeg', quality: 80 };
    const coverFile = fileIo.openSync(coverPath, fileIo.OpenMode.CREATE | fileIo.OpenMode.READ_WRITE);
    try {
      await packer.packToFile(pixelMap, coverFile.fd, packOpts);
    } finally {
      fileIo.closeSync(coverFile);
      await packer.release();
    }
    return coverPath;
  }

  private static async readMeta(
    context: common.UIAbilityContext,
    path: string,
    fallbackName: string
  ): Promise<Song> {
    const song = new Song();
    song.id = `local:${path}`;
    song.source = 'local';
    song.title = fallbackName;
    song.artist = '未知艺术家';
    song.album = '未知专辑';
    song.uri = path;
    let fd: number = -1;
    try {
      const f = fileIo.openSync(path, fileIo.OpenMode.READ_ONLY);
      fd = f.fd;
      const extractor = await media.createAVMetadataExtractor();
      extractor.fdSrc = { fd };
      const meta = await extractor.fetchMetadata();
      if (meta.title) {
        song.title = meta.title;
      }
      if (meta.artist) {
        song.artist = meta.artist;
      }
      if (meta.album) {
        song.album = meta.album;
      }
      if (meta.duration) {
        song.durationMs = Number.parseInt(meta.duration);
      }
      try {
        const pixelMap = await extractor.fetchAlbumCover();
        if (pixelMap !== null && pixelMap !== undefined) {
          song.coverUrl = await AudioScanner.saveCover(context, pixelMap, path);
          await pixelMap.release();
        }
      } catch (_e) {
        // no artwork — leave coverUrl empty
      }
      await extractor.release();
    } catch (e) {
      Logger.warn(`readMeta failed for ${fallbackName}: ${JSON.stringify(e)}`);
    } finally {
      if (fd >= 0) {
        fileIo.closeSync(fd);
      }
    }
    return song;
  }
}
