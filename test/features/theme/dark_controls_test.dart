import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/core/constants/app_strings.dart';
import 'package:kindling/core/models/sabbath_day.dart';
import 'package:kindling/core/theme/app_colors.dart';
import 'package:kindling/core/widgets/ledger/hairline_progress.dart';
import 'package:kindling/core/widgets/ledger/label_chip.dart';
import 'package:kindling/features/auth/screens/sign_in_screen.dart';
import 'package:kindling/features/big_story/screens/stories_screen.dart';
import 'package:kindling/features/gamification/models/user_stats.dart';
import 'package:kindling/features/gamification/screens/home_screen.dart';
import 'package:kindling/features/gamification/screens/profile_screen.dart';
import 'package:kindling/features/onboarding/screens/commitment_onboarding_screen.dart';
import 'package:kindling/features/onboarding/screens/sabbath_onboarding_screen.dart';
import 'package:kindling/features/onboarding/screens/welcome_onboarding_screen.dart';
import 'package:kindling/features/settings/models/user_settings.dart';
import 'package:kindling/features/settings/screens/settings_screen.dart';

import '../../support/themed_app.dart';

/// Controls and tracks (KIN-47): [AppColors.controlDark] in dark, and each
/// widget's own color in light.
void main() {
  setUpAll(stubThemeFonts);

  for (final dark in [false, true]) {
    final mode = dark ? 'dark' : 'light';
    final card = dark ? AppColors.cardDark : AppColors.cardLight;
    final rule = dark ? AppColors.ruleDark : AppColors.rule;
    final ruleStrong = dark ? AppColors.ruleStrongDark : AppColors.ruleStrong;
    // Dark is one control color; light keeps the widget's own.
    Color control(Color light) => dark ? AppColors.controlDark : light;

    group('$mode mode', () {
      testWidgets('Settings radio, chips, tiles, plan cards and time button', (
        tester,
      ) async {
        await _pump(
          tester,
          const SettingsScreen(),
          dark: dark,
          settings: const UserSettings(sabbathDay: SabbathDay.sunday),
        );

        final radio = tester.widget<Icon>(
          find.byIcon(Icons.radio_button_unchecked),
        );
        expect(radio.color, control(card));

        // Unselected: Friday chip, the Light tile, the plan not chosen and
        // the time button.
        for (final text in ['F', 'Light', 'The Discipline', '7:00 AM']) {
          expect(
            _materialSide(tester, text).color,
            control(card),
            reason: text,
          );
        }
        expect(_materialSide(tester, 'The Big Story').color, AppColors.amber);
      });

      testWidgets('Profile calendar numbers, rings, legend and level bar', (
        tester,
      ) async {
        await _pump(
          tester,
          const ProfileScreen(),
          dark: dark,
          stats: const UserStats(totalXp: 50, lastReadDate: '2026-12-10'),
        );

        expect(
          tester.widget<Text>(find.text('9')).style!.color,
          dark ? AppColors.textSecondaryDark : card,
        );
        expect(
          tester.widget<Text>(find.text('10')).style!.color,
          AppColors.surfaceLight,
        );
        final ring = _decorationAbove(tester, find.text('9'));
        expect((ring.border! as Border).top.color, control(card));

        final dot = tester.widget<Container>(
          find
              .descendant(
                of: find
                    .ancestor(
                      of: find.text('Missed'),
                      matching: find.byType(Row),
                    )
                    .first,
                matching: find.byType(Container),
              )
              .first,
        );
        final dotBorder = (dot.decoration! as BoxDecoration).border! as Border;
        expect(dotBorder.top.color, control(card));

        final bar = tester.widget<LinearProgressIndicator>(
          find.byType(LinearProgressIndicator),
        );
        expect(bar.backgroundColor, control(card));
        final paint = find.descendant(
          of: find.byType(LinearProgressIndicator),
          matching: find.byType(CustomPaint),
        );
        final size = tester.getSize(paint);
        final end = size.width * bar.value!;
        expect(size.height, 12);
        // Track, then fill. Dark leaves 2px of background between them, keeps
        // square ends and draws no stop dot.
        final track = Rect.fromLTRB(dark ? end + 2 : 0, 0, size.width, 12);
        final fill = Rect.fromLTRB(0, 0, end, 12);
        expect(
          paint,
          dark
              ? (paints
                  ..rrect(
                    rrect: RRect.fromRectAndRadius(track, Radius.zero),
                    color: control(card),
                  )
                  ..rrect(
                    rrect: RRect.fromRectAndRadius(fill, Radius.zero),
                    color: AppColors.amber,
                  ))
              : (paints
                  ..rect(rect: track, color: control(card))
                  ..rect(rect: fill, color: AppColors.amber)),
        );
        expect(paint, isNot(paints..circle()));
      });

      testWidgets('Home week strip boxes', (tester) async {
        // 2026-12-10 is a Thursday.
        await _pump(
          tester,
          const HomeScreen(),
          dark: dark,
          settings: const UserSettings(
            onboardingComplete: true,
            sabbathDay: SabbathDay.saturday,
          ),
        );

        BoxDecoration cell(SabbathDay day) {
          final box = find.descendant(
            of: find.bySemanticsLabel(RegExp('^${day.fullName}')),
            matching: find.byType(DecoratedBox),
          );
          return tester.widget<DecoratedBox>(box.first).decoration
              as BoxDecoration;
        }

        Color top(BoxDecoration d) => (d.border! as Border).top.color;
        expect(top(cell(SabbathDay.monday)), control(rule));
        expect(top(cell(SabbathDay.saturday)), control(ruleStrong));
      });

      testWidgets('neutral LabelChip outline', (tester) async {
        await _pump(tester, const LabelChip('A'), dark: dark);

        final box = tester.widget<DecoratedBox>(find.byKey(LabelChip.frameKey));
        final border = (box.decoration as BoxDecoration).border! as Border;
        expect(border.top.color, control(ruleStrong));
      });

      testWidgets('HairlineProgress track, and the gap in dark', (
        tester,
      ) async {
        Future<void> pumpBar(double value) => _pump(
          tester,
          Center(
            child: SizedBox(width: 200, child: HairlineProgress(value: value)),
          ),
          dark: dark,
        );
        final track = find.byKey(HairlineProgress.trackKey);
        final fill = find.byKey(HairlineProgress.fillKey);
        Color color(Finder f) => tester.widget<ColoredBox>(f).color;

        await pumpBar(0.25);
        final bar = tester.getRect(find.byType(HairlineProgress));
        expect(bar.height, 3);
        expect(color(track), control(rule));
        expect(tester.getRect(fill).left, bar.left);
        expect(tester.getSize(fill), const Size(50, 3));
        expect(tester.getRect(track).left, bar.left + (dark ? 52 : 0));
        expect(tester.getRect(track).right, bar.right);
        // Nothing paints under the gap.
        expect(
          find.descendant(
            of: find.byType(HairlineProgress),
            matching: find.byType(ColoredBox),
          ),
          findsNWidgets(2),
        );
        if (dark) {
          expect(
            find.byType(HairlineProgress),
            paints
              ..rect(rect: const Rect.fromLTWH(0, 0, 50, 3))
              ..rect(rect: const Rect.fromLTWH(52, 0, 148, 3)),
          );
        }

        // Less room than the gap: no overflow, and the fill keeps its width.
        await pumpBar(0.995);
        expect(tester.getSize(fill).width, closeTo(199, 0.01));
        expect(tester.takeException(), isNull);

        await pumpBar(0);
        expect(tester.getSize(track), const Size(200, 3));
        expect(tester.getSize(fill).width, 0);

        await pumpBar(1);
        expect(tester.getSize(fill), const Size(200, 3));
      });

      testWidgets('Stories retry button outline', (tester) async {
        await _pump(
          tester,
          const StoriesScreen(),
          dark: dark,
          catalogFails: true,
        );

        _expectOutline(tester, control(ruleStrong), dark: dark);
      });

      testWidgets('Home retry button outline', (tester) async {
        await _pump(
          tester,
          const HomeScreen(),
          dark: dark,
          settings: const UserSettings(onboardingComplete: true),
          catalogFails: true,
        );

        _expectOutline(tester, control(ruleStrong), dark: dark);
      });

      testWidgets('sign-in button outlines', (tester) async {
        await _pump(tester, const SignInScreen(isWeb: false), dark: dark);

        expect(
          _materialSide(tester, 'Continue with Apple').color,
          control(AppColors.parchmentDark),
        );
        expect(
          _materialSide(tester, 'Continue with Google').color,
          control(card),
        );
      });

      testWidgets('onboarding step dots', (tester) async {
        for (final screen in const [
          WelcomeOnboardingScreen(),
          SabbathOnboardingScreen(),
        ]) {
          await _pump(tester, screen, dark: dark);
          // AnimatedContainer builds a Container, so this finds both kinds.
          final colors = tester
              .widgetList<Container>(find.byType(Container))
              .where((c) => c.constraints?.maxWidth == 10)
              .map((c) => (c.decoration! as BoxDecoration).color)
              .toList();
          expect(colors, hasLength(3), reason: '$screen');
          expect(
            colors.where((c) => c == control(card)),
            hasLength(2),
            reason: '$screen',
          );
        }
      });

      testWidgets('onboarding minutes chips and day circles', (tester) async {
        Color outline(String text) {
          final chip = tester.widget<AnimatedContainer>(
            find
                .ancestor(
                  of: find.text(text),
                  matching: find.byType(AnimatedContainer),
                )
                .first,
          );
          return ((chip.decoration! as BoxDecoration).border! as Border)
              .top
              .color;
        }

        await _pump(tester, const CommitmentOnboardingScreen(), dark: dark);
        final chips = tester
            .widgetList<AnimatedContainer>(find.byType(AnimatedContainer))
            .map((c) => c.decoration! as BoxDecoration)
            .where((d) => d.borderRadius == BorderRadius.circular(12))
            .map((d) => (d.border! as Border).top.color)
            .toList();
        expect(chips.where((c) => c == AppColors.amber), hasLength(1));
        expect(chips.where((c) => c == control(card)), hasLength(2));

        await _pump(tester, const SabbathOnboardingScreen(), dark: dark);
        expect(outline('Mon'), control(card));
      });

      group('System tile', () {
        testWidgets('unselected: Light on the left, Dark on the right', (
          tester,
        ) async {
          final semantics = tester.ensureSemantics();
          await _pumpSystemTile(
            tester,
            dark: dark,
            mode: ThemePreference.light,
          );

          final tile = _systemTile(tester);
          final label = tester.getRect(find.text('System'));
          final colors = await _pixels(tester, [
            // Above the tile's faint shadow, which starts 4px down.
            Offset(tile.left + 8, tile.top + 2),
            Offset(tile.right - 8, tile.top + 2),
            // Ahem draws each letter as a box: the first and last of "System".
            Offset(label.left + 6, label.center.dy),
            Offset(label.right - 6, label.center.dy),
          ]);
          expect(colors, [
            AppColors.parchment,
            AppColors.parchmentDark,
            AppColors.textSecondary,
            AppColors.surfaceLight,
          ]);
          expect(find.text('System'), findsOneWidget);
          expect(find.bySemanticsLabel('System'), findsOneWidget);
          semantics.dispose();
        });

        testWidgets('unselected: hover and splash still show', (tester) async {
          await _pumpSystemTile(
            tester,
            dark: dark,
            mode: ThemePreference.light,
          );
          final tile = _systemTile(tester);
          final points = [
            Offset(tile.left + 8, tile.top + 2),
            Offset(tile.right - 8, tile.top + 2),
          ];
          final rest = await _pixels(tester, points);

          final mouse = await tester.createGesture(
            kind: PointerDeviceKind.mouse,
          );
          await mouse.addPointer(location: Offset.zero);
          addTearDown(mouse.removePointer);
          await mouse.moveTo(tile.center);
          await tester.pumpAndSettle();
          final hovered = await _pixels(tester, points);
          expect(hovered[0], isNot(rest[0]));
          expect(hovered[1], isNot(rest[1]));

          final press = await tester.startGesture(tile.center);
          await tester.pump(const Duration(milliseconds: 150));
          await tester.pump(const Duration(milliseconds: 300));
          final pressed = await _pixels(tester, points);
          expect(pressed[0], isNot(hovered[0]));
          expect(pressed[1], isNot(hovered[1]));
          await press.cancel();
          await tester.pumpAndSettle();
        });

        testWidgets('selected: solid amber', (tester) async {
          await _pumpSystemTile(
            tester,
            dark: dark,
            mode: ThemePreference.system,
          );
          final tile = _systemTile(tester);
          final label = tester.getRect(find.text('System'));

          final colors = await _pixels(tester, [
            Offset(tile.left + 8, tile.top + 2),
            Offset(tile.right - 8, tile.top + 2),
            Offset(label.left + 6, label.center.dy),
            Offset(label.right - 6, label.center.dy),
          ]);
          expect(colors, [
            AppColors.amber,
            AppColors.amber,
            AppColors.surfaceLight,
            AppColors.surfaceLight,
          ]);
          expect(_materialSide(tester, 'System').color, AppColors.amber);
        });
      });
    });
  }
}

const _pump = pumpThemed;
const _pixels = paintedColors;

Future<void> _pumpSystemTile(
  WidgetTester tester, {
  required bool dark,
  required ThemePreference mode,
}) => _pump(
  tester,
  const SettingsScreen(),
  dark: dark,
  settings: UserSettings(theme: mode),
);

/// The nearest [Material] above [text] that has its own outline.
BorderSide _materialSide(WidgetTester tester, String text) {
  final material = tester.widget<Material>(
    find
        .ancestor(
          of: find.text(text),
          matching: find.byWidgetPredicate(
            (w) => w is Material && w.shape is RoundedRectangleBorder,
          ),
        )
        .first,
  );
  return (material.shape! as RoundedRectangleBorder).side;
}

BoxDecoration _decorationAbove(WidgetTester tester, Finder finder) {
  final box = find.ancestor(of: finder, matching: find.byType(DecoratedBox));
  return tester.widget<DecoratedBox>(box.first).decoration as BoxDecoration;
}

void _expectOutline(WidgetTester tester, Color resting, {required bool dark}) {
  useKeyboard();
  final side = tester
      .widget<OutlinedButton>(
        find.widgetWithText(OutlinedButton, AppStrings.tryAgain),
      )
      .style!
      .side!;
  expect(side.resolve({}), BorderSide(color: resting));
  expect(
    side.resolve({WidgetState.focused}),
    dark
        ? const BorderSide(color: AppColors.amberLight, width: 2)
        : BorderSide(color: resting),
  );
}

Rect _systemTile(WidgetTester tester) => tester.getRect(
  find.ancestor(of: find.text('System'), matching: find.byType(InkWell)).first,
);
