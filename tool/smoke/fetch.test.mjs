import http from 'node:http';
import assert from 'node:assert/strict';
import test from 'node:test';

import { fetchFollowing } from './fetch.mjs';

test('sends the given headers on every hop and keeps the cookie', async () => {
  const server = http.createServer((req, res) => {
    assert.equal(req.headers['cf-access-client-id'], 'test-id');
    if (!req.headers.cookie?.includes('session=1')) {
      res.writeHead(307, {
        location: '/version.json',
        'set-cookie': 'session=1; Path=/; HttpOnly',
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
      'CF-Access-Client-Id': 'test-id',
      'CF-Access-Client-Secret': 'test-secret',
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

test('does not send the headers or cookies to another origin', async () => {
  let seen = 'unset';
  let seenCookie = 'unset';
  const other = http.createServer((req, res) => {
    seen = req.headers['cf-access-client-id'] ?? 'absent';
    seenCookie = req.headers.cookie ?? 'absent';
    res.writeHead(200, { 'content-type': 'text/html' });
    res.end('<html>login</html>');
  });
  await new Promise((resolve) => other.listen(0, '127.0.0.1', resolve));
  const otherPort = other.address().port;
  const first = http.createServer((req, res) => {
    res.writeHead(302, {
      location: `http://localhost:${otherPort}/login`,
      'set-cookie': 'CF_Authorization=session; Path=/; HttpOnly',
    });
    res.end();
  });
  await new Promise((resolve) => first.listen(0, '127.0.0.1', resolve));
  const { port } = first.address();
  try {
    const result = await fetchFollowing(`http://127.0.0.1:${port}/`, {
      'CF-Access-Client-Id': 'test-id',
      'CF-Access-Client-Secret': 'test-secret',
    });
    assert.equal(result.status, 200);
    assert.equal(seen, 'absent');
    assert.equal(seenCookie, 'absent');
  } finally {
    for (const server of [first, other]) {
      await new Promise((resolve, reject) => {
        server.close((error) => (error ? reject(error) : resolve()));
      });
    }
  }
});

test('sends Sec-Fetch-Mode as given (Node fetch would force cors)', async () => {
  let mode = 'unset';
  const server = http.createServer((req, res) => {
    mode = req.headers['sec-fetch-mode'] ?? 'absent';
    res.writeHead(200, { 'content-type': 'text/html' });
    res.end('<html></html>');
  });
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  const { port } = server.address();
  try {
    const result = await fetchFollowing(`http://127.0.0.1:${port}/profile`, {
      'Sec-Fetch-Mode': 'navigate',
    });
    assert.equal(result.status, 200);
    assert.equal(mode, 'navigate');
  } finally {
    await new Promise((resolve, reject) => {
      server.close((error) => (error ? reject(error) : resolve()));
    });
  }
});

test('keeps one value per cookie name across redirects', async () => {
  let seenCookie = 'unset';
  let hops = 0;
  const server = http.createServer((req, res) => {
    hops += 1;
    if (hops === 1) {
      res.writeHead(302, { location: '/two', 'set-cookie': 'CF_Authorization=old; Path=/' });
      res.end();
    } else if (hops === 2) {
      res.writeHead(302, { location: '/three', 'set-cookie': 'CF_Authorization=new; Path=/' });
      res.end();
    } else {
      seenCookie = req.headers.cookie ?? 'absent';
      res.writeHead(200, { 'content-type': 'text/html' });
      res.end('<html></html>');
    }
  });
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  const { port } = server.address();
  try {
    const result = await fetchFollowing(`http://127.0.0.1:${port}/`, {});
    assert.equal(result.status, 200);
    assert.equal(seenCookie, 'CF_Authorization=new');
  } finally {
    await new Promise((resolve, reject) => {
      server.close((error) => (error ? reject(error) : resolve()));
    });
  }
});

test('does not carry a cookie set by another origin back to the first one', async () => {
  let seenCookie = 'unset';
  let firstHits = 0;
  let otherPort = 0;
  const first = http.createServer((req, res) => {
    firstHits += 1;
    if (firstHits === 1) {
      res.writeHead(302, { location: `http://localhost:${otherPort}/login` });
      res.end();
    } else {
      seenCookie = req.headers.cookie ?? 'absent';
      res.writeHead(200, { 'content-type': 'text/html' });
      res.end('<html></html>');
    }
  });
  await new Promise((resolve) => first.listen(0, '127.0.0.1', resolve));
  const { port } = first.address();
  const other = http.createServer((req, res) => {
    res.writeHead(302, {
      location: `http://127.0.0.1:${port}/back`,
      'set-cookie': 'login_host=1; Path=/',
    });
    res.end();
  });
  await new Promise((resolve) => other.listen(0, '127.0.0.1', resolve));
  otherPort = other.address().port;
  try {
    const result = await fetchFollowing(`http://127.0.0.1:${port}/`, {});
    assert.equal(result.status, 200);
    assert.equal(seenCookie, 'absent');
  } finally {
    for (const server of [first, other]) {
      await new Promise((resolve, reject) => {
        server.close((error) => (error ? reject(error) : resolve()));
      });
    }
  }
});
