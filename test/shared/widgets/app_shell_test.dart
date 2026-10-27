import 'package:flutter/material.dart';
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

void _expectAllLabels() {
  expect(find.text(AppStrings.navBigStory), findsOneWidget);
  expect(find.text(AppStrings.navDiscipline), findsOneWidget);
  expect(find.text(AppStrings.navProfile), findsOneWidget);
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

      await tester.tap(find.text(AppStrings.navBigStory));
      await tester.tap(find.text(AppStrings.navDiscipline));
      await tester.tap(find.text(AppStrings.navProfile));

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
          tester.getBottomLeft(find.text(label)).dy,
          lessThanOrEqualTo(844 - 34),
          reason: '$label sits above the bottom inset',
        );
      }
    });
  });

  for (final size in const [Size(700, 1000), Size(1440, 900)]) {
    testWidgets('${size.width.toInt()}x${size.height.toInt()} shows a '
        'labelled NavigationRail, no bar', (tester) async {
      await _pumpShell(tester, size: size);

      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      _expectAllLabels();
    });
  }

  testWidgets('rail destinations report their index', (tester) async {
    final taps = <int>[];
    await _pumpShell(tester, size: const Size(1440, 900), onSelected: taps.add);

    await tester.tap(find.text(AppStrings.navProfile));
    await tester.tap(find.text(AppStrings.navBigStory));

    expect(taps, [2, 0]);
  });

  testWidgets('2560x1440 caps the content column and centres it right of '
      'the rail', (tester) async {
    await _pumpShell(tester, size: const Size(2560, 1440));

    final railRight = tester.getTopRight(find.byType(NavigationRail)).dx;
    final dividerRight = tester.getTopRight(find.byType(VerticalDivider)).dx;
    final childRect = tester.getRect(find.byKey(_childKey));

    expect(railRight, lessThan(dividerRight));
    expect(childRect.width, lessThanOrEqualTo(Breakpoints.maxContentWidth));
    expect(childRect.center.dx, closeTo((dividerRight + 2560) / 2, 0.5));
  });

  for (final size in const [Size(390, 844), Size(1440, 900)]) {
    testWidgets('${size.width.toInt()}px gutters stay parchment under the '
        'dark theme', (tester) async {
      await _pumpShell(tester, size: size, theme: AppTheme.dark);

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, AppColors.parchment);
    });
  }
}
