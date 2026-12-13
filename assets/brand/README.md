# Brand assets

## Source

`kindling-icon.svg` is the final Kaiomen app icon (the file name keeps the old `kindling-` prefix), approved Oct 25, 2026. It is the only source for every icon raster.

Palette:

- `#C17D3C` amber background
- `#F7F6F2` cream outer flame
- `#D4956A` inner flame
- `#1A1714` crossed sticks

## Outputs

`tool/brand_icons/generate.mjs` renders each file directly at its size as an opaque RGB PNG.

| File | Size | Purpose |
|------|------|---------|
| `web/favicon.png` | 48×48 | Browser favicon |
| `web/icons/apple-touch-icon.png` | 180×180 | iOS home screen |
| `web/icons/Icon-192.png` | 192×192 | Manifest `any`; HTML boot-screen image |
| `web/icons/Icon-512.png` | 512×512 | Manifest `any` |
| `web/icons/Icon-maskable-192.png` | 192×192 | Manifest `maskable` (mark inset 10% per side on full-bleed `#C17D3C`) |
| `web/icons/Icon-maskable-512.png` | 512×512 | Manifest `maskable` (mark inset 10% per side on full-bleed `#C17D3C`) |
| `assets/brand/kindling-icon-1024.png` | 1024×1024 | Opaque master for native icon sets |
| `assets/brand/kindling-icon-60-preview.png` | 60×60 | Small-size legibility preview |

## Regenerate

```bash
cd tool/brand_icons && npm ci && npm run generate
```

Run `npm run check` to confirm the committed PNGs match the SVG. CI runs the same command (`npm ci && npm run check` in `tool/brand_icons` with npm cache) and fails when icons are missing or stale.

### Check tolerance (KIN-96)

`--check` compares **per-pixel RGB** values, not PNG byte identity. Each RGB channel may differ by at most **±2** from the regenerated pixels (`PIXEL_TOLERANCE = 2` in `tool/brand_icons/generate.mjs`). Alpha must still match exactly (opaque). This absorbs small macOS vs Linux resvg drift while still catching a hand-edited or outdated icon.

The rasterizer is pinned: `@resvg/resvg-js` 2.6.2 and `pngjs` 7.0.0, exact versions in `package.json` and the lockfile.

## Rule

Edit the SVG, re-run the generator, and commit the SVG and PNGs together. Never hand-export icons.

## Native

Native iOS/Android icon sets are [KIN-49](https://informedcrew.atlassian.net/browse/KIN-49). Start from `kindling-icon-1024.png`.
