import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/kindling_colors.dart';
import '../../core/theme/ledger_text.dart';

/// One verse in a reader: Lora 18/30 scripture with a small mono `amberInk`
/// superscript verse number (KIN-171).
///
/// Screen readers hear "3 text": the number stays in the label even though
/// it is drawn as a superscript.
class PassageText extends StatelessWidget {
  const PassageText({super.key, required this.verseNumber, required this.text});

  final int verseNumber;
  final String text;

  static const double fontSize = 18;
  static const double lineHeight = 30;

  /// How far the verse number is lifted above the baseline.
  static const double superscriptRise = -7;

  @override
  Widget build(BuildContext context) {
    final colors = KindlingColors.of(context);
    final passageStyle = GoogleFonts.lora(
      fontSize: fontSize,
      height: lineHeight / fontSize,
      fontWeight: FontWeight.w400,
      color: colors.textPrimary,
    );
    final numberStyle = LedgerText.of(context).meta.copyWith(
      fontSize: 11,
      height: 1,
      fontWeight: FontWeight.w500,
      color: colors.amberInk,
    );

    return Semantics(
      label: '$verseNumber $text',
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(
          children: [
            WidgetSpan(
              alignment: PlaceholderAlignment.baseline,
              baseline: TextBaseline.alphabetic,
              child: Transform.translate(
                offset: const Offset(0, superscriptRise),
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(end: 4),
                  child: Text('$verseNumber', style: numberStyle),
                ),
              ),
            ),
            TextSpan(text: text, style: passageStyle),
          ],
        ),
      ),
    );
  }
}
