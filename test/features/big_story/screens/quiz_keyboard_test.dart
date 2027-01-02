import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/core/constants/app_strings.dart';
import 'package:kindling/core/theme/app_colors.dart';
import 'package:kindling/features/big_story/screens/quiz_screen.dart';

import '../../../support/keyboard.dart';
import '../../../support/themed_app.dart';

const _first = 'The Spirit, like a dove';
const _answers = [_first, 'Fire', 'Rain', 'An angel'];

Future<void> _pump(WidgetTester tester, {bool dark = true}) => pumpThemed(
  tester,
  const QuizScreen(),
  dark: dark,
  route: '/quiz/:id',
  location: '/quiz/1',
);

Finder _row(String letter) => find.byKey(QuizScreen.answerRowKey(letter));

bool _answered() => find.text(AppStrings.nextQuestion).evaluate().isNotEmpty;

void main() {
  setUpAll(stubThemeFonts);

  testWidgets('Tab reaches every answer in order', (tester) async {
    await _pump(tester);
    await tabTo(tester, _first);
    for (final answer in _answers.skip(1)) {
      await tab(tester);
      expect(focusedText(), contains(answer));
    }
  });

  for (final key in [LogicalKeyboardKey.enter, LogicalKeyboardKey.space]) {
    testWidgets('${key.debugName} picks an answer, and the next Tab reaches '
        'Next question', (tester) async {
      await _pump(tester);
      await tabTo(tester, 'Fire');
      await press(tester, key);
      expect(_answered(), isTrue);
      expect(find.text(AppStrings.quizWrongMessage), findsOneWidget);
      await tab(tester);
      expect(focusedText(), AppStrings.nextQuestion);
    });
  }

  testWidgets("Enter on the web's button intent picks an answer", (
    tester,
  ) async {
    await _pump(tester);
    await tabTo(tester, _first);
    Actions.invoke(
      FocusManager.instance.primaryFocus!.context!,
      const ButtonActivateIntent(),
    );
    await tester.pumpAndSettle();
    expect(_answered(), isTrue);
  });

  testWidgets('a locked answer takes no focus', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('Fire'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 8; i++) {
      await tab(tester);
      for (final answer in _answers) {
        expect(focusedText().split('|'), isNot(contains(answer)));
      }
    }
  });

  testWidgets('a keyboard reader goes on at the next answers', (tester) async {
    useKeyboard();
    await _pump(tester);
    await tabTo(tester, _first);
    await press(tester, LogicalKeyboardKey.enter);
    await tab(tester);
    await press(tester, LogicalKeyboardKey.enter);
    expect(find.text(AppStrings.quizPosition(2, 2)), findsOneWidget);
    expect(FocusManager.instance.primaryFocus!.rect, tester.getRect(_row('A')));
    await tab(tester);
    expect(FocusManager.instance.primaryFocus!.rect, tester.getRect(_row('B')));
  });

  for (final key in [LogicalKeyboardKey.enter, LogicalKeyboardKey.space]) {
    testWidgets('holding ${key.debugName} on Next question answers nothing', (
      tester,
    ) async {
      await _pump(tester);
      await tabTo(tester, _first);
      await press(tester, LogicalKeyboardKey.enter);
      await tab(tester);
      await tester.sendKeyDownEvent(key);
      await tester.pumpAndSettle();
      await tester.sendKeyRepeatEvent(key);
      await tester.pumpAndSettle();
      await tester.sendKeyUpEvent(key);
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.quizPosition(2, 2)), findsOneWidget);
      expect(find.text(AppStrings.finishQuiz), findsNothing);
      await press(tester, key);
      expect(find.text(AppStrings.finishQuiz), findsOneWidget);
    });
  }

  testWidgets('a tap on Next question focuses nothing', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('Fire'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.nextQuestion));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.quizPosition(2, 2)), findsOneWidget);
    expect(focusedText(), isEmpty);
  });

  testWidgets('a keyboard pick dips the row like a tap', (tester) async {
    await _pump(tester);
    await tabTo(tester, 'Fire');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    final scale = tester.widget<AnimatedScale>(
      find.ancestor(
        of: find.text('Fire'),
        matching: find.byType(AnimatedScale),
      ),
    );
    expect(scale.scale, 0.97);
    await tester.pumpAndSettle();
  });

  testWidgets('dark outlines the focused answer inside its row', (
    tester,
  ) async {
    useKeyboard();
    await _pump(tester);
    for (final (index, letter) in ['A', 'B', 'C', 'D'].indexed) {
      await tabTo(tester, _answers[index]);
      final row = tester.getRect(_row(letter));
      // The middle of each side.
      final colors = await paintedColors(tester, [
        row.centerLeft + const Offset(1, 0),
        row.centerRight - const Offset(1, 0),
        row.topCenter + const Offset(0, 1),
        row.bottomCenter - const Offset(0, 1),
      ]);
      for (final color in colors) {
        expect(color, isSameColorAs(AppColors.amberLight), reason: letter);
      }
    }
  });

  testWidgets('light fills the focused answer', (tester) async {
    useKeyboard();
    await _pump(tester, dark: false);
    final point = tester.getRect(_row('B')).topRight + const Offset(-8, 8);
    final before = (await paintedColors(tester, [point])).single;
    await tabTo(tester, 'Fire');
    final after = (await paintedColors(tester, [point])).single;
    final focus = Theme.of(tester.element(_row('B'))).focusColor;
    expect(
      after,
      isSameColorAs(Color.alphaBlend(focus, before), threshold: 0.01),
    );
  });

  testWidgets('answers keep their names and roles', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester);
    for (final (index, letter) in ['A', 'B', 'C', 'D'].indexed) {
      expect(
        tester.getSemantics(find.text(_answers[index])),
        matchesSemantics(
          label: '$letter\n${_answers[index]}',
          isButton: true,
          hasTapAction: true,
          isFocusable: true,
          hasFocusAction: true,
        ),
      );
    }
    semantics.dispose();
  });
}
