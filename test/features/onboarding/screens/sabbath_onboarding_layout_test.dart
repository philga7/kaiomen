import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kindling/core/theme/app_colors.dart';
import 'package:kindling/core/theme/app_theme.dart';
import 'package:kindling/features/onboarding/screens/sabbath_onboarding_screen.dart';

Future<void> _pumpStep(WidgetTester tester, {required Size size}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        theme: AppTheme.light,
        home: const SabbathOnboardingScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void _expectChoiceAboveGetStarted(WidgetTester tester, Size size) {
  final heading = tester.getRect(find.text('Take a rest day.'));
  final sunday = tester.getRect(find.text('Sun'));
  final noThanks = tester.getRect(find.text('No thanks'));
  final getStarted = tester.getRect(find.text('Get Started'));

  expect(heading.top, greaterThanOrEqualTo(0));
  expect(heading.bottom, lessThan(getStarted.top));
  expect(sunday.top, greaterThanOrEqualTo(0));
  expect(sunday.bottom, lessThan(getStarted.top));
  expect(noThanks.bottom, lessThan(getStarted.top));
  expect(getStarted.bottom, lessThanOrEqualTo(size.height));

  final chip = tester.widget<AnimatedContainer>(
    find
        .ancestor(
          of: find.text('Sun'),
          matching: find.byType(AnimatedContainer),
        )
        .first,
  );
  expect((chip.decoration! as BoxDecoration).color, AppColors.streakOrange);
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets(
    'step 3 keeps the rest day choice above Get Started at 1440x900',
    (tester) async {
      const size = Size(1440, 900);
      await _pumpStep(tester, size: size);
      _expectChoiceAboveGetStarted(tester, size);
    },
  );

  testWidgets('step 3 still shows the rest day choice at 390x844', (
    tester,
  ) async {
    const size = Size(390, 844);
    await _pumpStep(tester, size: size);
    _expectChoiceAboveGetStarted(tester, size);
  });
}
