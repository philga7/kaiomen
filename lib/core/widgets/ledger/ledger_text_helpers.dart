import 'package:flutter/material.dart';
import 'package:kindling/core/theme/kindling_colors.dart';
import 'package:kindling/core/theme/ledger_text.dart';

/// A Ledger section kicker: uppercase Geist Mono, tracked (KIN-169).
///
/// Pass sentence-case copy; it is drawn uppercase.
class Kicker extends StatelessWidget {
  const Kicker(this.text, {this.color, super.key});

  final String text;

  /// Defaults to `KindlingColors.textSecondary`.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Text(
      LedgerText.kickerText(text),
      style: LedgerText.of(context).kicker.copyWith(
        color: color ?? KindlingColors.of(context).textSecondary,
      ),
    );
  }
}

/// Dates, counts and other meta in Geist Mono (KIN-169).
class MetaText extends StatelessWidget {
  const MetaText(
    this.text, {
    this.color,
    this.textAlign,
    this.maxLines,
    super.key,
  });

  final String text;

  /// Defaults to `KindlingColors.textSecondary`.
  final Color? color;
  final TextAlign? textAlign;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
      style: LedgerText.of(
        context,
      ).meta.copyWith(color: color ?? KindlingColors.of(context).textSecondary),
    );
  }
}
