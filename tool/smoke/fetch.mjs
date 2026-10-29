export async function fetchFollowing(url, headers) {
  let current = url;
  let cookie = '';
  for (let hop = 0; hop < 5; hop += 1) {
    const requestHeaders = cookie ? { ...headers, cookie } : headers;
    const response = await fetch(current, {
      headers: requestHeaders,
      redirect: 'manual',
    });
    if (response.status >= 300 && response.status < 400) {
      const setCookies =
        typeof response.headers.getSetCookie === 'function'
          ? response.headers.getSetCookie()
          : [];
      const pairs = setCookies
        .map((value) => value.split(';')[0])
        .filter(Boolean);
      if (pairs.length > 0) {
        cookie = cookie ? `${cookie}; ${pairs.join('; ')}` : pairs.join('; ');
      }
      const location = response.headers.get('location');
      if (!location) {
        return {
          status: response.status,
          contentType: response.headers.get('content-type') ?? '',
          cacheControl: response.headers.get('cache-control') ?? '',
          body: '',
        };
      }
      current = new URL(location, current).toString();
      continue;
    }
    return {
      status: response.status,
      contentType: response.headers.get('content-type') ?? '',
      cacheControl: response.headers.get('cache-control') ?? '',
      body: await response.text(),
    };
  }
  return { status: 310, contentType: '', cacheControl: '', body: '' };
}
