import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/kindling_colors.dart';

class PassageText extends StatelessWidget {
  const PassageText({super.key, required this.verseNumber, required this.text});

  final int verseNumber;
  final String text;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final passageStyle = textTheme.bodyLarge?.copyWith(
      color: KindlingColors.of(context).textPrimary,
      fontWeight: FontWeight.w400,
      height: 1.6,
      fontSize: 20,
    );
    final verseNumberStyle = textTheme.labelLarge?.copyWith(
      color: AppColors.amber,
      fontWeight: FontWeight.bold,
    );

    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: '$verseNumber ', style: verseNumberStyle),
          TextSpan(text: text, style: passageStyle),
        ],
      ),
    );
  }
}
