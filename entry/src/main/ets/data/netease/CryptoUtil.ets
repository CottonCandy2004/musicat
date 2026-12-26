import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { util } from '@kit.ArkTS';

// 手动将 ASCII 字符串转为 Uint8Array，避免依赖全局 TextEncoder
function strToBytes(s: string): Uint8Array {
  const bytes = new Uint8Array(s.length);
  for (let i = 0; i < s.length; i++) {
    bytes[i] = s.charCodeAt(i) & 0xff;
  }
  return bytes;
}

const PRESET_KEY: Uint8Array = strToBytes('0CoJUm6Qyw8W8jud');
const IV: Uint8Array = strToBytes('0102030405060708');
const STD_CHARS: string = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
const RSA_N: bigint =
  BigInt('0xe0b509f6259df8642dbc35662901477df22677ec152b5ff68ace615bb7b725152b3ab17a876aea8a5aa76d2e417629ec4ee341f56135fccf695280104e0312ecbda92557c93870114af6c9d05c4f7f0c3685b7a46bee255932575cce10b424d813cfe4875d3e82047b97ddef52741d546b8e289dc6935b3ece0462db0a22b8e7');
const RSA_E: bigint = 65537n;

async function aesCBC(data: Uint8Array, key: Uint8Array, iv: Uint8Array): Promise<Uint8Array> {
  const keyGen = cryptoFramework.createSymKeyGenerator('AES128');
  const keyBlob: cryptoFramework.DataBlob = { data: key };
  const symKey = await keyGen.convertKey(keyBlob);
  const cipher = cryptoFramework.createCipher('AES128|CBC|PKCS7');
  const ivBlob: cryptoFramework.DataBlob = { data: iv };
  const ivSpec: cryptoFramework.IvParamsSpec = { algName: 'IvParamsSpec', iv: ivBlob };
  await cipher.init(cryptoFramework.CryptoMode.ENCRYPT_MODE, symKey, ivSpec);
  const dataBlob: cryptoFramework.DataBlob = { data: data };
  const result = await cipher.doFinal(dataBlob);
  return result!.data;
}

function modPow(base: bigint, exp: bigint, mod: bigint): bigint {
  let result: bigint = 1n;
  base = base % mod;
  while (exp > 0n) {
    if (exp % 2n === 1n) {
      result = result * base % mod;
    }
    exp = exp / 2n;
    base = base * base % mod;
  }
  return result;
}

function genRandKey16(): Uint8Array {
  const buf = new Uint8Array(16);
  for (let i = 0; i < 16; i++) {
    buf[i] = STD_CHARS.charCodeAt(Math.floor(Math.random() * 62));
  }
  return buf;
}

function reverseKey(key: Uint8Array): Uint8Array {
  const rev = new Uint8Array(16);
  for (let i = 0; i < 16; i++) {
    rev[i] = key[15 - i];
  }
  return rev;
}

function toHex(bytes: Uint8Array): string {
  let hex = '';
  for (let i = 0; i < bytes.length; i++) {
    const b = bytes[i];
    hex += (b < 16 ? '0' : '') + b.toString(16);
  }
  return hex;
}

function bigintToHex256(n: bigint): string {
  return n.toString(16).padStart(256, '0');
}

export interface WeapiParams {
  params: string;
  encSecKey: string;
}

export async function weapi(data: Record<string, string>): Promise<Record<string, string>> {
  const base64Helper = new util.Base64Helper();
  const jsonBytes = strToBytes(JSON.stringify(data));

  const secretKey = genRandKey16();
  const reKey = reverseKey(secretKey);

  // 第一层加密：AES-CBC(jsonBody, presetKey, iv)，结果转 Base64
  const firstCipher: Uint8Array = await aesCBC(jsonBytes, PRESET_KEY, IV);
  // 关键：用 strToBytes 而不是 new TextEncoder().encode()，ArkTS 无全局 TextEncoder
  const firstB64: Uint8Array = strToBytes(base64Helper.encodeToStringSync(firstCipher));

  // 第二层加密：AES-CBC(firstB64, reKey, iv)，结果转 Base64
  const secondCipher: Uint8Array = await aesCBC(firstB64, reKey, IV);
  const params: string = base64Helper.encodeToStringSync(secondCipher);

  // RSA 裸模幂：pad secretKey 到 128 字节（前 112 字节为 0x00，后 16 字节为 secretKey）
  const padded = new Uint8Array(128);
  padded.set(secretKey, 112);
  const paddedHex: string = toHex(padded);
  const m: bigint = BigInt('0x' + paddedHex);
  const encBigint: bigint = modPow(m, RSA_E, RSA_N);
  const encSecKey: string = bigintToHex256(encBigint);

  const result: Record<string, string> = { 'params': params, 'encSecKey': encSecKey };
  return result;
}
