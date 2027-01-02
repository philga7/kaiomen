import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/core/models/sabbath_day.dart';
import 'package:kindling/core/theme/app_colors.dart';
import 'package:kindling/features/onboarding/screens/commitment_onboarding_screen.dart';
import 'package:kindling/features/onboarding/screens/sabbath_onboarding_screen.dart';

import '../../../support/keyboard.dart';
import '../../../support/themed_app.dart';

final _minutes = [for (final d in CommitmentDuration.values) d.label];
final _days = [for (final d in SabbathDay.values) d.label];

/// The box that draws the choice labelled [label].
Finder _chip(String label) => find
    .ancestor(of: find.text(label), matching: find.byType(AnimatedContainer))
    .first;

BoxDecoration _decoration(WidgetTester tester, String label) =>
    tester.widget<AnimatedContainer>(_chip(label)).decoration! as BoxDecoration;

void main() {
  setUpAll(stubThemeFonts);

  final screens = {
    'minutes': (const CommitmentOnboardingScreen() as Widget, _minutes),
    'rest day': (const SabbathOnboardingScreen() as Widget, _days),
  };

  for (final MapEntry(key: name, value: (screen, labels)) in screens.entries) {
    group(name, () {
      // Whether [label] is drawn as the picked one.
      bool picked(WidgetTester tester, String label) => name == 'minutes'
          ? find
                .descendant(of: _chip(label), matching: find.byType(Icon))
                .evaluate()
                .isNotEmpty
          : tester.widget<Text>(find.text(label)).style!.color ==
                AppColors.surfaceLight;

      testWidgets('Tab reaches every choice in order', (tester) async {
        await pumpThemed(tester, screen, dark: true);
        await tabTo(tester, labels.first);
        for (final label in labels.skip(1)) {
          await tab(tester);
          expect(focusedText(), label);
        }
      });

      testWidgets('Enter and Space pick the focused choice', (tester) async {
        await pumpThemed(tester, screen, dark: true);
        await tabTo(tester, labels.first);
        await press(tester, LogicalKeyboardKey.enter);
        expect(picked(tester, labels.first), isTrue);
        await tab(tester);
        await tab(tester);
        await press(tester, LogicalKeyboardKey.space);
        expect(picked(tester, labels[2]), isTrue);
        expect(picked(tester, labels.first), isFalse);
        expect(focusedText(), labels[2]);

        await tabTo(tester, labels.last);
        Actions.invoke(
          FocusManager.instance.primaryFocus!.context!,
          const ButtonActivateIntent(),
        );
        await tester.pumpAndSettle();
        expect(picked(tester, labels.last), isTrue);
      });

      testWidgets('dark outlines the focused choice, all of it', (
        tester,
      ) async {
        useKeyboard();
        // A narrow phone, where choices touch the edges of the scroll view.
        await pumpThemed(
          tester,
          screen,
          dark: true,
          size: const Size(320, 640),
        );
        for (final label in labels) {
          await tabTo(tester, label);
          final box = tester.getRect(_chip(label));
          final colors = await paintedColors(tester, [
            box.centerLeft - const Offset(1, 0),
            box.centerRight + const Offset(1, 0),
            box.topCenter - const Offset(0, 1),
            box.bottomCenter + const Offset(0, 1),
          ]);
          for (final color in colors) {
            // Loose enough for the soft edge of a round chip.
            expect(
              color,
              isSameColorAs(AppColors.amberLight, threshold: 0.06),
              reason: label,
            );
          }
        }
      });

      testWidgets('light fills the focused choice', (tester) async {
        useKeyboard();
        await pumpThemed(tester, screen, dark: false);
        // Not the picked one, so the fill shows.
        final label = labels.last;
        final before = _decoration(tester, label).color!;
        await tabTo(tester, label);
        final focus = Theme.of(tester.element(_chip(label))).focusColor;
        expect(
          _decoration(tester, label).color,
          Color.alphaBlend(focus, before),
        );
        await tab(tester);
        expect(_decoration(tester, label).color, before);
      });

      testWidgets('touch shows no focus', (tester) async {
        await pumpThemed(tester, screen, dark: false);
        final before = _decoration(tester, labels[1]).color;
        await tester.tap(find.text(labels.last));
        await tester.pumpAndSettle();
        expect(picked(tester, labels.last), isTrue);
        expect(focusedText(), isEmpty);
        // Neither focused nor picked before or after: no fill was added.
        if (name == 'rest day') {
          expect(_decoration(tester, labels[1]).color, before);
        }
      });

      testWidgets('choices keep their names and roles', (tester) async {
        final semantics = tester.ensureSemantics();
        await pumpThemed(tester, screen, dark: false);
        for (final label in labels) {
          expect(
            tester.getSemantics(find.text(label)),
            matchesSemantics(
              label: label,
              hasTapAction: true,
              isFocusable: true,
              hasFocusAction: true,
            ),
          );
        }
        semantics.dispose();
      });
    });
  }
}
