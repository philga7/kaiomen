import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/core/theme/app_colors.dart';
import 'package:kindling/features/settings/widgets/privacy_link.dart';

import '../../../support/themed_app.dart';

void main() {
  setUpAll(stubThemeFonts);

  for (final dark in [true, false]) {
    testWidgets('has an outline only with keyboard focus in dark: '
        '${dark ? 'dark' : 'light'}', (tester) async {
      useKeyboard();
      await pumpThemed(
        tester,
        Center(
          child: PrivacyLink(label: 'Privacy', onTap: () {}),
        ),
        dark: dark,
      );
      // One pixel above the link, in its middle.
      final edge =
          tester.getRect(find.byType(InkWell)).topCenter - const Offset(0, 1);
      expect(await paintedColors(tester, [edge]), [
        isNot(AppColors.amberLight),
      ]);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(await paintedColors(tester, [edge]), [
        dark ? AppColors.amberLight : isNot(AppColors.amberLight),
      ]);
    });
  }
}
