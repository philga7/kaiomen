# KIN-48 — Final Kindling app icon + web icon set

**Jira:** [KIN-48](https://informedcrew.atlassian.net/browse/KIN-48) (epic KIN-9). Approach: SDD.
**Spec:** the KIN-48 ship prompt (Phil approved the final mark Oct 25, 2026) + Phil's Oct 23 KIN-48 comment (replace the interim sources, regenerate web icons). Web-first; native iOS/Android icon sets are out of scope (KIN-49).

## Global constraints

- Final SVG source lives at `assets/brand/kindling-icon.svg`, committed **verbatim** (Task 1 has the exact bytes).
- Exact palette: background `#C17D3C`, outer flame `#F7F6F2`, inner flame `#D4956A`, crossed sticks `#1A1714`.
- Every PNG is produced by the generator; no hand exports. The rasterizer is pinned by exact version plus a committed `package-lock.json`.
- Every generated PNG is opaque **RGB** (PNG color type 2, no alpha channel).
- Re-running the generator produces byte-identical files (`git status` clean).
- `web/manifest.json` keeps `theme_color` `#C17D3C` and `background_color` `#F7F6F2`.
- `web/favicon.png` stays PNG only; no `favicon.ico`.
- Root `package.json` stays release tooling only; do not add generator deps there.
- Repo conventions: `flutter analyze --fatal-infos` clean; tests in `test/repo/`.
- No commits squashing; the controller squashes into one `feat(KIN-48): final Kindling app icon and web icon set` commit at the end.

## Task 1: SVG source, pinned generator, generated icons, interim retired

**Files:**
- Create `assets/brand/kindling-icon.svg` with exactly this content (trailing newline after `</svg>`):

```svg
<?xml version="1.0" encoding="UTF-8"?>
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" role="img" aria-label="Kindling icon">
  <rect width="1024" height="1024" fill="#C17D3C"/>
  <path fill="#F7F6F2" d="M512 90 C370 280 248 400 248 575 C248 725 364 815 512 815 C660 815 776 725 776 575 C776 400 654 280 512 90 Z"/>
  <path fill="#D4956A" d="M512 350 C448 440 396 505 396 595 C396 675 448 728 512 728 C576 728 628 675 628 595 C628 505 576 440 512 350 Z"/>
  <g fill="#1A1714">
    <rect x="292" y="836" width="440" height="68" rx="34" transform="rotate(16 512 870)"/>
    <rect x="292" y="836" width="440" height="68" rx="34" transform="rotate(-16 512 870)"/>
  </g>
</svg>
```

- Create `tool/brand_icons/package.json`: `"private": true`, `"type": "module"`, `"engines": {"node": ">=22"}`, script `"generate": "node generate.mjs"` and `"check": "node generate.mjs --check"`, devDependencies pinned **exactly** (no `^`/`~`): `"@resvg/resvg-js": "2.6.2"`, `"pngjs": "7.0.0"`. Run `npm install` in that directory and commit the resulting `tool/brand_icons/package-lock.json`. `node_modules/` is already git-ignored.
- Create `tool/brand_icons/generate.mjs` (ES module, no other deps):
  - Resolve the repo root from the script location (`../..`), not from `cwd`.
  - Read `assets/brand/kindling-icon.svg`.
  - Render each target directly at its pixel size with `new Resvg(svg, { fitTo: { mode: 'width', value: size }, font: { loadSystemFonts: false } })`; take `.render().pixels` (RGBA).
  - Assert every alpha byte is 255; throw naming the output if not.
  - Encode with pngjs as RGB: `PNG.sync.write(png, { colorType: 2, inputColorType: 6, inputHasAlpha: true })`.
  - Targets (path → size, variant):
    - `web/favicon.png` → 48, plain
    - `web/icons/apple-touch-icon.png` → 180, plain
    - `web/icons/Icon-192.png` → 192, plain
    - `web/icons/Icon-512.png` → 512, plain
    - `web/icons/Icon-maskable-192.png` → 192, maskable
    - `web/icons/Icon-maskable-512.png` → 512, maskable
    - `assets/brand/kindling-icon-1024.png` → 1024, plain
    - `assets/brand/kindling-icon-60-preview.png` → 60, plain (legibility preview for review; committed)
  - **Maskable variant:** wrap the source mark in a new 1024 SVG: full-bleed `<rect width="1024" height="1024" fill="#C17D3C"/>`, then the source's inner content (everything between the source's opening `<svg …>` tag and `</svg>`) inside `<g transform="translate(102.4 102.4) scale(0.8)">` — the mark inset 10% per side, inside the maskable safe zone (80% circle). After rendering, assert the four corner pixels are exactly `#C17D3C`.
  - Default mode writes files (create parent dirs) and logs each path + size. `--check` mode renders in memory, compares bytes with files on disk, prints each mismatch/missing file and exits 1 if any differ, else exits 0.
- Run `npm run generate` (from `tool/brand_icons/`); commit all eight PNGs.
- Delete `assets/brand/kindling-mark-interim.svg` and `assets/brand/kindling-mark-interim-1024.png`.
- In `test/repo/web_shell_test.dart`, replace the `interim brand source and web icons exist` test with `final brand source exists and interim mark is retired`: asserts `assets/brand/kindling-icon.svg` and `assets/brand/kindling-icon-1024.png` exist, both interim files do **not** exist, and the six web icon files exist (same list as today).

**Verify:** `npm run generate` then `npm run check` exits 0 and `git status --porcelain` shows no PNG changes after a second `generate`; `file` reports `8-bit/color RGB` at the declared sizes; `flutter test test/repo/web_shell_test.dart` passes.

## Task 2: manifest.json + index.html match the generated files; header-level tests

**Files:** `web/manifest.json`, `web/index.html`, `test/repo/web_shell_test.dart`.

- `web/manifest.json` icons array, exactly four entries, each with explicit `purpose`:
  - `icons/Icon-192.png`, `192x192`, `image/png`, `"purpose": "any"`
  - `icons/Icon-512.png`, `512x512`, `image/png`, `"purpose": "any"`
  - `icons/Icon-maskable-192.png`, `192x192`, `image/png`, `"purpose": "maskable"`
  - `icons/Icon-maskable-512.png`, `512x512`, `image/png`, `"purpose": "maskable"`
  - Keep every other field unchanged (theme `#C17D3C`, background `#F7F6F2`).
- `web/index.html`: `<link rel="apple-touch-icon" sizes="180x180" href="icons/apple-touch-icon.png">` and `<link rel="icon" type="image/png" sizes="48x48" href="favicon.png"/>`. Boot-screen `<img src="icons/Icon-192.png" …>` stays. Change nothing else.
- Tests in `test/repo/web_shell_test.dart` (add a small private helper that reads a PNG's IHDR from bytes: signature check, width = bytes 16–19 big-endian, height = 20–23, color type = byte 25; `dart:io` + `dart:typed_data` only, no new packages):
  - Every manifest icon: file exists under `web/`, IHDR width×height equals declared `sizes`, `type` is `image/png`, `purpose` is `any` or `maskable`; both maskable sizes (192, 512) are present.
  - Every generated PNG (the eight Task 1 targets) is color type 2 (RGB, no alpha) — this is the "maskable edges opaque" and "1024 has no alpha" guard.
  - `assets/brand/kindling-icon-1024.png` is 1024×1024; `web/icons/apple-touch-icon.png` is 180×180; `web/favicon.png` is 48×48.
  - `index.html` declares `sizes="180x180"` on the apple-touch-icon link and `sizes="48x48"` on the favicon link, and every icon `href`/`src` it references exists under `web/`.

**Verify:** `flutter test test/repo/web_shell_test.dart`; `flutter analyze --fatal-infos`.

## Task 3: Docs — brand README, DECISIONS, ROADMAP

**Files:** `assets/brand/README.md`, `docs/DECISIONS.md`, `docs/ROADMAP.md`, `test/repo/web_shell_test.dart` (only if a ROADMAP assertion must change).

- `assets/brand/README.md`: rewrite with no "interim" wording. Title `# Brand assets`. Sections: what `kindling-icon.svg` is (final mark, approved Oct 25, 2026, palette list), what the generator emits (table of the eight outputs with size and purpose), how to run it (`cd tool/brand_icons && npm ci && npm run generate`; `npm run check` to confirm committed PNGs are current), the pinned rasterizer (`@resvg/resvg-js` 2.6.2 + `pngjs` 7.0.0, exact versions in `package.json` + lockfile), the rule "edit the SVG, re-run, commit SVG + PNGs together; never hand-export", and that native iOS/Android sets are [KIN-49](https://informedcrew.atlassian.net/browse/KIN-49) and should start from `kindling-icon-1024.png`.
- `docs/DECISIONS.md`: new top entry `## 2026-10-25 — Final Kindling app icon; interim mark retired`, Status Accepted, Jira KIN-48 (epic KIN-9). Context: KIN-81 shipped an interim web mark. Decision: final icon chosen Oct 25, 2026 — amber `#C17D3C` background, cream `#F7F6F2` outer flame, `#D4956A` inner flame, `#1A1714` crossed sticks; source `assets/brand/kindling-icon.svg`; every raster generated by `tool/brand_icons` with a pinned rasterizer (resvg); maskable icons inset the mark 10% per side on an amber full-bleed; web-only, native sets stay KIN-49. Consequences: interim files removed; 1024 opaque PNG ready for native. In the 2026-10-23 KIN-81 entry, append a short line under Consequences: `Superseded for icons by 2026-10-25 (KIN-48): the interim mark is retired.` In the plugin table, change the `flutter_launcher_icons` row's "Interim web icons → KIN-81 / KIN-48." to "Web icons → KIN-48 (`tool/brand_icons`)." Do not otherwise rewrite history.
- `docs/ROADMAP.md`: in the KIN-75 web-first table, add a row after KIN-81: `| 5b | [KIN-48](https://informedcrew.atlassian.net/browse/KIN-48) | Final app icon + web icon set (epic KIN-9; web-only, native → KIN-49) — **In Progress** | SDD |`. In the Sequence table "Analytics / Lottie / Dark / Icon" row, change "icon/splash partly via KIN-81 on web" to "web icon final via KIN-48; native icon/splash KIN-49/50". Do not change Current next. Keep every string the existing ROADMAP test asserts.

**Verify:** `flutter test test/repo/`; links render as valid Markdown.
