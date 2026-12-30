import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/kindling_colors.dart';
import '../../core/theme/ledger_text.dart';
import '../../core/widgets/ledger/hairline_progress.dart';
import '../../core/widgets/ledger/label_chip.dart';
import '../../core/widgets/ledger/ledger_text_helpers.dart';

// Shared Ledger chrome for the chapter and Big Story readers (KIN-171).

/// Reader header: back button, mono track kicker, Lora title, WEB chip and a
/// 1px `rule` underneath.
///
/// A long title wraps and is never cut off (KIN-206). The header grows
/// downwards for it; the buttons and the chip stay level with the first line.
class ReaderHeader extends StatelessWidget {
  const ReaderHeader({
    required this.kicker,
    required this.title,
    required this.onBack,
    this.actions = const [],
    super.key,
  });

  static const ruleKey = Key('reader-header-rule');

  static const _titleSize = 22.0;
  static const _titleLineHeight = 28.0;
  static const _kickerGap = 2.0;

  /// Sentence or upper case; drawn uppercase.
  final String kicker;
  final String title;
  final VoidCallback onBack;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final colors = KindlingColors.of(context);
    final titleStyle = Theme.of(context).textTheme.headlineSmall?.copyWith(
      fontSize: _titleSize,
      height: _titleLineHeight / _titleSize,
      fontWeight: FontWeight.w500,
      color: colors.textPrimary,
    );

    // The height of the row with a one-line title. Everything centers on it,
    // so a wrapped title only adds height below.
    final kickerStyle = LedgerText.of(context).kicker;
    double lineHeight(TextStyle? style) =>
        MediaQuery.textScalerOf(context).scale(style?.fontSize ?? 0) *
        (style?.height ?? 1);
    final oneLineText =
        lineHeight(kickerStyle) + _kickerGap + lineHeight(titleStyle);
    final buttonHeight =
        kMinInteractiveDimension +
        Theme.of(context).visualDensity.baseSizeAdjustment.dy;
    final rowHeight = math.max(oneLineText, buttonHeight);

    Widget level(Widget child) => SizedBox(
      height: rowHeight,
      child: Center(widthFactor: 1, child: child),
    );

    return Material(
      color: colors.parchment,
      child: SafeArea(
        bottom: false,
        child: DecoratedBox(
          key: ruleKey,
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: colors.rule)),
          ),
          child: Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
              AppSpacing.xs,
              AppSpacing.sm,
              actions.isEmpty ? AppSpacing.lg : AppSpacing.xs,
              AppSpacing.sm,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                level(
                  IconButton(
                    tooltip: AppStrings.backTooltip,
                    icon: Icon(
                      Icons.arrow_back_ios_new,
                      size: 18,
                      color: colors.amberInk,
                    ),
                    onPressed: onBack,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      vertical: (rowHeight - oneLineText) / 2,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Kicker(kicker, color: colors.amberInk),
                        const SizedBox(height: _kickerGap),
                        Text(title, style: titleStyle),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                level(const LabelChip(AppStrings.webChip)),
                if (actions.isNotEmpty) const SizedBox(width: AppSpacing.xs),
                for (final action in actions) level(action),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Mono meta line under the header: verse count, reading time, position.
class ReaderMetaLine extends StatelessWidget {
  const ReaderMetaLine({
    required this.verseCount,
    required this.minutes,
    this.position,
    super.key,
  });

  final int verseCount;
  final int minutes;
  final String? position;

  @override
  Widget build(BuildContext context) {
    return MetaText(
      AppStrings.readerMeta(
        verseCount: verseCount,
        minutes: minutes,
        position: position,
      ).toUpperCase(),
    );
  }
}

/// Pinned reader footer: a "CHAPTER PROGRESS" (or "STORY PROGRESS") kicker,
/// a mono "verse N of M · P%" and a hairline bar. Mark as Read is not here:
/// it stays inline after the last verse (KIN-178).
class ReaderProgressFooter extends StatelessWidget {
  const ReaderProgressFooter({
    required this.progress,
    required this.verseCount,
    this.verseProgress,
    this.label = AppStrings.chapterProgress,
    super.key,
  });

  /// The kicker over the bar.
  final String label;

  /// Scroll progress, 0 to 1.
  final double progress;
  final int verseCount;

  /// Progress through the verses alone, 0 to 1, when other text follows them.
  /// Defaults to [progress].
  final double? verseProgress;

  /// Approximately the verse the reader has reached: scroll fraction times
  /// [verseCount], 1 to [verseCount]. Verse lengths vary, so it can drift a
  /// verse or two from the one on screen.
  static int currentVerse(double progress, int verseCount) {
    if (verseCount < 1) return 0;
    return (progress.clamp(0.0, 1.0) * verseCount).ceil().clamp(1, verseCount);
  }

  @override
  Widget build(BuildContext context) {
    final colors = KindlingColors.of(context);
    final p = progress.clamp(0.0, 1.0);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.parchment,
        border: Border(top: BorderSide(color: colors.rule)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.xl,
            AppSpacing.lg,
          ),
          child: HairlineProgress(
            value: p,
            label: label,
            trailingLabel: AppStrings.verseProgress(
              currentVerse(verseProgress ?? p, verseCount),
              verseCount,
              (p * 100).round(),
            ),
            widestTrailingLabel: AppStrings.verseProgress(
              verseCount,
              verseCount,
              100,
            ),
          ),
        ),
      ),
    );
  }
}

/// Full-width primary action at the end of a reading, such as Mark as Read.
class ReaderPrimaryButton extends StatelessWidget {
  const ReaderPrimaryButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.isLoading = false,
    super.key,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: isLoading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.amber,
          foregroundColor: AppColors.surfaceLight,
          // Saving keeps the button amber; the spinner says it is busy.
          disabledBackgroundColor: isLoading ? AppColors.amber : null,
          disabledForegroundColor: isLoading ? AppColors.surfaceLight : null,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.control),
          ),
        ),
        icon: isLoading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.surfaceLight,
                ),
              )
            : Icon(icon, size: 18),
        label: Text(label),
      ),
    );
  }
}
