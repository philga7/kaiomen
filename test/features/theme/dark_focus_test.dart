import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/core/constants/app_strings.dart';
import 'package:kindling/core/models/sabbath_day.dart';
import 'package:kindling/core/theme/app_colors.dart';
import 'package:kindling/features/auth/screens/sign_in_screen.dart';
import 'package:kindling/features/big_story/models/big_story_progress.dart';
import 'package:kindling/features/big_story/screens/stories_screen.dart';
import 'package:kindling/features/onboarding/screens/welcome_onboarding_screen.dart';
import 'package:kindling/features/settings/models/user_settings.dart';
import 'package:kindling/features/settings/screens/settings_screen.dart';
import 'package:kindling/shared/widgets/app_shell.dart';

import '../../support/contrast.dart';
import '../../support/themed_app.dart';

const _ring = AppColors.amberLight;

/// Presses Tab until the focused control covers [target], and returns its
/// bounds.
Future<Rect> _tabTo(WidgetTester tester, Finder target) async {
  for (var i = 0; i < 60; i++) {
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    final rect = FocusManager.instance.primaryFocus!.rect;
    if (target.evaluate().isNotEmpty &&
        rect.contains(tester.getCenter(target))) {
      return rect;
    }
  }
  fail('Tab never reached $target');
}

/// The middle of each side's 2px line, just inside or outside [rect].
List<Offset> _sides(Rect rect, {required bool outside}) {
  final line = outside ? rect.inflate(1) : rect.deflate(1);
  // Clear of the round corners and of the label.
  final x = rect.left + rect.width * 0.3;
  final y = rect.top + rect.height / 2;
  return [
    Offset(line.left, y),
    Offset(line.right, y),
    Offset(x, line.top),
    Offset(x, line.bottom),
  ];
}

Widget _shell() => AppShell(
  currentIndex: 0,
  onDestinationSelected: (_) {},
  child: const SizedBox.expand(),
);

const _settings = UserSettings(
  sabbathDay: SabbathDay.sunday,
  theme: ThemePreference.dark,
);

void main() {
  setUpAll(stubThemeFonts);

  final controls =
      <({String name, Widget screen, Finder target, bool outside, Size size})>[
        (
          name: 'rail item',
          screen: _shell(),
          target: find
              .descendant(
                of: find.byKey(AppShell.railKey),
                matching: find.byIcon(Icons.person),
              )
              .first,
          outside: false,
          size: const Size(1000, 800),
        ),
        (
          name: 'bottom tab',
          screen: _shell(),
          target: find.byIcon(Icons.person),
          outside: false,
          size: const Size(390, 844),
        ),
        (
          name: 'current story row',
          screen: const StoriesScreen(),
          target: find.byKey(StoriesScreen.rowKey(2)),
          outside: false,
          size: const Size(600, 1600),
        ),
        for (final (name, target) in [
          ('selected rest-day chip', find.text('S').first),
          ('rest-day chip', find.text('F')),
          ('no-rest-day chip', find.text(AppStrings.noRestDay)),
          ('time button', find.text('7:00 AM')),
          ('Light tile', find.text('Light')),
          ('selected Dark tile', find.text('Dark')),
          ('System tile', find.text('System')),
          ('selected plan card', find.text('The Big Story')),
          ('plan card', find.text('The Discipline')),
        ])
          (
            name: name,
            screen: const SettingsScreen(),
            target: target,
            outside: true,
            size: const Size(600, 1600),
          ),
        // Tab scrolls the card to the very edge of a short window.
        (
          name: 'plan card at the edge of the window',
          screen: const SettingsScreen(),
          target: find.text('The Discipline'),
          outside: true,
          size: const Size(600, 500),
        ),
        (
          name: 'privacy row',
          screen: const SettingsScreen(),
          target: find.text(AppStrings.privacyLink),
          outside: false,
          size: const Size(600, 1600),
        ),
        (
          name: 'share switch row',
          screen: const SettingsScreen(),
          target: find.text(AppStrings.shareUsage),
          outside: false,
          size: const Size(600, 1600),
        ),
        for (final label in ['Continue with Apple', 'Continue with Google'])
          (
            name: label,
            screen: const SignInScreen(isWeb: false),
            target: find.text(label),
            outside: true,
            size: const Size(600, 1600),
          ),
      ];

  for (final c in controls) {
    testWidgets('dark: Tab outlines the ${c.name}; touch removes it', (
      tester,
    ) async {
      await pumpThemed(
        tester,
        c.screen,
        dark: true,
        settings: _settings,
        progress: const BigStoryProgress(completedStories: [0]),
        size: c.size,
      );

      final rect = await _tabTo(tester, c.target);
      final sides = _sides(rect, outside: c.outside);
      expect(await paintedColors(tester, sides), everyElement(_ring));

      // A touch on nothing: the control keeps focus but loses the outline.
      final touch = await tester.startGesture(const Offset(1, 1));
      await touch.up();
      await tester.pumpAndSettle();
      expect(await paintedColors(tester, sides), isNot(contains(_ring)));
    });

    // Same control as 'plan card'; the outside sample would be off screen.
    if (c.size.height == 500) continue;
    testWidgets('light: no outline on the ${c.name}', (tester) async {
      await pumpThemed(
        tester,
        c.screen,
        dark: false,
        settings: _settings,
        progress: const BigStoryProgress(completedStories: [0]),
        size: c.size,
      );

      final rect = await _tabTo(tester, c.target);
      expect(
        await paintedColors(tester, _sides(rect, outside: c.outside)),
        isNot(contains(_ring)),
      );
    });
  }

  testWidgets('dark: the Welcome privacy link is outlined on every side', (
    tester,
  ) async {
    await pumpThemed(tester, const WelcomeOnboardingScreen(), dark: true);

    final link = find.text(AppStrings.privacyLink);
    final rect = await _tabTo(tester, link);
    // The button below touches the link, so the bottom line is inside, with
    // 2px of background under it.
    final outside = _sides(rect, outside: true)..removeLast();
    final bottom = Offset(outside.last.dx, rect.bottom - 3);
    expect(
      await paintedColors(tester, [...outside, bottom]),
      everyElement(_ring),
    );
  });

  testWidgets('dark: outlined tabs keep their roles and names', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpThemed(tester, _shell(), dark: true, size: const Size(390, 844));
    await _tabTo(tester, find.byIcon(Icons.person));

    final tabs = [
      for (final label in [
        AppStrings.navBigStory,
        AppStrings.navDiscipline,
        AppStrings.navProfile,
      ])
        tester.getSemantics(find.bySemanticsLabel(RegExp('^$label'))),
    ];
    expect(tabs.map((t) => t.role), everyElement(SemanticsRole.tab));
    expect(tabs.last, isSemantics(isFocused: true, isSelected: false));
    expect(tabs.last.parent!.role, SemanticsRole.tabBar);
    expect(tabs.map((t) => t.parent).toSet(), hasLength(1));
    semantics.dispose();
  });

  testWidgets('dark: secondary text on a focused story row reads at 4.5:1', (
    tester,
  ) async {
    await pumpThemed(
      tester,
      const StoriesScreen(),
      dark: true,
      progress: const BigStoryProgress(completedStories: [0]),
    );

    for (final story in [1, 2]) {
      final rect = await _tabTo(
        tester,
        find.byKey(StoriesScreen.rowKey(story)),
      );
      final fill = await paintedColors(tester, [
        rect.centerRight - const Offset(6, 0),
      ]);
      expect(
        contrast(AppColors.textSecondaryDark, fill.single),
        greaterThanOrEqualTo(4.5),
        reason: 'story $story',
      );
    }
  });

  testWidgets('dark: a focused tab has no pill behind its label', (
    tester,
  ) async {
    await pumpThemed(tester, _shell(), dark: true, size: const Size(390, 844));
    // Beside the icon, inside Material's indicator pill.
    final beside =
        tester.getCenter(find.byIcon(Icons.person)) + const Offset(20, 0);
    final rest = await paintedColors(tester, [beside]);

    await _tabTo(tester, find.byIcon(Icons.person));
    expect(await paintedColors(tester, [beside]), rest);
  });

  for (final keyboard in [false, true]) {
    testWidgets('dark: a dialog opened by ${keyboard ? 'keyboard' : 'touch'} '
        '${keyboard ? 'outlines' : 'does not outline'} its first button', (
      tester,
    ) async {
      await pumpThemed(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => Dialog(
                child: FilledButton(
                  autofocus: true,
                  onPressed: () {},
                  child: const Text('Keep'),
                ),
              ),
            ),
            child: const Text('Open'),
          ),
        ),
        dark: true,
      );
      if (keyboard) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      } else {
        await tester.tap(find.text('Open'));
      }
      await tester.pumpAndSettle();

      final label = find.text('Keep');
      expect(Focus.of(tester.element(label)).hasPrimaryFocus, isTrue);
      final material = tester.widget<Material>(
        find.ancestor(of: label, matching: find.byType(Material)).first,
      );
      final side = (material.shape! as OutlinedBorder).side;
      expect(side.width, keyboard ? 2 : 0);
    });
  }

  group('time picker', () {
    Future<void> open(
      WidgetTester tester, {
      required bool dark,
      Size size = const Size(600, 1200),
    }) async {
      await pumpThemed(
        tester,
        const SettingsScreen(),
        dark: dark,
        settings: _settings,
        size: size,
      );
      await tester.ensureVisible(find.text('7:00 AM'));
      await tester.tap(find.text('7:00 AM'));
      await tester.pumpAndSettle();
    }

    /// 2px clear of the control, so it shows beside an amberLight fill.
    List<Offset> around(Rect rect) => _sides(rect.inflate(2), outside: true);

    // The dial also has a 7; the header's comes first.
    final header = {
      'selected hour': find.text('7').first,
      'minute': find.text('00').first,
      'PM': find.text('PM'),
    };

    testWidgets('dark: the header controls are outlined', (tester) async {
      await open(tester, dark: true);

      for (final MapEntry(key: name, value: target) in header.entries) {
        final rect = await _tabTo(tester, target);
        expect(
          await paintedColors(tester, around(rect)),
          everyElement(_ring),
          reason: name,
        );
      }

      // Selected AM: PM's edge below it is the only neighbor.
      final am = await _tabTo(tester, find.text('AM'));
      expect(await paintedColors(tester, around(am)), everyElement(_ring));

      final touch = await tester.startGesture(const Offset(1, 599));
      await touch.cancel();
      await tester.pumpAndSettle();
      expect(await paintedColors(tester, around(am)), isNot(contains(_ring)));
    });

    testWidgets('dark: Cancel keeps only its own outline', (tester) async {
      await open(tester, dark: true);
      final rect = await _tabTo(tester, find.text('Cancel'));
      expect(await paintedColors(tester, around(rect)), isNot(contains(_ring)));
    });

    testWidgets('dark: the outline follows a resize', (tester) async {
      await open(tester, dark: true);
      final before = await _tabTo(tester, find.text('PM'));

      tester.view.physicalSize = const Size(700, 1000);
      await tester.pumpAndSettle();
      final after = FocusManager.instance.primaryFocus!.rect;
      expect(after, isNot(before));
      expect(await paintedColors(tester, around(after)), everyElement(_ring));
    });

    testWidgets('light: no outline', (tester) async {
      await open(tester, dark: false);
      for (final MapEntry(key: name, value: target) in header.entries) {
        final rect = await _tabTo(tester, target);
        expect(
          await paintedColors(tester, around(rect)),
          isNot(contains(_ring)),
          reason: name,
        );
      }
    });
  });
}
