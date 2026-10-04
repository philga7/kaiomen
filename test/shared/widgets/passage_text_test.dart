import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/shared/widgets/passage_text.dart';

void main() {
  testWidgets('PassageText renders the verse number and text', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: PassageText(verseNumber: 3, text: 'x')),
      ),
    );

    final text = tester.widget<Text>(
      find.descendant(
        of: find.byType(PassageText),
        matching: find.byType(Text),
      ),
    );
    final spans = (text.textSpan! as TextSpan).children!.cast<TextSpan>();

    expect(spans.map((span) => span.text), ['3 ', 'x']);
    expect(find.text('3 x', findRichText: true), findsOneWidget);
  });
}
