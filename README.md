# Kaiomen

Kaiomen is a gamified Bible reading app for unchurched Gen Z. The tone is curious, not preachy. There are two tracks:

- **The Big Story** — 50 curated story units from Genesis to Revelation.
- **The Discipline** — daily chapter-by-chapter reading with streaks, XP, and Sabbath Mode.

## Platform

Kaiomen is web-first: a responsive app built with Flutter web, designed for mobile browsers first and supported on desktop browsers. Native iOS/Android store builds may come later. See [docs/VISION.md](docs/VISION.md) and [docs/DECISIONS.md](docs/DECISIONS.md).

## Status

Early build; the first vertical slice is in progress. Firebase is configured for web, and `flutter run -d chrome` boots the app ([KIN-77](https://informedcrew.atlassian.net/browse/KIN-77)). Work order lives in [docs/ROADMAP.md](docs/ROADMAP.md); status lives in Jira project KIN.

## Getting started

Prerequisites: Flutter 3.44.5 (stable channel) and Chrome.

```bash
flutter pub get
flutter analyze --fatal-infos
flutter test
flutter build web --release
flutter run -d chrome
```

## Project layout

- `lib/core/` — shared services (including Firebase), router, storage, theme, and constants.
- `lib/shared/` — cross-feature widgets.
- `lib/features/<feature>/` — feature-first screens, providers, and models.
- `assets/content/` — bundled Big Story units and WEB Bible text.
- `tool/` — content build scripts.
- `test/` — unit, widget, and repo checks.
- `docs/` — vision, decisions, roadmap, and technical spec.

## Docs

- [docs/VISION.md](docs/VISION.md) — product vision and platform.
- [docs/DECISIONS.md](docs/DECISIONS.md) — durable product and engineering decisions.
- [docs/ROADMAP.md](docs/ROADMAP.md) — work order.
- [docs/technical_spec.md](docs/technical_spec.md) — technical spec.
- [AGENTS.md](AGENTS.md) — agent and architecture rules.
- [CLAUDE.md](CLAUDE.md) — what the automatic Claude Code PR review checks.
- [CONTRIBUTING.md](CONTRIBUTING.md) — commits, CI, and releases.

## Tracking

Work is tracked in Jira project KIN on [informedcrew.atlassian.net](https://informedcrew.atlassian.net).

## License

© 2026 Sandiebeach LLC. All Rights Reserved. Kaiomen is proprietary software; see [LICENSE](LICENSE) and [COPYRIGHT.md](COPYRIGHT.md).
