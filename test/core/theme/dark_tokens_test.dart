import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kindling/core/theme/app_colors.dart';
import 'package:kindling/core/theme/app_spacing.dart';
import 'package:kindling/core/theme/app_theme.dart';
import 'package:kindling/core/theme/kindling_colors.dart';

import '../../support/contrast.dart';
import '../../support/themed_app.dart';

/// Every dark background a control, ring or secondary text sits on.
final _backgrounds = <String, Color>{
  'parchmentDark': AppColors.parchmentDark,
  'surfaceDark': AppColors.surfaceDark,
  'cardDark': AppColors.cardDark,
  'amberWashDark': AppColors.amberWashDark,
  // Behind the Settings radio.
  'textSecondaryDark 10% on surfaceDark': Color.alphaBlend(
    AppColors.textSecondaryDark.withValues(alpha: 0.1),
    AppColors.surfaceDark,
  ),
};

final _palette = <Color>[
  AppColors.parchment,
  AppColors.parchmentDark,
  AppColors.amber,
  AppColors.amberLight,
  AppColors.streakOrange,
  AppColors.textPrimary,
  AppColors.textSecondary,
  AppColors.textSecondaryDark,
  AppColors.surfaceLight,
  AppColors.surfaceDark,
  AppColors.cardDark,
  AppColors.ruleDark,
  AppColors.ruleStrongDark,
  AppColors.controlDark,
  AppColors.amberWashDark,
  Color(0xFF000000),
];

Map<String, Color> _roles(ColorScheme s) => {
  'primary': s.primary,
  'onPrimary': s.onPrimary,
  'primaryContainer': s.primaryContainer,
  'onPrimaryContainer': s.onPrimaryContainer,
  'primaryFixed': s.primaryFixed,
  'primaryFixedDim': s.primaryFixedDim,
  'onPrimaryFixed': s.onPrimaryFixed,
  'onPrimaryFixedVariant': s.onPrimaryFixedVariant,
  'secondary': s.secondary,
  'onSecondary': s.onSecondary,
  'secondaryContainer': s.secondaryContainer,
  'onSecondaryContainer': s.onSecondaryContainer,
  'secondaryFixed': s.secondaryFixed,
  'secondaryFixedDim': s.secondaryFixedDim,
  'onSecondaryFixed': s.onSecondaryFixed,
  'onSecondaryFixedVariant': s.onSecondaryFixedVariant,
  'tertiary': s.tertiary,
  'onTertiary': s.onTertiary,
  'tertiaryContainer': s.tertiaryContainer,
  'onTertiaryContainer': s.onTertiaryContainer,
  'tertiaryFixed': s.tertiaryFixed,
  'tertiaryFixedDim': s.tertiaryFixedDim,
  'onTertiaryFixed': s.onTertiaryFixed,
  'onTertiaryFixedVariant': s.onTertiaryFixedVariant,
  'error': s.error,
  'onError': s.onError,
  'errorContainer': s.errorContainer,
  'onErrorContainer': s.onErrorContainer,
  'surface': s.surface,
  'onSurface': s.onSurface,
  // ignore: deprecated_member_use
  'surfaceVariant': s.surfaceVariant,
  'surfaceDim': s.surfaceDim,
  'surfaceBright': s.surfaceBright,
  'surfaceContainerLowest': s.surfaceContainerLowest,
  'surfaceContainerLow': s.surfaceContainerLow,
  'surfaceContainer': s.surfaceContainer,
  'surfaceContainerHigh': s.surfaceContainerHigh,
  'surfaceContainerHighest': s.surfaceContainerHighest,
  'onSurfaceVariant': s.onSurfaceVariant,
  'outline': s.outline,
  'outlineVariant': s.outlineVariant,
  'shadow': s.shadow,
  'scrim': s.scrim,
  'inverseSurface': s.inverseSurface,
  'onInverseSurface': s.onInverseSurface,
  'inversePrimary': s.inversePrimary,
  'surfaceTint': s.surfaceTint,
  // ignore: deprecated_member_use
  'background': s.background,
  // ignore: deprecated_member_use
  'onBackground': s.onBackground,
};

const _focused = {WidgetState.focused};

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
  await tester.pumpAndSettle();
  return colors;
}

Future<void> _openPicker(WidgetTester tester, TimePickerEntryMode mode) async {
  tester.view.physicalSize = const Size(800, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => showTimePicker(
            context: context,
            initialTime: const TimeOfDay(hour: 21, minute: 37),
            initialEntryMode: mode,
          ),
          child: const Text('open'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

Color _textColor(WidgetTester tester, String text) =>
    tester.renderObject<RenderParagraph>(find.text(text)).text.style!.color!;

Material _materialAround(WidgetTester tester, Finder finder) =>
    tester.widget<Material>(
      find.ancestor(of: finder, matching: find.byType(Material)).first,
    );

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('dark contrast table', () {
    test('controlDark is the palette midpoint', () {
      expect(AppColors.controlDark, const Color(0xFF76726B));
      final middle = Color.lerp(
        AppColors.ruleStrongDark,
        AppColors.textSecondaryDark,
        0.5,
      )!;
      // Within one step of each 8-bit channel.
      const step = 1 / 255 + 1e-6;
      expect(AppColors.controlDark.r, closeTo(middle.r, step));
      expect(AppColors.controlDark.g, closeTo(middle.g, step));
      expect(AppColors.controlDark.b, closeTo(middle.b, step));
    });

    for (final bg in _backgrounds.entries) {
      testWidgets('on ${bg.key}', (tester) async {
        final theme = AppTheme.dark;
        expect(
          contrast(AppColors.controlDark, bg.value),
          greaterThanOrEqualTo(3),
        );
        expect(
          contrast(AppColors.textSecondaryDark, bg.value),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrast(
            AppColors.textSecondaryDark,
            Color.alphaBlend(theme.focusColor, bg.value),
          ),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrast(AppColors.amberLight, bg.value),
          greaterThanOrEqualTo(3),
        );
        expect(
          contrast(AppColors.parchment, bg.value),
          greaterThanOrEqualTo(3),
        );
      });
    }

    test('textPrimary on amberLight', () {
      expect(
        contrast(AppColors.textPrimary, AppColors.amberLight),
        greaterThanOrEqualTo(4.5),
      );
    });
  });

  group('AppTheme.dark', () {
    testWidgets('every ColorScheme color is from the palette', (tester) async {
      for (final role in _roles(AppTheme.dark.colorScheme).entries) {
        expect(_palette, contains(role.value), reason: role.key);
      }
    });

    testWidgets('roles the picker and containers rely on', (tester) async {
      final s = AppTheme.dark.colorScheme;
      expect(s.primary, AppColors.amberLight);
      expect(s.onPrimary, AppColors.textPrimary);
      expect(s.primaryContainer, AppColors.amberWashDark);
      expect(s.onPrimaryContainer, AppColors.amberLight);
      expect(s.surfaceContainerHigh, AppColors.cardDark);
      expect(s.surfaceDim, AppColors.parchmentDark);
      expect(s.outline, AppColors.ruleDark);
      expect(s.error, AppColors.streakOrange);
    });

    testWidgets('default text is parchment', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: const Scaffold(body: Text('hello')),
        ),
      );
      expect(_textColor(tester, 'hello'), AppColors.parchment);
    });

    testWidgets('focus fill is faint amber', (tester) async {
      expect(AppTheme.dark.focusColor, AppColors.amber.withValues(alpha: 0.08));
    });

    testWidgets('button focus sides', (tester) async {
      useKeyboard();
      final theme = AppTheme.dark;
      const ring = BorderSide(color: AppColors.amberLight, width: 2);
      const outer = BorderSide(
        color: AppColors.parchment,
        width: 2,
        strokeAlign: BorderSide.strokeAlignOutside,
      );
      final outlined = theme.outlinedButtonTheme.style!.side!;
      expect(outlined.resolve(_focused), ring);
      expect(
        outlined.resolve({}),
        const BorderSide(color: AppColors.controlDark),
      );
      for (final style in [
        theme.textButtonTheme.style!,
        theme.iconButtonTheme.style!,
      ]) {
        expect(style.side!.resolve(_focused), ring);
        expect(style.side!.resolve({}), isNull);
      }
      for (final style in [
        theme.filledButtonTheme.style!,
        theme.elevatedButtonTheme.style!,
      ]) {
        expect(style.side!.resolve(_focused), outer);
        expect(style.side!.resolve({}), isNull);
      }
    });

    testWidgets('text selection', (tester) async {
      final selection = AppTheme.dark.textSelectionTheme;
      expect(selection.cursorColor, AppColors.amberLight);
      expect(selection.selectionHandleColor, AppColors.amberLight);
      expect(selection.selectionColor, AppColors.amber.withValues(alpha: 0.32));
    });
  });

  group('AppTheme.light is unchanged', () {
    testWidgets('color scheme', (tester) async {
      expect(
        AppTheme.light.colorScheme,
        ColorScheme.fromSeed(seedColor: AppColors.amber).copyWith(
          primary: AppColors.amber,
          onPrimary: AppColors.surfaceLight,
          surface: AppColors.surfaceLight,
          onSurface: AppColors.textPrimary,
          onSurfaceVariant: AppColors.textSecondary,
          outline: AppColors.rule,
        ),
      );
    });

    testWidgets('focus color and button sides', (tester) async {
      useKeyboard();
      final theme = AppTheme.light;
      expect(theme.focusColor, AppColors.amber.withValues(alpha: 0.32));
      for (final states in [<WidgetState>{}, _focused]) {
        expect(
          theme.outlinedButtonTheme.style!.side!.resolve(states),
          const BorderSide(color: AppColors.rule),
        );
        for (final style in [
          theme.filledButtonTheme.style!,
          theme.elevatedButtonTheme.style!,
          theme.textButtonTheme.style!,
          theme.iconButtonTheme.style!,
        ]) {
          expect(style.side?.resolve(states), isNull);
        }
      }
    });

    testWidgets('has no picker, tooltip or selection theme', (tester) async {
      final theme = AppTheme.light;
      expect(theme.timePickerTheme, const TimePickerThemeData());
      expect(theme.tooltipTheme, const TooltipThemeData());
      expect(theme.textSelectionTheme, const TextSelectionThemeData());
    });
  });

  group('KindlingColors controls', () {
    testWidgets('dark', (tester) async {
      useKeyboard();
      final c = await _colorsFor(tester, AppTheme.dark);
      expect(c.control(light: AppColors.cardLight), AppColors.controlDark);
      final side = c.outlinedSide(light: AppColors.rule);
      expect(side.resolve({}), const BorderSide(color: AppColors.controlDark));
      expect(
        side.resolve(_focused),
        const BorderSide(color: AppColors.amberLight, width: 2),
      );
    });

    testWidgets('light', (tester) async {
      useKeyboard();
      final c = await _colorsFor(tester, AppTheme.light);
      expect(c.control(light: AppColors.cardLight), AppColors.cardLight);
      final side = c.outlinedSide(light: AppColors.ruleStrong);
      for (final states in [<WidgetState>{}, _focused]) {
        expect(
          side.resolve(states),
          const BorderSide(color: AppColors.ruleStrong),
        );
      }
    });
  });

  group('dark time picker', () {
    testWidgets('dial mode', (tester) async {
      await _openPicker(tester, TimePickerEntryMode.dial);

      final dialog = _materialAround(tester, find.text('Select time'));
      expect(dialog.color, AppColors.surfaceDark);
      final shape = dialog.shape! as RoundedRectangleBorder;
      expect(shape.borderRadius, BorderRadius.circular(28));
      expect(shape.side, const BorderSide(color: AppColors.ruleDark));
      expect(_textColor(tester, 'Select time'), AppColors.textSecondaryDark);

      // Header: hour is the selected control, minute is not.
      expect(
        _materialAround(tester, find.text('9')).color,
        AppColors.amberLight,
      );
      expect(_textColor(tester, '9'), AppColors.textPrimary);
      expect(
        _materialAround(tester, find.text('37')).color,
        AppColors.cardDark,
      );
      expect(_textColor(tester, '37'), AppColors.parchment);
      expect(_textColor(tester, ':'), AppColors.parchment);

      expect(
        _materialAround(tester, find.text('PM')).color,
        AppColors.amberLight,
      );
      expect(_textColor(tester, 'PM'), AppColors.textPrimary);
      expect(
        _materialAround(tester, find.text('AM')).color,
        Colors.transparent,
      );
      expect(_textColor(tester, 'AM'), AppColors.textSecondaryDark);

      // The dial numbers are painted, not widgets.
      final dial =
          tester
                  .widgetList<CustomPaint>(find.byType(CustomPaint))
                  .map((paint) => paint.painter)
                  .firstWhere(
                    (painter) => '${painter.runtimeType}' == '_DialPainter',
                  )
              as dynamic;
      expect(dial.backgroundColor, AppColors.cardDark);
      expect(dial.handColor, AppColors.amberLight);
      Color labelColor(dynamic labels) =>
          ((labels as List<dynamic>).first.painter as TextPainter)
              .text!
              .style!
              .color!;
      expect(labelColor(dial.selectedLabels), AppColors.textPrimary);
      expect(labelColor(dial.primaryLabels), AppColors.parchment);

      expect(
        IconTheme.of(
          tester.element(find.byIcon(Icons.keyboard_outlined)),
        ).color,
        AppColors.parchment,
      );
    });

    testWidgets('typing mode', (tester) async {
      await _openPicker(tester, TimePickerEntryMode.input);
      await tester.tap(find.byType(TextField).first);
      await tester.pumpAndSettle();

      expect(find.byType(TextField), findsNWidgets(2));
      for (var i = 0; i < 2; i++) {
        final field = find.byType(TextField).at(i);
        final decoration = tester
            .widget<InputDecorator>(
              find.descendant(of: field, matching: find.byType(InputDecorator)),
            )
            .decoration;
        final text = tester
            .widget<EditableText>(
              find.descendant(of: field, matching: find.byType(EditableText)),
            )
            .style
            .color!;
        expect(decoration.fillColor, AppColors.cardDark);
        expect(text, AppColors.parchment);
        expect(
          contrast(text, decoration.fillColor!),
          greaterThanOrEqualTo(4.5),
        );
        BorderSide side(InputBorder? border) =>
            (border! as OutlineInputBorder).borderSide;
        expect(side(decoration.enabledBorder).color, AppColors.controlDark);
        expect(
          side(decoration.focusedBorder),
          const BorderSide(color: AppColors.amberLight, width: 2),
        );
        expect(side(decoration.errorBorder).color, AppColors.streakOrange);
        expect(
          side(decoration.focusedErrorBorder).color,
          AppColors.streakOrange,
        );
      }
      expect(_textColor(tester, 'PM'), AppColors.textPrimary);
    });
  });

  testWidgets('dark tooltip', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: const Center(
          child: Tooltip(message: 'Back', child: Icon(Icons.arrow_back)),
        ),
      ),
    );
    tester.state<TooltipState>(find.byType(Tooltip)).ensureTooltipVisible();
    await tester.pumpAndSettle();

    final box = tester
        .widgetList<Container>(
          find.ancestor(
            of: find.text('Back'),
            matching: find.byType(Container),
          ),
        )
        .map((container) => container.decoration)
        .whereType<BoxDecoration>()
        .single;
    expect(box.color, AppColors.cardDark);
    expect(box.border, Border.all(color: AppColors.controlDark));
    expect(box.borderRadius, BorderRadius.circular(AppRadius.chip));
    final style = tester
        .renderObject<RenderParagraph>(find.text('Back'))
        .text
        .style!;
    expect(style.color, AppColors.parchment);
    // Material's default on the test platform (Android).
    expect(style.fontSize, 14);
    expect(style.fontFamily, startsWith('Geist'));
  });
}
