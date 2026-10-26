import { mkdirSync, readFileSync, writeFileSync, existsSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { Resvg } from '@resvg/resvg-js';
import { PNG } from 'pngjs';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '../..');
const amber = [0xc1, 0x7d, 0x3c];

const targets = [
  ['web/favicon.png', 48, 'plain'],
  ['web/icons/apple-touch-icon.png', 180, 'plain'],
  ['web/icons/Icon-192.png', 192, 'plain'],
  ['web/icons/Icon-512.png', 512, 'plain'],
  ['web/icons/Icon-maskable-192.png', 192, 'maskable'],
  ['web/icons/Icon-maskable-512.png', 512, 'maskable'],
  ['assets/brand/kindling-icon-1024.png', 1024, 'plain'],
  ['assets/brand/kindling-icon-60-preview.png', 60, 'plain'],
];

const source = readFileSync(join(root, 'assets/brand/kindling-icon.svg'), 'utf8');

function maskable(svg) {
  const inner = svg.slice(svg.indexOf('>', svg.indexOf('<svg')) + 1, svg.lastIndexOf('</svg>'));
  return [
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">',
    '<rect width="1024" height="1024" fill="#C17D3C"/>',
    `<g transform="translate(102.4 102.4) scale(0.8)">${inner}</g>`,
    '</svg>',
  ].join('\n');
}

function render(path, size, variant) {
  const svg = variant === 'maskable' ? maskable(source) : source;
  const image = new Resvg(svg, {
    fitTo: { mode: 'width', value: size },
    font: { loadSystemFonts: false },
  }).render();
  if (image.width !== size || image.height !== size) {
    throw new Error(`${path}: rendered ${image.width}x${image.height}, expected ${size}x${size}`);
  }
  const pixels = image.pixels;
  for (let i = 3; i < pixels.length; i += 4) {
    if (pixels[i] !== 255) throw new Error(`${path}: non-opaque pixel at byte ${i}`);
  }
  if (variant === 'maskable') {
    for (const [x, y] of [[0, 0], [size - 1, 0], [0, size - 1], [size - 1, size - 1]]) {
      const o = (y * size + x) * 4;
      if (amber.some((c, k) => pixels[o + k] !== c)) {
        throw new Error(`${path}: corner (${x},${y}) is not #C17D3C`);
      }
    }
  }
  const png = new PNG({ width: size, height: size });
  png.data = Buffer.from(pixels);
  return PNG.sync.write(png, { colorType: 2, inputColorType: 6, inputHasAlpha: true });
}

const check = process.argv.includes('--check');
let mismatches = 0;

for (const [path, size, variant] of targets) {
  const bytes = render(path, size, variant);
  const file = join(root, path);
  if (check) {
    if (!existsSync(file)) {
      console.error(`missing: ${path}`);
      mismatches++;
    } else if (!readFileSync(file).equals(bytes)) {
      console.error(`differs: ${path}`);
      mismatches++;
    }
  } else {
    mkdirSync(dirname(file), { recursive: true });
    writeFileSync(file, bytes);
    console.log(`${path} ${size}x${size}`);
  }
}

if (check) {
  if (mismatches > 0) process.exit(1);
  console.log(`all ${targets.length} icons up to date`);
}
