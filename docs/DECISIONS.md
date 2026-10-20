# Kindling decisions

Short record of product/engineering choices that agents and humans should not rediscover from chat. Newest first. When a decision changes, update this file in the same change set as Jira/ROADMAP.

---

## 2026-10-20 — Web-first on Flutter web (no rewrite)

**Status:** Accepted  
**Jira:** [KIN-75](https://informedcrew.atlassian.net/browse/KIN-75) (epic), docs baseline [KIN-76](https://informedcrew.atlassian.net/browse/KIN-76)

### Context

Kindling was planned as a native iOS/Android Flutter app. The preferred go-to-market is now a **responsive mobile-browser** experience with desktop browser support.

### Decision

1. Stay on **Flutter** and ship **Flutter web** as the primary target.
2. **No rewrite** — reuse existing `lib/` feature-first / Riverpod / GoRouter / Hive architecture.
3. Treat App Store / Play / TestFlight work as **native-later** (re-baseline under [KIN-89](https://informedcrew.atlassian.net/browse/KIN-89)).
4. Public web deploy waits on Firestore security rules ([KIN-58](https://informedcrew.atlassian.net/browse/KIN-58)) and Hosting ([KIN-83](https://informedcrew.atlassian.net/browse/KIN-83)).
5. Hardening that was gated on “before TestFlight” is gated on **before the first public web deploy** (KIN-67/68/73 comments).

### Consequences

- Firebase needs a **web** app + authorised domains ([KIN-77](https://informedcrew.atlassian.net/browse/KIN-77), KIN-56/57).
- Native-only plugins need web guards ([KIN-78](https://informedcrew.atlassian.net/browse/KIN-78)).
- Auth on web uses popup/redirect; guest→account upgrade is the main durability guard ([KIN-85](https://informedcrew.atlassian.net/browse/KIN-85), KIN-24–27).
- Notifications on web are an open decision (Web Push vs defer): [KIN-86](https://informedcrew.atlassian.net/browse/KIN-86).
- Vision narrative: [VISION.md](VISION.md). Ordering: [ROADMAP.md](ROADMAP.md).

### Rejected alternatives

- Rewrite in React/Next (or similar) — discarded; Flutter web reuses the existing app.
- Stay native-first for MVP — discarded; web-first is the current product path.
