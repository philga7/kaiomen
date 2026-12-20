import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show SemanticsNode;
import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/core/constants/app_strings.dart';
import 'package:kindling/core/constants/breakpoints.dart';
import 'package:kindling/core/theme/app_colors.dart';
import 'package:kindling/core/theme/app_theme.dart';
import 'package:kindling/shared/widgets/app_shell.dart';

const _childKey = Key('shell-child');
const _ctaKey = Key('shell-cta');

Future<void> _pumpShell(
  WidgetTester tester, {
  required Size size,
  ValueChanged<int>? onSelected,
  EdgeInsets padding = EdgeInsets.zero,
  Widget? child,
  ThemeData? theme,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      home: MediaQuery(
        data: MediaQueryData(
          size: size,
          padding: padding,
          viewPadding: padding,
        ),
        child: AppShell(
          currentIndex: 0,
          onDestinationSelected: onSelected ?? (_) {},
          child: child ?? const SizedBox.expand(key: _childKey),
        ),
      ),
    ),
  );
}

const _navLabels = [
  AppStrings.navBigStory,
  AppStrings.navDiscipline,
  AppStrings.navProfile,
];

/// The three tab semantics nodes inside the NavigationBar.
final _tabs = find.byWidgetPredicate(
  (widget) =>
      widget is Semantics && widget.properties.role == SemanticsRole.tab,
);

/// Labels are drawn in mono uppercase (KIN-169).
Finder _label(String label) => find.text(label.toUpperCase());

void _expectAllLabels({int count = 1}) {
  for (final label in _navLabels) {
    expect(_label(label), findsNWidgets(count));
  }
}

void main() {
  group('compact (390x844)', () {
    testWidgets('shows a bottom NavigationBar with all labels, no rail', (
      tester,
    ) async {
      await _pumpShell(tester, size: const Size(390, 844));

      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);
      _expectAllLabels();
    });

    testWidgets('tapping each destination reports its index', (tester) async {
      final taps = <int>[];
      await _pumpShell(
        tester,
        size: const Size(390, 844),
        onSelected: taps.add,
      );

      await tester.tap(_label(AppStrings.navBigStory));
      await tester.tap(_label(AppStrings.navDiscipline));
      await tester.tap(_label(AppStrings.navProfile));

      expect(taps, [0, 1, 2]);
    });

    testWidgets('bottom CTA and nav labels clear the safe-area insets', (
      tester,
    ) async {
      await _pumpShell(
        tester,
        size: const Size(390, 844),
        padding: const EdgeInsets.only(top: 47, bottom: 34),
        child: const Align(
          alignment: Alignment.bottomCenter,
          child: SizedBox(key: _ctaKey, width: 200, height: 48),
        ),
      );

      final navTop = tester.getTopLeft(find.byType(NavigationBar)).dy;
      expect(
        tester.getBottomLeft(find.byKey(_ctaKey)).dy,
        lessThanOrEqualTo(navTop),
      );

      for (final label in [
        AppStrings.navBigStory,
        AppStrings.navDiscipline,
        AppStrings.navProfile,
      ]) {
        expect(
          tester.getBottomLeft(_label(label)).dy,
          lessThanOrEqualTo(844 - 34),
          reason: '$label sits above the bottom inset',
        );
      }
    });
  });

  for (final size in const [
    Size(700, 1000),
    Size(1248, 671),
    Size(1440, 900),
  ]) {
    testWidgets('${size.width.toInt()}x${size.height.toInt()} shows a '
        'labelled rail and a slim, content-width tab bar under the page '
        '(KIN-164)', (tester) async {
      await _pumpShell(tester, size: size);

      expect(find.byKey(AppShell.railKey), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
      _expectAllLabels(count: 2);

      final bar = tester.getRect(find.byType(NavigationBar));
      final child = tester.getRect(find.byKey(_childKey));
      final dividerRight = tester.getTopRight(find.byType(VerticalDivider)).dx;

      // Slim: well under the 80px Material default, so the page keeps room.
      expect(bar.height, lessThanOrEqualTo(56));
      // Sized to the content column, right of the rail, not the full window.
      expect(bar.left, greaterThanOrEqualTo(dividerRight));
      expect(bar.width, lessThanOrEqualTo(Breakpoints.maxContentWidth));
      expect(bar.center.dx, closeTo(child.center.dx, 0.5));
      // Never covers the page: the page ends where the bar's area begins.
      expect(child.bottom, lessThanOrEqualTo(bar.top));
      expect(child.height, greaterThanOrEqualTo(size.height - 64));
    });
  }

  testWidgets('700x1000 with a 44px left inset keeps the slim bar centred '
      'under the content column (KIN-177)', (tester) async {
    await _pumpShell(
      tester,
      size: const Size(700, 1000),
      padding: const EdgeInsets.only(left: 44),
    );

    final bar = tester.getRect(find.byType(NavigationBar));
    final child = tester.getRect(find.byKey(_childKey));
    final dividerRight = tester.getTopRight(find.byType(VerticalDivider)).dx;

    expect(dividerRight, greaterThan(80 + 44));
    expect(bar.left, greaterThanOrEqualTo(dividerRight));
    expect(bar.center.dx, closeTo(child.center.dx, 0.5));
    expect(bar.width, closeTo(child.width, 0.5));
    expect(child.bottom, lessThanOrEqualTo(bar.top));
  });

  testWidgets('rail destinations report their index', (tester) async {
    final taps = <int>[];
    await _pumpShell(tester, size: const Size(1440, 900), onSelected: taps.add);

    await tester.tap(
      find.descendant(
        of: find.byKey(AppShell.railKey),
        matching: _label(AppStrings.navProfile),
      ),
    );
    await tester.tap(
      find.descendant(
        of: find.byKey(AppShell.railKey),
        matching: _label(AppStrings.navBigStory),
      ),
    );

    expect(taps, [2, 0]);
  });

  testWidgets('2560x1440 caps the content column and centres it right of '
      'the rail', (tester) async {
    await _pumpShell(tester, size: const Size(2560, 1440));

    final railRight = tester.getTopRight(find.byKey(AppShell.railKey)).dx;
    final dividerRight = tester.getTopRight(find.byType(VerticalDivider)).dx;
    final childRect = tester.getRect(find.byKey(_childKey));

    expect(railRight, lessThan(dividerRight));
    expect(childRect.width, lessThanOrEqualTo(Breakpoints.maxContentWidth));
    expect(childRect.center.dx, closeTo((dividerRight + 2560) / 2, 0.5));
  });

  for (final size in const [Size(390, 844), Size(1440, 900)]) {
    testWidgets('${size.width.toInt()}px gutters follow the dark theme', (
      tester,
    ) async {
      await _pumpShell(tester, size: size, theme: AppTheme.dark);

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, AppColors.parchmentDark);
    });
  }

  for (final size in const [Size(1248, 671), Size(1440, 900)]) {
    testWidgets('the slim wide tab bar exposes three tab semantics at '
        '${size.width.toInt()}x${size.height.toInt()}', (tester) async {
      final handle = tester.ensureSemantics();
      try {
        await _pumpShell(tester, size: size);

        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is Semantics &&
                widget.properties.role == SemanticsRole.tab,
          ),
          findsNWidgets(3),
        );
        final tabFinder = find.byWidgetPredicate(
          (widget) =>
              widget is Semantics &&
              widget.properties.role == SemanticsRole.tab,
        );
        for (var i = 0; i < 3; i++) {
          final rect = tester.getRect(tabFinder.at(i));
          expect(rect.width, greaterThan(10));
          expect(rect.height, greaterThan(10));
        }
        for (final label in [
          AppStrings.navBigStory,
          AppStrings.navDiscipline,
          AppStrings.navProfile,
        ]) {
          expect(find.bySemanticsLabel(label), findsWidgets);
        }
      } finally {
        handle.dispose();
      }
    });
  }

  group('Ledger restyle (KIN-169)', () {
    for (final entry in <String, ThemeData Function()>{
      'light': () => AppTheme.light,
      'dark': () => AppTheme.dark,
    }.entries) {
      testWidgets('compact bar: 1px top rule, mono uppercase labels, 2px '
          'amber bar on the active tab (${entry.key})', (tester) async {
        await _pumpShell(
          tester,
          size: const Size(390, 844),
          theme: entry.value(),
        );
        final dark = entry.key == 'dark';

        final rule = find.byKey(AppShell.barRuleKey);
        expect(rule, findsOneWidget);
        expect(tester.getSize(rule).height, 1);
        expect(
          tester.widget<ColoredBox>(rule).color,
          dark ? AppColors.ruleDark : AppColors.rule,
        );
        expect(
          tester.getBottomLeft(rule).dy,
          lessThanOrEqualTo(tester.getTopLeft(find.byType(NavigationBar)).dy),
        );

        for (final label in _navLabels) {
          final style = tester.widget<Text>(_label(label)).style!;
          expect(style.fontFamily, startsWith('GeistMono'));
        }
        expect(
          tester.widget<Text>(_label(AppStrings.navBigStory)).style!.color,
          dark ? AppColors.amberLight : AppColors.amberInk,
        );
        expect(
          tester.widget<Text>(_label(AppStrings.navProfile)).style!.color,
          dark ? AppColors.textSecondaryDark : AppColors.textSecondary,
        );

        final bar = find.byKey(AppShell.activeBarKey);
        expect(bar, findsOneWidget);
        expect(tester.getSize(bar).height, 2);
        expect(tester.widget<ColoredBox>(bar).color, AppColors.amber);
        final firstTab = tester.getRect(_tabs.first);
        expect(tester.getRect(bar).center.dx, closeTo(firstTab.center.dx, 1));
        expect(tester.getRect(bar).top, firstTab.top);
      });
    }

    for (final padding in const [
      EdgeInsets.only(left: 47, right: 47),
      EdgeInsets.only(right: 47),
    ]) {
      testWidgets('844x390 with insets $padding keeps the amber bar over the '
          'active tab', (tester) async {
        await _pumpShell(tester, size: const Size(844, 390), padding: padding);
        final bar = tester.getRect(
          find
              .descendant(
                of: find.byType(Stack),
                matching: find.byKey(AppShell.activeBarKey),
              )
              .last,
        );
        expect(
          bar.center.dx,
          closeTo(tester.getRect(_tabs.first).center.dx, 1),
        );
      });
    }

    testWidgets('every bar and rail target is at least 44px', (tester) async {
      for (final size in const [Size(390, 844), Size(1440, 900)]) {
        await _pumpShell(tester, size: size);
        final targets = [
          for (var i = 0; i < 3; i++) _tabs.at(i),
          if (size.width > 600)
            for (var i = 0; i < 3; i++)
              find
                  .descendant(
                    of: find.byKey(AppShell.railKey),
                    matching: find.byType(InkResponse),
                  )
                  .at(i),
        ];
        for (final target in targets) {
          final s = tester.getSize(target);
          expect(s.width, greaterThanOrEqualTo(44));
          expect(s.height, greaterThanOrEqualTo(44));
        }
      }
    });

    testWidgets('the wide rail marks its active item with the amber bar', (
      tester,
    ) async {
      await _pumpShell(tester, size: const Size(1440, 900));
      final railBar = find.descendant(
        of: find.byKey(AppShell.railKey),
        matching: find.byKey(AppShell.activeBarKey),
      );
      expect(railBar, findsOneWidget);
      expect(tester.getSize(railBar).width, 2);
      final label = find.descendant(
        of: find.byKey(AppShell.railKey),
        matching: _label(AppStrings.navBigStory),
      );
      expect(
        tester.widget<Text>(label).style!.fontFamily,
        startsWith('GeistMono'),
      );
    });

    testWidgets('the wide rail exposes which page is active', (tester) async {
      final handle = tester.ensureSemantics();
      try {
        await _pumpShell(tester, size: const Size(1440, 900));
        SemanticsNode railNode(String label) => tester.getSemantics(
          find
              .descendant(
                of: find.byKey(AppShell.railKey),
                matching: find.bySemanticsLabel(label),
              )
              .first,
        );
        expect(
          railNode(AppStrings.navBigStory),
          isSemantics(isSelected: true, isButton: true),
        );
        expect(
          railNode(AppStrings.navProfile),
          isSemantics(isSelected: false, isButton: true),
        );
      } finally {
        handle.dispose();
      }
    });

    testWidgets('screen readers still hear the sentence-case tab names with '
        'tab roles and the selected tab', (tester) async {
      final handle = tester.ensureSemantics();
      try {
        await _pumpShell(tester, size: const Size(390, 844));
        for (final label in _navLabels) {
          expect(find.bySemanticsLabel(RegExp('^$label')), findsOneWidget);
          expect(
            find.bySemanticsLabel(RegExp(label.toUpperCase())),
            findsNothing,
          );
        }
        expect(
          tester.getSemantics(
            find.bySemanticsLabel(RegExp('^${AppStrings.navBigStory}')),
          ),
          isSemantics(isSelected: true),
        );
        expect(
          tester.getSemantics(
            find.bySemanticsLabel(RegExp('^${AppStrings.navProfile}')),
          ),
          isSemantics(isSelected: false),
        );
        expect(
          find.byWidgetPredicate(
            (w) => w is Semantics && w.properties.role == SemanticsRole.tab,
          ),
          findsNWidgets(3),
        );
      } finally {
        handle.dispose();
      }
    });
  });
}
