# KIN-169 — Ledger widgets

Second child of KIN-167. Shared widgets under `lib/core/widgets/ledger/`; screens adopt them in KIN-170 onward.

Approach: `/subagent-driven-development` per the ticket (several new public widgets). Built in one Claude thread, tests first, task by task.

## Design calls (Phil, 2026-12-19 ET; recommendations taken unless he answers otherwise)

1. Panel fill is `surface`; NowBox keeps the `card` fill.
2. Caution chip: derived `AppColors.cautionInk` #B5461A on light (5.0:1 on parchment), `streakOrange` on dark.
3. Positive chip: `correctGreen` on light, derived `AppColors.correctGreenLight` #6FA84A on dark (6.4:1).
4. HairlineProgress is built here; the four existing bars move in their screen tickets (KIN-171/173/174).
5. The wide-window rail gets the same restyle as the bottom bar.
6. Icons stay above the mono labels.

## Tasks

1. **Tokens.** `AppColors.cautionInk`, `AppColors.correctGreenLight`; `KindlingColors.positiveInk` and `cautionInk`. Contrast pinned in `ledger_tokens_test.dart`.
2. **Text helpers.** `Kicker` (uppercase kicker style, `textSecondary` by default) and `MetaText` (meta style).
3. **LedgerPanel.** `surface` fill, 1px `rule`, radius 10, optional kicker + trailing action. States: content, empty (one line), loading (three still skeleton bars, announced as loading).
4. **LedgerRow.** 1px top `rule`; leading meta, content, trailing mono figure. `highlighted` adds the `amberWash` fill and an inset 3px amber bar drawn as a fill.
5. **LabelChip.** Uppercase `chip` style, radius 4, 1px border; neutral/accent/positive/caution. Reads its words out in sentence case.
6. **NowBox.** `card` fill, radius 8, inline kicker (default "Now") then the sentences.
7. **HairlineProgress.** 3px track (`rule`), amber or gold fill, optional mono label row; exposes its percent to screen readers. No animation.
8. **AppShell.** Bottom bar and rail: 1px top `rule`, mono uppercase labels, 2px amber bar on the active item, targets at least 44px. Destinations are custom widgets inside `NavigationBar`, so its tab bar/tab roles and the sentence-case labels screen readers hear are unchanged.

9. **LedgerText.of fallback.** Returns styles built from the theme when the extension is missing (bare `ThemeData` in tests), instead of throwing.

## Tests

Each widget in light and dark; highlighted row; chip semantics; loading state; AppShell bar height, active bar, semantics labels and tab roles.
