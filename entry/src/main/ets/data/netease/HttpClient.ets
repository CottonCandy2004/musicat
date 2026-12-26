import { http } from '@kit.NetworkKit';
import { weapi } from './CryptoUtil';
import { CookieStore } from './CookieStore';
import { Logger } from '../../common/Logger';

const BASE_URL: string = 'https://music.163.com';
const UA: string = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/148.0.0.0 Safari/537.36';

function toWeapiUrl(path: string): string {
  const replaced = path.replace(/\/\w*api\//, '/weapi/');
  return BASE_URL + replaced;
}

function toFormBody(params: Record<string, string>): string {
  return Object.keys(params)
    .map((k: string) => `${encodeURIComponent(k)}=${encodeURIComponent(params[k])}`)
    .join('&');
}

// 生成 n 位随机小写十六进制字符串（用于 NMTID 等一次性 cookie）
function generateHex(n: number): string {
  const chars = '0123456789abcdef';
  let s = '';
  for (let i = 0; i < n; i++) {
    s += chars.charAt(Math.floor(Math.random() * 16));
  }
  return s;
}

export class HttpClient {
  static async postWeapi(
    path: string,
    body: Record<string, string>
  ): Promise<Record<string, Object>> {
    let cookieStr: string = await CookieStore.load();
    const url: string = toWeapiUrl(path);

    // login 接口注入一次性 NMTID cookie（绕过风控）
    if (url.includes('login')) {
      cookieStr = `${cookieStr}; NMTID=${generateHex(32)}`;
    }

    // 将 csrf_token 注入请求参数（大部分需要登录的接口均需要）
    const csrf: string = await CookieStore.getCsrf();
    const params: Record<string, string> = {};
    for (const k of Object.keys(body)) {
      params[k] = body[k];
    }
    if (csrf.length > 0) {
      params['csrf_token'] = csrf;
    }

    const encrypted: Record<string, string> = await weapi(params);
    const formBody: string = toFormBody(encrypted);

    const req = http.createHttp();
    try {
      const response = await req.request(url, {
        method: http.RequestMethod.POST,
        header: {
          'Content-Type': 'application/x-www-form-urlencoded',
          'Referer': 'https://music.163.com',
          'User-Agent': UA,
          'Cookie': cookieStr,
        },
        extraData: formBody,
        expectDataType: http.HttpDataType.OBJECT,
        connectTimeout: 10000,
        readTimeout: 10000,
      });

      const responseHeader = response.header as Record<string, Object>;
      const setCookieObj = responseHeader['set-cookie'];
      if (setCookieObj) {
        await CookieStore.save(`${setCookieObj}`);
      }

      // 部分接口 Content-Type 不是 application/json，HarmonyOS 不会自动解析，
      // result 会是原始字符串，需要手动 JSON.parse。
      const rawResult = response.result;
      let json: Record<string, Object>;
      try {
        json = JSON.parse(`${rawResult}`) as Record<string, Object>;
      } catch (_e) {
        json = rawResult as Record<string, Object>;
      }

      const code = json['code'] as number;
      if (code !== 200) {
        Logger.warn(`HttpClient ${path} code=${code}`);
        throw new Error(`API error code=${code}`);
      }
      return json;
    } finally {
      req.destroy();
    }
  }
}
