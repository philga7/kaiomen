import 'package:flutter/material.dart';
import 'package:kindling/core/constants/app_strings.dart';
import 'package:kindling/core/theme/app_spacing.dart';
import 'package:kindling/core/theme/kindling_colors.dart';
import 'package:kindling/core/theme/ledger_text.dart';

/// A Ledger "now" note: `card` fill, radius 8, an inline mono kicker, then
/// one to three sentences (KIN-169).
class NowBox extends StatelessWidget {
  const NowBox({
    required this.text,
    this.kicker = AppStrings.ledgerNow,
    super.key,
  });

  static const frameKey = Key('now-box-frame');

  final String text;

  /// Sentence-case kicker, drawn uppercase. Defaults to "Now"; for example
  /// "Why" works too.
  final String kicker;

  @override
  Widget build(BuildContext context) {
    final colors = KindlingColors.of(context);
    final body = Theme.of(
      context,
    ).textTheme.bodyMedium?.copyWith(color: colors.textPrimary);

    return DecoratedBox(
      key: frameKey,
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(AppRadius.inner),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: LedgerText.kickerText(kicker),
                style: LedgerText.of(
                  context,
                ).kicker.copyWith(color: colors.amberInk),
              ),
              const TextSpan(text: ' '),
              TextSpan(text: text),
            ],
          ),
          style: body,
        ),
      ),
    );
  }
}
