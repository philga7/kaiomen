import fs from 'node:fs';
import http from 'node:http';
import path from 'node:path';

const types = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.json': 'application/json',
  '.wasm': 'application/wasm',
  '.png': 'image/png',
  '.bin': 'application/octet-stream',
  '.css': 'text/css; charset=utf-8',
  '.svg': 'image/svg+xml',
};

export function hasFileExtension(pathname) {
  const base = pathname.split('/').filter(Boolean).pop() ?? '';
  return base.includes('.');
}

function contentType(file) {
  return types[path.extname(file).toLowerCase()] ?? 'application/octet-stream';
}

function insideRoot(root, file) {
  const normalizedRoot = path.resolve(root);
  const normalized = path.resolve(file);
  return (
    normalized === normalizedRoot ||
    normalized.startsWith(normalizedRoot + path.sep)
  );
}

export function startStaticServer(root) {
  const resolved = path.resolve(root);
  const server = http.createServer((req, res) => {
    const url = new URL(req.url ?? '/', 'http://127.0.0.1');
    let pathname;
    try {
      pathname = decodeURIComponent(url.pathname);
    } catch {
      res.writeHead(400, { 'content-type': 'text/plain; charset=utf-8' });
      res.end('bad path');
      return;
    }
    const requested = path.resolve(resolved, `.${pathname}`);
    if (!insideRoot(resolved, requested)) {
      res.writeHead(400, { 'content-type': 'text/plain; charset=utf-8' });
      res.end('bad path');
      return;
    }

    let file = requested;
    if (fs.existsSync(file) && fs.statSync(file).isDirectory()) {
      file = path.join(file, 'index.html');
    }
    if (!(fs.existsSync(file) && fs.statSync(file).isFile())) {
      if (hasFileExtension(pathname)) {
        res.writeHead(404, {
          'content-type': 'text/plain; charset=utf-8',
          'cache-control': 'no-cache',
        });
        res.end('not found');
        return;
      }
      file = path.join(resolved, 'index.html');
    }
    if (!(fs.existsSync(file) && fs.statSync(file).isFile())) {
      res.writeHead(404, { 'content-type': 'text/plain; charset=utf-8' });
      res.end('not found');
      return;
    }
    res.writeHead(200, {
      'content-type': contentType(file),
      'cache-control': 'no-cache',
    });
    fs.createReadStream(file).pipe(res);
  });

  return new Promise((resolve, reject) => {
    server.once('error', reject);
    server.listen(0, '127.0.0.1', () => {
      const address = server.address();
      const port = typeof address === 'object' && address ? address.port : 0;
      resolve({
        url: `http://127.0.0.1:${port}`,
        close: () =>
          new Promise((done, fail) => {
            server.close((error) => (error ? fail(error) : done()));
          }),
      });
    });
  });
}
