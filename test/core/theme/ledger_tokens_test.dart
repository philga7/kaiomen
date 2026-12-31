import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kindling/core/theme/app_colors.dart';
import 'package:kindling/core/theme/app_spacing.dart';
import 'package:kindling/core/theme/app_theme.dart';
import 'package:kindling/core/theme/kindling_colors.dart';
import 'package:kindling/core/theme/ledger_text.dart';

import '../../support/contrast.dart';

Future<KindlingColors> _colorsFor(WidgetTester tester, ThemeData theme) async {
  late KindlingColors colors;
  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      home: Builder(
        builder: (context) {
          colors = KindlingColors.of(context);
          return const SizedBox.shrink();
        },
      ),
    ),
  );
  return colors;
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('AppColors Ledger tokens', () {
    test('derived rule, ink and wash values', () {
      expect(AppColors.rule, const Color(0xFFE4DFD5));
      expect(AppColors.ruleDark, const Color(0xFF2E2B27));
      expect(AppColors.ruleStrong, const Color(0xFFCFC8BB));
      expect(AppColors.ruleStrongDark, const Color(0xFF4A4540));
      expect(AppColors.amberInk, const Color(0xFF8F5A24));
      expect(AppColors.amberWash, const Color(0xFFF6EBDD));
      expect(AppColors.amberWashDark, const Color(0xFF2A211A));
    });

    test('amberInk on parchment is at least 4.5:1', () {
      expect(
        contrast(AppColors.amberInk, AppColors.parchment),
        greaterThanOrEqualTo(4.5),
      );
    });
  });

  group('KindlingColors Ledger getters', () {
    testWidgets('light theme', (tester) async {
      final c = await _colorsFor(tester, AppTheme.light);
      expect(c.rule, AppColors.rule);
      expect(c.ruleStrong, AppColors.ruleStrong);
      expect(c.amberInk, AppColors.amberInk);
      expect(c.amberWash, AppColors.amberWash);
    });

    testWidgets('dark theme', (tester) async {
      final c = await _colorsFor(tester, AppTheme.dark);
      expect(c.rule, AppColors.ruleDark);
      expect(c.ruleStrong, AppColors.ruleStrongDark);
      expect(c.amberInk, AppColors.amberLight);
      expect(c.amberWash, AppColors.amberWashDark);
    });

    for (final entry in <String, ThemeData Function()>{
      'light': () => AppTheme.light,
      'dark': () => AppTheme.dark,
    }.entries) {
      testWidgets('every text color passes 4.5:1 on ${entry.key} surfaces', (
        tester,
      ) async {
        final c = await _colorsFor(tester, entry.value());
        final texts = {
          'textPrimary': c.textPrimary,
          'textSecondary': c.textSecondary,
          'amberInk': c.amberInk,
        };
        final surfaces = {
          'parchment': c.parchment,
          'surface': c.surface,
          'card': c.card,
          'amberWash': c.amberWash,
        };
        for (final t in texts.entries) {
          for (final s in surfaces.entries) {
            expect(
              contrast(t.value, s.value),
              greaterThanOrEqualTo(4.5),
              reason: '${t.key} on ${s.key} (${entry.key})',
            );
          }
        }
      });
    }
  });

  group('chip inks (KIN-169)', () {
    test('derived caution and dark positive values', () {
      expect(AppColors.cautionInk, const Color(0xFFB5461A));
      expect(AppColors.correctGreenLight, const Color(0xFF6FA84A));
    });

    testWidgets('light theme uses correctGreen and cautionInk', (tester) async {
      final c = await _colorsFor(tester, AppTheme.light);
      expect(c.positiveInk, AppColors.correctGreen);
      expect(c.cautionInk, AppColors.cautionInk);
    });

    testWidgets('dark theme uses the lighter green and streakOrange', (
      tester,
    ) async {
      final c = await _colorsFor(tester, AppTheme.dark);
      expect(c.positiveInk, AppColors.correctGreenLight);
      expect(c.cautionInk, AppColors.streakOrange);
    });

    for (final entry in <String, ThemeData Function()>{
      'light': () => AppTheme.light,
      'dark': () => AppTheme.dark,
    }.entries) {
      testWidgets('chip inks pass 4.5:1 on ${entry.key} page and panel', (
        tester,
      ) async {
        final c = await _colorsFor(tester, entry.value());
        for (final ink in {
          'positiveInk': c.positiveInk,
          'cautionInk': c.cautionInk,
        }.entries) {
          for (final bg in {
            'parchment': c.parchment,
            'surface': c.surface,
          }.entries) {
            expect(
              contrast(ink.value, bg.value),
              greaterThanOrEqualTo(4.5),
              reason: '${ink.key} on ${bg.key} (${entry.key})',
            );
          }
        }
      });
    }
  });

  test('spacing and radius scales', () {
    expect(
      [
        AppSpacing.xs,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.xl,
      ],
      [4.0, 8.0, 12.0, 16.0, 24.0],
    );
    expect(AppRadius.chip, 4.0);
    expect(AppRadius.control, 6.0);
    expect(AppRadius.inner, 8.0);
    expect(AppRadius.panel, 10.0);
  });

  group('AppTheme Ledger shape', () {
    for (final dark in [false, true]) {
      final name = dark ? 'dark' : 'light';
      ThemeData theme() => dark ? AppTheme.dark : AppTheme.light;
      final rule = dark ? AppColors.ruleDark : AppColors.rule;

      test('$name outline is rule', () {
        expect(theme().colorScheme.outline, rule);
      });

      test('$name cards are flat with a 1px rule border', () {
        final card = theme().cardTheme;
        expect(card.elevation, 0);
        final shape = card.shape! as RoundedRectangleBorder;
        expect(shape.side.color, rule);
        expect(shape.side.width, 1);
        expect(shape.borderRadius, BorderRadius.circular(AppRadius.panel));
      });

      test('$name buttons are flat with the control radius', () {
        final styles = [
          theme().filledButtonTheme.style!,
          theme().outlinedButtonTheme.style!,
          theme().textButtonTheme.style!,
          theme().elevatedButtonTheme.style!,
        ];
        for (final style in styles) {
          final shape = style.shape!.resolve({})! as RoundedRectangleBorder;
          expect(shape.borderRadius, BorderRadius.circular(AppRadius.control));
          expect(style.elevation?.resolve({}) ?? 0, 0);
        }
        for (final style in [
          theme().textButtonTheme.style!,
          theme().outlinedButtonTheme.style!,
        ]) {
          final ink = dark ? AppColors.amberLight : AppColors.amberInk;
          expect(style.foregroundColor!.resolve({}), ink);
          expect(
            style.foregroundColor!.resolve({WidgetState.disabled}),
            isNull,
            reason: 'disabled falls through to the Material default',
          );
        }
        final side = theme().outlinedButtonTheme.style!.side!.resolve({})!;
        expect(side.color, dark ? AppColors.controlDark : rule);
        expect(side.width, 1);
      });

      test('$name text theme uses Lora, Geist and Geist Mono', () {
        final t = theme().textTheme;
        for (final style in [
          t.displayLarge,
          t.displayMedium,
          t.displaySmall,
          t.headlineLarge,
          t.headlineMedium,
          t.headlineSmall,
        ]) {
          expect(style!.fontFamily, startsWith('Lora'));
        }
        for (final style in [
          t.bodyLarge,
          t.bodyMedium,
          t.bodySmall,
          t.titleLarge,
          t.titleMedium,
          t.titleSmall,
          t.labelLarge,
          t.labelMedium,
          t.labelSmall,
        ]) {
          expect(style!.fontFamily, startsWith('Geist'));
          expect(style.fontFamily, isNot(contains('Mono')));
        }

        final ledger = theme().extension<LedgerText>()!;
        for (final style in [ledger.meta, ledger.kicker, ledger.chip]) {
          expect(style.fontFamily, startsWith('GeistMono'));
        }
        expect(ledger.meta.fontSize, 12);
        expect(ledger.meta.height, 18 / 12);
        expect(ledger.kicker.fontSize, 11);
        expect(ledger.kicker.height, 16 / 11);
        expect(ledger.kicker.fontWeight, FontWeight.w500);
        expect(ledger.kicker.letterSpacing, closeTo(11 * 0.08, 0.001));
        expect(ledger.chip.fontSize, 10);
        expect(ledger.chip.height, 14 / 10);
      });
    }
  });

  testWidgets('LedgerText.of reads the theme extension', (tester) async {
    late LedgerText ledger;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) {
            ledger = LedgerText.of(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(ledger.meta.fontSize, 12);
    expect(LedgerText.kickerText('Today'), 'TODAY');
  });
}
