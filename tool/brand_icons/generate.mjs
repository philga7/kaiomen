import { mkdirSync, readFileSync, writeFileSync, existsSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { Resvg } from '@resvg/resvg-js';
import { PNG } from 'pngjs';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '../..');
const amber = [0xc1, 0x7d, 0x3c];

/** Max absolute difference allowed per RGB channel when `--check` compares
 *  regenerated pixels to a committed PNG. Documented in assets/brand/README.md
 *  and docs/DECISIONS.md (KIN-96). Softens macOS vs Linux resvg byte drift. */
const PIXEL_TOLERANCE = 2;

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

function renderPixels(path, size, variant) {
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
  return pixels;
}

function encodePng(pixels, size) {
  const png = new PNG({ width: size, height: size });
  png.data = Buffer.from(pixels);
  return PNG.sync.write(png, { colorType: 2, inputColorType: 6, inputHasAlpha: true });
}

/** Compare regenerated RGBA pixels to a committed PNG within PIXEL_TOLERANCE. */
function pixelsMatchCommitted(path, size, renderedRgba, fileBytes) {
  let committed;
  try {
    committed = PNG.sync.read(fileBytes);
  } catch (err) {
    console.error(`unreadable: ${path}: ${err.message}`);
    return false;
  }
  if (committed.width !== size || committed.height !== size) {
    console.error(
      `size: ${path}: committed ${committed.width}x${committed.height}, expected ${size}x${size}`,
    );
    return false;
  }
  const a = renderedRgba;
  const b = committed.data;
  if (a.length !== b.length) {
    console.error(`buffer: ${path}: length ${a.length} vs ${b.length}`);
    return false;
  }
  for (let i = 0; i < a.length; i += 4) {
    for (let c = 0; c < 3; c++) {
      if (Math.abs(a[i + c] - b[i + c]) > PIXEL_TOLERANCE) {
        const px = i / 4;
        const x = px % size;
        const y = (px / size) | 0;
        console.error(
          `differs: ${path} at (${x},${y}) channel ${c}: ` +
            `got ${b[i + c]}, expected ${a[i + c]} (±${PIXEL_TOLERANCE})`,
        );
        return false;
      }
    }
    // Alpha: committed RGB PNGs decode as opaque 255; require exact match.
    if (a[i + 3] !== b[i + 3]) {
      console.error(`differs: ${path}: alpha mismatch at byte ${i + 3}`);
      return false;
    }
  }
  return true;
}

const check = process.argv.includes('--check');
let mismatches = 0;

for (const [path, size, variant] of targets) {
  const file = join(root, path);
  try {
    const pixels = renderPixels(path, size, variant);
    if (check) {
      if (!existsSync(file)) {
        console.error(`missing: ${path}`);
        mismatches++;
      } else if (!pixelsMatchCommitted(path, size, pixels, readFileSync(file))) {
        mismatches++;
      }
    } else {
      mkdirSync(dirname(file), { recursive: true });
      writeFileSync(file, encodePng(pixels, size));
      console.log(`${path} ${size}x${size}`);
    }
  } catch (err) {
    if (check) {
      console.error(err.message || err);
      mismatches++;
    } else {
      throw err;
    }
  }
}

if (check) {
  if (mismatches > 0) process.exit(1);
  console.log(
    `all ${targets.length} icons up to date (RGB ±${PIXEL_TOLERANCE} per channel)`,
  );
}
