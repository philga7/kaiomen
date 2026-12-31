import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/kindling_colors.dart';
import '../../../core/utils/xp_calculator.dart';
import '../../../shared/widgets/reader_chrome.dart';
import '../../gamification/providers/stats_provider.dart';
import '../../gamification/providers/streak_provider.dart';
import '../providers/big_story_provider.dart';
import '../providers/quiz_results_provider.dart';
import '../providers/story_provider.dart';
import '../widgets/story_gate.dart';
import '../widgets/story_status.dart';

class CompletionScreen extends StatelessWidget {
  const CompletionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final id = GoRouterState.of(context).pathParameters['id'] ?? '';
    return StoryGate(
      id: id,
      needsFinish: true,
      child: _CompletionPage(storyId: id),
    );
  }
}

class _CompletionPage extends ConsumerWidget {
  const _CompletionPage({required this.storyId});

  final String storyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final size = MediaQuery.sizeOf(context);
    final stats = ref.watch(statsProvider);
    final live = ref.watch(storyProvider(storyId));
    final reference = ref.watch(storyReferenceProvider(storyId));
    if (live.hasError) return StoryStatus.error(id: storyId);
    final title = live.value?.story.title;
    if (title == null || reference.isLoading) {
      return StoryStatus.loading(id: storyId);
    }
    // The finish is already saved and paid, so a reference that can't load
    // must not turn this page into an error.
    final passage = reference.value;
    final result = ref.watch(quizResultsProvider)[storyId];
    // Both loaded, or the gate would not show this page.
    final progress = ref.watch(bigStoryProvider).requireValue;
    final liveCount = ref.watch(storyCatalogProvider).requireValue.length;
    final number = live.requireValue.story.id;
    final next = progress.canOpen(number + 1, liveCount) ? number + 1 : null;
    final caughtUp =
        number == liveCount && progress.currentStory(liveCount) == null;
    final streak =
        ref.watch(streakProvider).value?.streakCount ?? stats.streakCount;

    return Scaffold(
      backgroundColor: KindlingColors.of(context).parchment,
      body: Stack(
        children: [
          // Subtle radial gold glow in the top third
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: size.height / 3,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.2),
                  radius: 0.9,
                  colors: [
                    AppColors.xpGold.withValues(alpha: 0.35),
                    KindlingColors.of(context).parchment.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
                    child: Column(
                      children: [
                        // TODO: add Lottie confetti animation
                        Container(
                          width: 96,
                          height: 96,
                          decoration: BoxDecoration(
                            color: AppColors.xpGold.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.check_circle,
                            size: 48,
                            color: AppColors.amber,
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'Story Complete!',
                          textAlign: TextAlign.center,
                          style: textTheme.displaySmall?.copyWith(
                            color: AppColors.amber,
                            fontWeight: FontWeight.bold,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          passage == null ? title : '$title · $passage',
                          textAlign: TextAlign.center,
                          style: textTheme.labelSmall?.copyWith(
                            color: KindlingColors.of(context).textSecondary,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 32),
                        if (result != null) ...[
                          _XpAwardCard(
                            perfect: result.perfect,
                            lastAward: result.lastAward,
                          ),
                          const SizedBox(height: 16),
                        ],
                        _StreakBadge(streakDays: streak),
                      ],
                    ),
                  ),
                ),
                _BottomActions(nextStory: next, caughtUp: caughtUp),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _XpAwardCard extends StatelessWidget {
  const _XpAwardCard({required this.perfect, required this.lastAward});

  final bool perfect;

  /// XP the latest finish credited. Null on records saved before that field.
  /// 0 shows the already-earned line; a retake that upgrades to perfect
  /// credits only the 25 difference, so only that is shown.
  final int? lastAward;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final award = lastAward;
    final paidNothing = award == 0;
    const storyXp = XPCalculator.storySessionXp;
    final upgradeOnly = award != null && award > 0 && award < storyXp;
    final shownXp = upgradeOnly ? award : storyXp;
    final showBonus = perfect && !upgradeOnly;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      decoration: BoxDecoration(
        color: KindlingColors.of(context).surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: KindlingColors.of(context).card),
      ),
      child: Column(
        children: [
          if (paidNothing)
            Text(
              AppStrings.retakeAlreadyEarned,
              textAlign: TextAlign.center,
              style: textTheme.titleMedium?.copyWith(
                color: KindlingColors.of(context).textPrimary,
                fontWeight: FontWeight.w600,
              ),
            )
          else ...[
            Text(
              '+$shownXp XP',
              style: textTheme.displaySmall?.copyWith(
                color: AppColors.xpGold,
                fontWeight: FontWeight.w800,
                height: 1,
              ),
            ),
            if (showBonus) ...[
              const SizedBox(height: 8),
              Text(
                AppStrings.perfectScoreBonus,
                style: textTheme.labelSmall?.copyWith(
                  color: KindlingColors.of(context).textSecondary,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _StreakBadge extends StatelessWidget {
  const _StreakBadge({required this.streakDays});

  final int streakDays;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.streakOrange.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.local_fire_department,
            color: AppColors.streakOrange,
            size: 20,
          ),
          const SizedBox(width: 8),
          Text(
            AppStrings.streakDays(streakDays),
            style: textTheme.labelLarge?.copyWith(
              color: KindlingColors.of(context).textPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomActions extends StatelessWidget {
  const _BottomActions({required this.nextStory, required this.caughtUp});

  /// The story the Next story button opens; null for no button.
  final int? nextStory;
  final bool caughtUp;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final dark = Theme.of(context).brightness == Brightness.dark;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: KindlingColors.of(context).parchment.withValues(alpha: 0.9),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (caughtUp) ...[
                Text(
                  AppStrings.caughtUp,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: KindlingColors.of(context).textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
              ],
              if (nextStory != null) ...[
                ReaderPrimaryButton(
                  label: AppStrings.nextStory,
                  icon: Icons.arrow_forward,
                  onPressed: () => context.go('/story/$nextStory'),
                ),
                const SizedBox(height: 8),
              ],
              OutlinedButton(
                onPressed: () => context.go('/home'),
                style:
                    OutlinedButton.styleFrom(
                      foregroundColor: KindlingColors.of(context).amberInk,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ).copyWith(
                      // No outline but the dark theme's keyboard focus one.
                      side: WidgetStateProperty.resolveWith(
                        (states) =>
                            dark && KindlingColors.hasKeyboardFocus(states)
                            ? KindlingColors.focusSide
                            : BorderSide.none,
                      ),
                    ),
                child: Text(
                  AppStrings.returnHome,
                  style: textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
