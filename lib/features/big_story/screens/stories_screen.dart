import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/constants/breakpoints.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/kindling_colors.dart';
import '../../../core/widgets/focus_ring.dart';
import '../../../core/widgets/ledger/ledger_panel.dart';
import '../../../core/widgets/ledger/ledger_row.dart';
import '../../../core/widgets/ledger/ledger_text_helpers.dart';
import '../models/big_story_progress.dart';
import '../models/story.dart';
import '../providers/big_story_provider.dart';
import '../providers/story_provider.dart';

/// Every live story, one panel per part, with where the reader stands
/// (KIN-200). Opened from Home's Big Story row.
class StoriesScreen extends ConsumerWidget {
  const StoriesScreen({super.key});

  /// The row of story [number].
  static Key rowKey(int number) => ValueKey('stories-row-$number');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = KindlingColors.of(context);
    final catalog = ref.watch(storyCatalogProvider);
    final progress = ref.watch(bigStoryProvider);
    final stories = catalog.value;
    final saved = progress.value;

    final List<Widget> panels;
    if (catalog.hasError || progress.hasError || (stories?.isEmpty ?? false)) {
      panels = [
        _LoadError(
          onRetry: () {
            ref.invalidate(storyCatalogProvider);
            ref.invalidate(bigStoryProvider);
          },
        ),
      ];
    } else if (stories == null || saved == null) {
      panels = const [LedgerPanel(loading: true)];
    } else {
      final parts = <int, List<StorySummary>>{};
      for (final story in stories) {
        (parts[story.part] ??= []).add(story);
      }
      panels = [
        for (final MapEntry(key: part, value: inPart) in parts.entries)
          _PartPanel(
            part: part,
            stories: inPart,
            saved: saved,
            liveCount: stories.length,
          ),
      ];
    }

    return Scaffold(
      backgroundColor: colors.parchment,
      appBar: AppBar(
        backgroundColor: colors.parchment,
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: Border(bottom: BorderSide(color: colors.rule)),
        leading: IconButton(
          tooltip: AppStrings.backTooltip,
          icon: Icon(
            Icons.arrow_back_ios_new,
            size: 18,
            color: colors.amberInk,
          ),
          // Opened by its address there is nothing to pop.
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/home'),
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: Breakpoints.maxContentWidth,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.xl,
                  AppSpacing.lg,
                  AppSpacing.xl * 2,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.md,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        AppStrings.storiesTitle,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              fontWeight: FontWeight.w500,
                              color: colors.textPrimary,
                            ),
                      ),
                    ),
                    ...panels,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = KindlingColors.of(context);

    return LedgerPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.storiesLoadError,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton(
            onPressed: onRetry,
            style: OutlinedButton.styleFrom(
              foregroundColor: colors.textPrimary,
              minimumSize: const Size(64, 44),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.control),
              ),
            ).copyWith(side: colors.outlinedSide(light: colors.ruleStrong)),
            child: const Text(AppStrings.tryAgain),
          ),
        ],
      ),
    );
  }
}

class _PartPanel extends StatelessWidget {
  const _PartPanel({
    required this.part,
    required this.stories,
    required this.saved,
    required this.liveCount,
  });

  /// Inside the panel's 1px border.
  static const innerRadius = Radius.circular(AppRadius.panel - 1);

  final int part;
  final List<StorySummary> stories;
  final BigStoryProgress saved;
  final int liveCount;

  @override
  Widget build(BuildContext context) {
    final heading = AppStrings.storyPart(part);
    final current = saved.currentStory(liveCount);

    return LedgerPanel(
      // Inside the 1px border, and clipped so a highlighted last row keeps the
      // panel's round corners.
      padding: const EdgeInsets.all(1),
      child: ClipRRect(
        borderRadius: const BorderRadius.all(innerRadius),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              // Read as written, not as the uppercase drawing.
              child: Semantics(
                container: true,
                header: true,
                label: heading,
                excludeSemantics: true,
                child: Kicker(heading),
              ),
            ),
            for (final story in stories)
              _StoryListRow(
                key: StoriesScreen.rowKey(story.id),
                story: story,
                isFinished: saved.isFinished(story.id),
                isCurrent: story.id == current,
                isLast: story == stories.last,
                isOpen: saved.canOpen(story.id, liveCount),
                quizScore: saved.quizScores[story.id - 1],
              ),
          ],
        ),
      ),
    );
  }
}

class _StoryListRow extends StatelessWidget {
  const _StoryListRow({
    required this.story,
    required this.isFinished,
    required this.isCurrent,
    required this.isLast,
    required this.isOpen,
    required this.quizScore,
    super.key,
  });

  final StorySummary story;
  final bool isFinished;
  final bool isCurrent;

  /// Last in its panel, so it has the panel's round bottom corners.
  final bool isLast;
  final bool isOpen;

  /// Best score saved for this story, if any.
  final int? quizScore;

  @override
  Widget build(BuildContext context) {
    final colors = KindlingColors.of(context);
    final (icon, iconColor, status) = switch (this) {
      _ when isFinished => (
        Icons.check_circle,
        colors.positiveInk,
        AppStrings.storyFinished,
      ),
      _ when isCurrent => (
        Icons.play_circle,
        colors.amberInk,
        AppStrings.storyUpNext,
      ),
      // Unlocked out of turn, when progress from two devices skips a story.
      _ when isOpen => (Icons.circle_outlined, colors.textSecondary, null),
      _ => (Icons.lock, colors.textSecondary, AppStrings.storyLocked),
    };
    final score = quizScore;
    final quiz = isFinished && score != null
        ? AppStrings.ledgerQuizDetail(score, maxQuizScore)
        : null;
    final label = AppStrings.storyRowLabel(
      story.id,
      story.title,
      status: status,
      minutes: story.minutes,
      quiz: quiz,
    );

    final row = LedgerRow(
      highlighted: isCurrent,
      child: Row(
        children: [
          Icon(icon, size: 22, color: iconColor),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  story.title,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontSize: 17,
                    height: 23 / 17,
                    fontWeight: FontWeight.w600,
                    color: isOpen ? colors.textPrimary : colors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                MetaText(
                  AppStrings.storyRowMeta(story.id, story.minutes, quiz),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (!isOpen) {
      return Semantics(
        container: true,
        label: label,
        excludeSemantics: true,
        child: row,
      );
    }
    return MergeSemantics(
      child: Semantics(
        button: true,
        label: label,
        child: Stack(
          children: [
            ExcludeSemantics(child: row),
            // Over the row, so touch and keyboard focus show on its tint.
            Positioned.fill(
              child: Material(
                type: MaterialType.transparency,
                child: FocusRing(
                  borderRadius: isLast
                      ? const BorderRadius.vertical(
                          bottom: _PartPanel.innerRadius,
                        )
                      : BorderRadius.zero,
                  child: InkWell(
                    onTap: () => context.push('/story/${story.id}'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
