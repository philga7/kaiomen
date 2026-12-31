# KIN-47: Dark mode contrast and palette colors

Approach: `/subagent-driven-development` (Phil, 2026-12-30). Several screens plus theme tokens.

**Spec:** KIN-47 comment 10828 (v0.41.2 dark mode QA pass), and the design calls below.

## Global constraints

- Targets in dark mode: small text 4.5:1. Icons, control outlines, controls and progress tracks 3:1.
- Every dark color is an `AppColors` token or a blend of tokens. No color literals outside `lib/core/theme`.
- **Light mode is pixel-identical**, except the System appearance tile. Every new color takes the exact light value the widget uses today.
- `ruleDark` #2E2B27 stays for decorative lines: panel borders, dividers, header and footer rules, chart-free separators. `rule` and `ruleStrong` keep their values.
- No behavior, layout, copy or semantics change. Focus wrappers add no semantics nodes and no tab stops.
- White on amber buttons (3.35:1) was accepted earlier. Leave it.
- Format only the files you change. Use `flutter test --concurrency=4`.

## Design calls

1. **System tile:** left half looks like the Light tile, right half like the Dark one, in both themes.
2. **Keyboard focus, dark:** a 2px `amberLight` outline (6.8:1 on `surfaceDark`) plus a faint amber fill. Amber buttons get a 2px `parchment` outline. No fill alone can pass: one at 3:1 against the row leaves secondary text near 2.2:1.
3. **Time picker:** Flutter's picker, themed. Not replaced.
4. **Controls and tracks, dark:** new token `controlDark` #76726B, the midpoint of `ruleStrongDark` and `textSecondaryDark`. At least 3.07:1 on every dark background in use. Progress bars get a 2px gap between fill and track, since amber on this track is only 1.4:1.

## Findings to code

| Finding | Where | Today | Becomes (dark) |
|---|---|---|---|
| Unselected radio | `settings_screen.dart` `_ReadingPlanCard` | `card` | `control` |
| Calendar day numbers | `profile_screen.dart` `_CalendarDayCell` | `card` | `textSecondary` |
| Calendar rings, Missed legend | `_CalendarDayCell`, `_LegendItem` | `card` | `control` |
| Week-strip boxes | `home_screen.dart` `_WeekStrip` | `rule`, `ruleStrong` (REST) | `control` |
| XP track, reader track | `hairline_progress.dart` | `rule` | `control`, with a gap |
| Focused list row, its text | `stories_screen.dart` InkWell over the row | theme `focusColor`, amber at 32% | ring, amber at 8% |
| Quiz letter outlines | `label_chip.dart` neutral | `ruleStrong` | `control` |
| Picker selected number | theme `onPrimary` white on `amberLight` | seed defaults | `textPrimary` on `amberLight`, 7.1:1 |
| Focused rail and tab labels | `app_shell.dart` | theme `focusColor` | ring, amber at 8% |
| Picker browns, olive, pale tints (D3) | `ColorScheme.fromSeed` in `app_theme.dart` | generated | palette roles |
| Tooltip (D4) | no `tooltipTheme` | Material default | `cardDark` box, `parchment` text |
| Same causes, not in the QA table | Profile level bar, quiz step bar, onboarding dots and chips, Settings chips, tiles and plan cards, outlined buttons | `card`, `rule`, `ruleStrong` | `control` |

No widget holds a color literal; `test/repo/no_hardcoded_colors_test.dart` already guards that. What bypasses the palette is the generated `ColorScheme` and Material's defaults.

## Task 1: Tokens and theme

Files: `lib/core/theme/app_colors.dart`, `kindling_colors.dart`, `app_theme.dart`; tests in `test/core/theme/`.

1. `AppColors.controlDark = Color(0xFF76726B)`, documented like its neighbors.
2. `KindlingColors`:
   - `Color control({required Color light})`: `controlDark` in dark, else `light`. The argument exists because light mode keeps each widget's present color.
   - `WidgetStateProperty<BorderSide> outlinedSide({required Color light})`: in dark, a 2px `amberLight` side when focused, else 1px `controlDark`; in light, 1px `light` always.
3. `AppTheme.dark` only:
   - Every `ColorScheme` role a widget can paint comes from `AppColors`. `primary` amberLight, `onPrimary` textPrimary, `secondary`/`tertiary` amberLight with `on*` textPrimary, all `*Container` amberWashDark with `on*Container` amberLight, `surfaceDim`/`surfaceContainerLowest` parchmentDark, `surface`/`surfaceContainerLow`/`surfaceContainer` surfaceDark, `surfaceContainerHigh`/`surfaceContainerHighest`/`surfaceBright` cardDark, `outline` and `outlineVariant` ruleDark, `error` streakOrange with `onError` textPrimary, `errorContainer` cardDark with `onErrorContainer` streakOrange, `inverseSurface` cardDark, `onInverseSurface` parchment, `inversePrimary` amberLight, `surfaceTint` amberLight, and the `*Fixed*` roles in the same spirit. `shadow`/`scrim` stay black.
   - `focusColor`: amber at alpha 0.08. Light keeps 0.32.
   - Buttons: outlined and text buttons and icon buttons get a 2px `amberLight` side when focused; filled and elevated ones a 2px `parchment` side with `strokeAlignOutside`. Outlined's resting side is `controlDark`. Light keeps today's sides.
   - `timePickerTheme` (null in light): `backgroundColor` surfaceDark; shape keeps radius 28 with a 1px `ruleDark` side; dial background cardDark, hand amberLight, dial text textPrimary when selected else parchment; hour/minute and AM/PM fill amberLight with textPrimary text when selected, else cardDark with parchment text (AM/PM unselected: transparent with textSecondaryDark text); `dayPeriodBorderSide` controlDark; help text textSecondaryDark; entry mode icon parchment; an `inputDecorationTheme` for typing mode with a cardDark fill, `controlDark` enabled border, 2px amberLight focused border, streakOrange error borders. Text in the typing fields must reach 4.5:1 on its fill, focused or not.
   - `tooltipTheme` (null in light): cardDark fill, 1px `controlDark` border, radius `AppRadius.chip`, parchment text at the default size.
   - `textSelectionTheme` (null in light): cursor and handles amberLight, selection amber at 0.32.
4. Tests, first and failing:
   - Contrast table for the dark tokens: `controlDark` at 3:1 on parchmentDark, surfaceDark, cardDark, amberWashDark, and on surfaceDark with `textSecondaryDark` at 10% over it (what sits behind the radio); `textSecondaryDark` at 4.5:1 on each of those and on the focus fill over each; the focus ring at 3:1 on each; `parchment` at 3:1 on amber's surroundings; `textPrimary` on amberLight at 4.5:1.
   - Every `AppTheme.dark.colorScheme` color is in the `AppColors` set (or black).
   - The light `ColorScheme`, `focusColor` and button sides are unchanged, and light has no picker, tooltip or selection theme.
   - Widget tests in dark: open `showTimePicker` in dial and typing mode and check painted colors for the selected number, header, AM/PM and dialog; show a `Tooltip` and check its box and text.

## Task 2: Controls, tracks and the System tile

Files: those named in the table, plus their tests.

1. Apply the table, passing today's color as `light:`. Calendar numbers use `textSecondary` in dark and stay `card` in light.
2. Outlined buttons with an explicit `side:` move to `colors.outlinedSide(light: <today's color>)` through `ButtonStyle.copyWith`.
3. Option outlines at rest use `control`: Settings rest-day chips, theme tiles and plan cards; the onboarding minutes chips and day circles. Onboarding step dots that aren't current use `control`. Card shadows, panel borders and dividers don't change.
4. `HairlineProgress`: in dark, for a value strictly between 0 and 1, a 2px gap that shows the background parts the fill from the track. Fill plus gap plus track fill the width, and the bar keeps its height. At 0 the bar is all track, at 1 all fill. Light keeps today's tree. No `LayoutBuilder`: the readers measure this bar.
5. Profile's level bar gets the same gap in dark with `trackGap: 2`, and `control` as its track.
6. `_ThemeOption` for System: unselected, the left half is painted as the Light tile and the right half as the Dark tile, icon and label included, so each half keeps its own contrast. Selected, it is solid amber as now. One label for screen readers. The Light and Dark tiles don't change.
7. Tests, first and failing, in dark: the radio, the calendar (number, ring, legend), the week strip, neutral `LabelChip`, both tracks and the gap, the System tile in both themes. In light: each keeps today's color.

## Task 3: Keyboard focus outline

Files: new `lib/core/widgets/focus_ring.dart`; `app_shell.dart`, `stories_screen.dart`, `settings_screen.dart`, `privacy_settings_card.dart`, `privacy_notice.dart`, `sign_in_screen.dart`; tests.

1. `FocusRing({required Widget child, BorderRadius borderRadius = BorderRadius.zero, bool outside = false})`. In dark, while a descendant has focus and `FocusManager.instance.highlightMode` is `traditional`, it draws a 2px `amberLight` border over the child, inside its bounds, or outside them when `outside` is true. It listens for highlight mode changes. In light it draws nothing. It wraps with `Focus(canRequestFocus: false, skipTraversal: true, includeSemantics: false)`.
2. Wrap each `InkWell`/`InkResponse`: rail items, each `NavigationDestination`, story rows, rest-day chips, the time button, theme tiles, plan cards, the privacy row and the switch row, the Welcome privacy link, and sign-in buttons. Chips, tiles and cards draw outside, because a selected one is already amber; rows and nav items inside. Match each corner radius. An outside ring must not be clipped.
3. The bottom bar's own pill highlight stays off in dark (`overlayColor` transparent when focused), so it can't cut through the label.
4. Tests, first and failing: Tab to a story row, a rail item, a bottom tab and a Settings plan card in dark and find the ring; none after a touch; none in light; the tab bar's semantics are unchanged; secondary text on a focused row is at least 4.5:1.

## After the tasks

Before and after screenshots for each row of the comment's table, What's New, DECISIONS and ROADMAP, the full suite once, then the pull request. Not merged.
