import http from 'node:http';
import assert from 'node:assert/strict';
import test from 'node:test';

import { fetchFollowing } from './fetch.mjs';

test('follows one redirect and keeps the cookie', async () => {
  const server = http.createServer((req, res) => {
    if (!req.headers.cookie?.includes('bypass=1')) {
      res.writeHead(307, {
        location: '/version.json',
        'set-cookie': 'bypass=1; Path=/; HttpOnly',
      });
      res.end();
      return;
    }
    res.writeHead(200, {
      'content-type': 'application/json',
      'cache-control': 'no-cache',
    });
    res.end('{"sha":"abc"}');
  });
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  const { port } = server.address();
  try {
    const result = await fetchFollowing(`http://127.0.0.1:${port}/version.json`, {
      'x-vercel-protection-bypass': 'test-secret',
    });
    assert.equal(result.status, 200);
    assert.match(result.contentType, /json/);
    assert.equal(JSON.parse(result.body).sha, 'abc');
  } finally {
    await new Promise((resolve, reject) => {
      server.close((error) => (error ? reject(error) : resolve()));
    });
  }
});
