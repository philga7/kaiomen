import http from 'node:http';
import https from 'node:https';

// Follows up to five redirects by hand, keeping cookies. The given headers
// (the Access service token, KIN-155) and any collected cookies go only to the
// first URL's origin, so a redirect to another host, such as an Access login
// page, never receives them.
//
// Uses node:http and node:https, not fetch: Node's fetch always sends
// `Sec-Fetch-Mode: cors`, and Web smoke must send `navigate` for page checks.
export async function fetchFollowing(url, headers) {
  const origin = new URL(url).origin;
  let current = url;
  // One value per cookie name; a later Set-Cookie replaces an earlier one.
  const cookies = new Map();
  for (let hop = 0; hop < 5; hop += 1) {
    // Cookies set along the way (an Access session, for one) stay on that origin too.
    const sameOrigin = new URL(current).origin === origin;
    const hopHeaders = sameOrigin ? headers : {};
    const cookie = [...cookies].map(([name, value]) => `${name}=${value}`).join('; ');
    const requestHeaders =
      sameOrigin && cookie ? { ...hopHeaders, cookie } : hopHeaders;
    const response = await get(current, requestHeaders);
    const header = (name) => {
      const value = response.headers[name];
      return Array.isArray(value) ? value.join(', ') : (value ?? '');
    };
    if (response.status >= 300 && response.status < 400) {
      const setCookies = response.headers['set-cookie'] ?? [];
      // Only the first origin's cookies are kept, and only that origin gets them.
      if (sameOrigin) {
        for (const setCookie of setCookies) {
          const pair = setCookie.split(';')[0];
          const eq = pair.indexOf('=');
          if (eq > 0) cookies.set(pair.slice(0, eq).trim(), pair.slice(eq + 1));
        }
      }
      const location = header('location');
      if (!location) {
        return {
          status: response.status,
          contentType: header('content-type'),
          cacheControl: header('cache-control'),
          body: '',
        };
      }
      current = new URL(location, current).toString();
      continue;
    }
    return {
      status: response.status,
      contentType: header('content-type'),
      cacheControl: header('cache-control'),
      body: response.body,
    };
  }
  return { status: 310, contentType: '', cacheControl: '', body: '' };
}

function get(url, headers) {
  const target = new URL(url);
  const client = target.protocol === 'https:' ? https : http;
  return new Promise((resolve, reject) => {
    const request = client.get(target, { headers, timeout: 30000 }, (res) => {
      const chunks = [];
      res.on('data', (chunk) => chunks.push(chunk));
      res.on('end', () =>
        resolve({
          status: res.statusCode ?? 0,
          headers: res.headers,
          body: Buffer.concat(chunks).toString('utf8'),
        }),
      );
      res.on('error', reject);
    });
    request.on('timeout', () => request.destroy(new Error(`timed out: ${url}`)));
    request.on('error', reject);
  });
}
