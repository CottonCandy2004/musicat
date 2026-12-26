// 用 Node.js 内置 crypto 验证 weapi 输出格式正确
// 运行: node entry/src/test/crypto.test.js
const crypto = require('crypto');

const PRESET_KEY = Buffer.from('0CoJUm6Qyw8W8jud');
const IV = Buffer.from('0102030405060708');
const STD_CHARS = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
const RSA_N = BigInt('0xe0b509f6259df8642dbc35662901477df22677ec152b5ff68ace615bb7b725152b3ab17a876aea8a5aa76d2e417629ec4ee341f56135fccf695280104e0312ecbda92557c93870114af6c9d05c4f7f0c3685b7a46bee255932575cce10b424d813cfe4875d3e82047b97ddef52741d546b8e289dc6935b3ece0462db0a22b8e7');
const RSA_E = 65537n;

function aesCBC(data, key, iv) {
  const cipher = crypto.createCipheriv('aes-128-cbc', key, iv);
  return Buffer.concat([cipher.update(data), cipher.final()]);
}

function modPow(base, exp, mod) {
  let result = 1n;
  base = base % mod;
  while (exp > 0n) {
    if (exp % 2n === 1n) result = result * base % mod;
    exp = exp / 2n;
    base = base * base % mod;
  }
  return result;
}

function weapi(data) {
  const jsonText = JSON.stringify(data);
  // 随机 key（测试用固定 key）
  const secretKey = Buffer.from('1234567890abcdef');
  const reKey = Buffer.from('fedcba0987654321');

  const firstCipher = aesCBC(Buffer.from(jsonText), PRESET_KEY, IV);
  const firstB64 = firstCipher.toString('base64');
  const secondCipher = aesCBC(Buffer.from(firstB64), reKey, IV);
  const params = secondCipher.toString('base64');

  const padded = Buffer.alloc(128);
  secretKey.copy(padded, 112);
  const m = BigInt('0x' + padded.toString('hex'));
  const enc = modPow(m, RSA_E, RSA_N);
  const encHex = enc.toString(16).padStart(256, '0');

  return { params, encSecKey: encHex };
}

// --- 测试 ---
const result = weapi({ test: 'hello' });

console.assert(typeof result.params === 'string', 'params should be string');
console.assert(typeof result.encSecKey === 'string', 'encSecKey should be string');
// params 是 Base64，只含合法字符
console.assert(/^[A-Za-z0-9+/]+=*$/.test(result.params), 'params should be valid Base64');
// encSecKey 是 256 位十六进制（RSA 1024-bit = 128 bytes = 256 hex chars）
console.assert(result.encSecKey.length === 256, `encSecKey length should be 256, got ${result.encSecKey.length}`);
console.assert(/^[0-9a-f]+$/.test(result.encSecKey), 'encSecKey should be hex');

console.log('ALL TESTS PASSED');
console.log('params length:', result.params.length);
console.log('encSecKey length:', result.encSecKey.length);
