# KIN-168 — Ledger tokens and type

First child of KIN-167. Foundations only; screens adopt them in KIN-169 onward.

## Tasks

1. **Colors.** `AppColors` gains `rule`/`ruleDark`, `ruleStrong`/`ruleStrongDark`, `amberInk`, `amberWash`/`amberWashDark`. `KindlingColors` exposes `rule`, `ruleStrong`, `amberInk` (light `amberInk`, dark `amberLight`) and `amberWash`. No new hues.
2. **Scales.** `lib/core/theme/app_spacing.dart`: `AppSpacing` (4, 8, 12, 16, 24) and `AppRadius` (chip 4, control 6, inner 8, panel 10).
3. **Type.** Lora for display and headline, Geist for body, title and label (replacing Inter). `LedgerText` theme extension (`lib/core/theme/ledger_text.dart`) with Geist Mono `meta` 12/18, `kicker` 11/16 w500 tracked 0.08em (uppercase via `LedgerText.kickerText`), `chip` 10/14. Read with `LedgerText.of(context)`.
4. **Theme.** `ColorScheme.outline` and dividers use `rule`. Cards: elevation 0, 1px `rule` border, panel radius. Buttons: elevation 0, control radius; outlined buttons get the 1px `rule` side; text and outlined buttons default to `amberInk`.
5. **Small amber text.** Labels, nav labels, verse numbers, progress percents, kickers and text-button labels that used `AppColors.amber` now use `KindlingColors.of(context).amberInk`. Icons, fills and large display type keep `AppColors.amber`.
6. **Guards.** `test/core/theme/ledger_tokens_test.dart` pins values, scales, theme shape, fonts and contrast (every `KindlingColors` text color at least 4.5:1 on parchment, surface, card and amberWash in both themes). `test/repo/no_hardcoded_colors_test.dart` bans `Color(0x…)` and `Color.fromARGB/RGBO` outside `lib/core/theme` (KIN-46, KIN-47).

## Out of scope

Restyling screens with the new tokens and widgets (KIN-169 to KIN-175). Web bundle budget check waits for KIN-91.
