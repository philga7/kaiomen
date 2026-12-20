import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Geist Mono text styles for Ledger meta lines, kickers and chips (KIN-168).
///
/// Read with [LedgerText.of]. Colors come from the theme; callers may
/// `copyWith(color: …)` using `KindlingColors`.
@immutable
class LedgerText extends ThemeExtension<LedgerText> {
  const LedgerText({
    required this.meta,
    required this.kicker,
    required this.chip,
  });

  /// Dates, counts and other meta: 12/18.
  final TextStyle meta;

  /// Section kickers: 11/16, w500, tracked 0.08em. Pass the text through
  /// [kickerText] so it renders uppercase. The tracking is absolute
  /// (0.88px at 11px); recompute it if you change `fontSize`.
  final TextStyle kicker;

  /// Mono chips: 10/14.
  final TextStyle chip;

  /// Falls back to styles built from the theme's secondary text color when
  /// the theme has no [LedgerText] extension (a bare `ThemeData` in tests).
  static LedgerText of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<LedgerText>() ??
        LedgerText.build(color: theme.colorScheme.onSurfaceVariant);
  }

  /// Kicker copy is set in uppercase.
  static String kickerText(String text) => text.toUpperCase();

  factory LedgerText.build({required Color color}) {
    TextStyle mono(double size, double lineHeight, {FontWeight? weight}) =>
        GoogleFonts.geistMono(
          fontSize: size,
          height: lineHeight / size,
          fontWeight: weight ?? FontWeight.w400,
          color: color,
        );

    return LedgerText(
      meta: mono(12, 18),
      kicker: mono(
        11,
        16,
        weight: FontWeight.w500,
      ).copyWith(letterSpacing: 11 * 0.08),
      chip: mono(10, 14),
    );
  }

  @override
  LedgerText copyWith({TextStyle? meta, TextStyle? kicker, TextStyle? chip}) {
    return LedgerText(
      meta: meta ?? this.meta,
      kicker: kicker ?? this.kicker,
      chip: chip ?? this.chip,
    );
  }

  @override
  LedgerText lerp(covariant LedgerText? other, double t) {
    if (other == null) return this;
    return LedgerText(
      meta: TextStyle.lerp(meta, other.meta, t)!,
      kicker: TextStyle.lerp(kicker, other.kicker, t)!,
      chip: TextStyle.lerp(chip, other.chip, t)!,
    );
  }
}
