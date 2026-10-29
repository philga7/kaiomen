import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import assert from 'node:assert/strict';
import test from 'node:test';

import { hasFileExtension, startStaticServer } from './server.mjs';

test('extension check ignores route segments and catches files', () => {
  assert.equal(hasFileExtension('/chapter/genesis/1'), false);
  assert.equal(hasFileExtension('/profile'), false);
  assert.equal(hasFileExtension('/'), false);
  assert.equal(hasFileExtension('/assets/nope.json'), true);
  assert.equal(hasFileExtension('/main.dart.js'), true);
});

test('serves the shell for routes and 404s a missing asset', async () => {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'kindling-smoke-'));
  fs.writeFileSync(path.join(root, 'index.html'), '<!DOCTYPE html><html></html>');
  fs.writeFileSync(path.join(root, 'main.dart.js'), 'console.log(1);');
  const server = await startStaticServer(root);
  try {
    const shell = await fetch(`${server.url}/profile`);
    assert.equal(shell.status, 200);
    assert.match(shell.headers.get('content-type') ?? '', /text\/html/);
    const body = await shell.text();
    assert.match(body, /DOCTYPE html/);

    const script = await fetch(`${server.url}/main.dart.js`);
    assert.equal(script.status, 200);
    assert.match(script.headers.get('content-type') ?? '', /javascript/);
    assert.equal((await script.text()).startsWith('<'), false);

    const missing = await fetch(`${server.url}/assets/nope.json`);
    assert.equal(missing.status, 404);
    assert.doesNotMatch(missing.headers.get('content-type') ?? '', /text\/html/);
  } finally {
    await server.close();
    fs.rmSync(root, { recursive: true, force: true });
  }
});
