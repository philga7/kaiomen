import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kindling/core/theme/app_colors.dart';
import 'package:kindling/core/theme/app_theme.dart';
import 'package:kindling/shared/widgets/passage_text.dart';

Future<void> _pump(WidgetTester tester, ThemeData theme) {
  return tester.pumpWidget(
    MaterialApp(
      theme: theme,
      home: const Scaffold(body: PassageText(verseNumber: 3, text: 'x')),
    ),
  );
}

Text _outerText(WidgetTester tester) => tester.widget<Text>(
  find
      .descendant(of: find.byType(PassageText), matching: find.byType(Text))
      .first,
);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('scripture is Lora 18/30 (KIN-171)', (tester) async {
    await _pump(tester, AppTheme.light);

    final spans = (_outerText(tester).textSpan! as TextSpan).children!;
    final body = spans.whereType<TextSpan>().single;

    expect(body.text, 'x');
    expect(body.style?.fontFamily, contains('Lora'));
    expect(body.style?.fontSize, 18);
    expect(body.style!.height! * body.style!.fontSize!, closeTo(30, 0.01));
    expect(body.style?.color, AppColors.textPrimary);
  });

  for (final (name, theme, ink) in [
    ('light', () => AppTheme.light, AppColors.amberInk),
    ('dark', () => AppTheme.dark, AppColors.amberLight),
  ]) {
    testWidgets('$name: the verse number is a small mono amberInk '
        'superscript (KIN-171)', (tester) async {
      await _pump(tester, theme());

      final spans = (_outerText(tester).textSpan! as TextSpan).children!;
      final sup = spans.whereType<WidgetSpan>().single;
      expect(sup.alignment, PlaceholderAlignment.baseline);
      final lift = tester.widget<Transform>(
        find.ancestor(of: find.text('3'), matching: find.byType(Transform)),
      );
      expect(lift.transform.getTranslation().y, lessThan(0));

      final number = tester.widget<Text>(find.text('3'));
      expect(number.style?.fontFamily, contains('GeistMono'));
      expect(number.style!.fontSize!, lessThan(18));
      expect(number.style?.color, ink);
    });
  }

  testWidgets('screen readers hear the verse number with its text', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, AppTheme.light);

    expect(find.bySemanticsLabel('3 x'), findsOneWidget);
    handle.dispose();
  });
}
