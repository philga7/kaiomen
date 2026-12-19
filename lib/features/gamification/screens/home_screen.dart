import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/kindling_colors.dart';
import '../../big_story/data/sample_story.dart';
import '../../discipline/providers/discipline_provider.dart';
import '../../settings/providers/guest_storage_nudge_provider.dart';
import '../../settings/providers/settings_provider.dart';
import '../../settings/widgets/guest_storage_nudge_card.dart';
import '../providers/stats_provider.dart';
import '../providers/streak_provider.dart';
import '../providers/xp_provider.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showNudge = ref.watch(showHomeGuestNudgeProvider);

    return Scaffold(
      backgroundColor: KindlingColors.of(context).parchment,
      appBar: const _HomeAppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        children: [
          if (showNudge) ...[
            GuestStorageNudgeCard(
              onDismiss: () {
                ref.read(guestStorageNudgeProvider.notifier).dismissHomeNudge();
              },
            ),
            const SizedBox(height: 24),
          ],
          const _StreakSection(),
          const SizedBox(height: 24),
          const _XpProgressSection(),
          const SizedBox(height: 24),
          const _BigStoryCard(),
          const SizedBox(height: 24),
          const _DisciplineCard(),
        ],
      ),
    );
  }
}

class _HomeAppBar extends ConsumerWidget implements PreferredSizeWidget {
  const _HomeAppBar();

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final tier = ref.watch(xpProvider).tierName;

    return AppBar(
      backgroundColor: KindlingColors.of(context).parchment,
      elevation: 0,
      scrolledUnderElevation: 0,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(2),
        child: Container(height: 2, color: KindlingColors.of(context).card),
      ),
      title: Row(
        children: [
          Icon(Icons.local_fire_department, color: AppColors.amber, size: 28),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              AppStrings.appName,
              overflow: TextOverflow.ellipsis,
              style: textTheme.headlineSmall?.copyWith(
                color: AppColors.amber,
                fontWeight: FontWeight.w900,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
        ],
      ),
      actions: [
        Container(
          margin: const EdgeInsets.only(right: 16),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: KindlingColors.of(context).card,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.military_tech, color: AppColors.amber, size: 20),
              const SizedBox(width: 6),
              Semantics(
                container: true,
                label: tier,
                child: Text(
                  tier,
                  style: textTheme.labelSmall?.copyWith(
                    color: KindlingColors.of(context).amberInk,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StreakSection extends ConsumerWidget {
  const _StreakSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final stats = ref.watch(statsProvider);
    final streak =
        ref.watch(streakProvider).value?.streakCount ?? stats.streakCount;
    final sabbath = ref.watch(settingsProvider.select((s) => s.sabbathDay));

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            Icon(
              Icons.local_fire_department,
              color: AppColors.streakOrange,
              size: 48,
            ),
            if (streak > 0)
              Positioned(
                bottom: -4,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: KindlingColors.of(context).activeChip,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    AppStrings.activePill,
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.parchment,
                      fontSize: 8,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(width: 16),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                container: true,
                label: AppStrings.guestName,
                child: Text(
                  AppStrings.guestName,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(
                    color: KindlingColors.of(context).textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Semantics(
                container: true,
                label: AppStrings.streakDays(streak),
                child: Text(
                  AppStrings.streakDays(streak),
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.headlineLarge?.copyWith(
                    color: KindlingColors.of(context).textPrimary,
                    fontWeight: FontWeight.w800,
                    height: 1,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                sabbath == null
                    ? AppStrings.noRestDay
                    : AppStrings.sabbathLine(sabbath.fullName),
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelSmall?.copyWith(
                  color: KindlingColors.of(context).textSecondary,
                  letterSpacing: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _XpProgressSection extends ConsumerWidget {
  const _XpProgressSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final xp = ref.watch(xpProvider);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: KindlingColors.of(context).surface,
        borderRadius: BorderRadius.circular(12),
        border: Border(
          bottom: BorderSide(color: KindlingColors.of(context).card, width: 2),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Flexible(
                child: Row(
                  children: [
                    Text(
                      'Rank:',
                      style: textTheme.labelSmall?.copyWith(
                        color: KindlingColors.of(context).textSecondary,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Semantics(
                        container: true,
                        label: xp.tierName,
                        child: Text(
                          xp.tierName,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.labelLarge?.copyWith(
                            color: KindlingColors.of(context).amberInk,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Semantics(
                  container: true,
                  label: xp.distanceToNextLabel,
                  child: Text(
                    xp.distanceToNextLabel,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: textTheme.labelSmall?.copyWith(
                      color: KindlingColors.of(context).textSecondary,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Semantics(
              container: true,
              label: xp.totalXpLabel,
              child: Text(
                xp.totalXpLabel,
                style: textTheme.labelLarge?.copyWith(
                  color: AppColors.xpGold,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: xp.progressToNextLevel,
              minHeight: 8,
              backgroundColor: KindlingColors.of(context).card,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.xpGold),
            ),
          ),
        ],
      ),
    );
  }
}

/// The bar stays at 0 until Big Story progress is saved.
const _bigStoryProgress = 0.0;

String _bigStoryActionLabel(double progress) =>
    progress > 0 ? AppStrings.continueLabel : AppStrings.startLabel;

class _BigStoryCard extends StatelessWidget {
  const _BigStoryCard();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      color: KindlingColors.of(context).surface,
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: KindlingColors.of(context).card, width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 176,
            child: Stack(
              fit: StackFit.expand,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        AppColors.amberLight.withValues(alpha: 0.4),
                        AppColors.amber.withValues(alpha: 0.8),
                      ],
                    ),
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        AppColors.textPrimary.withValues(alpha: 0.6),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  bottom: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.amber,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'Chronological',
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.surfaceLight,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'The Big Story',
                  style: textTheme.headlineSmall?.copyWith(
                    color: KindlingColors.of(context).textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Semantics(
                  container: true,
                  label: sampleStory.title,
                  child: Text(
                    sampleStory.title,
                    style: textTheme.titleMedium?.copyWith(
                      color: KindlingColors.of(context).textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Semantics(
                  container: true,
                  label: AppStrings.storyPosition(
                    sampleStory.number,
                    sampleStory.total,
                  ),
                  child: Text(
                    AppStrings.storyPosition(
                      sampleStory.number,
                      sampleStory.total,
                    ),
                    style: textTheme.bodyMedium?.copyWith(
                      color: KindlingColors.of(context).textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: _bigStoryProgress,
                    minHeight: 10,
                    backgroundColor: KindlingColors.of(context).card,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.amber,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () => context.push('/story/${sampleStory.id}'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.amber,
                    foregroundColor: AppColors.surfaceLight,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    _bigStoryActionLabel(_bigStoryProgress),
                    style: textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DisciplineCard extends ConsumerWidget {
  const _DisciplineCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final progress = ref.watch(disciplineProvider);
    final teaser = ref.watch(disciplineChapterTeaserProvider).asData?.value;

    return Card(
      color: KindlingColors.of(context).surface,
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: KindlingColors.of(context).card, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.auto_stories,
                            color: AppColors.streakOrange,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              'The Discipline',
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.headlineSmall?.copyWith(
                                color: KindlingColors.of(context).textPrimary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${progress.currentBook} ${progress.currentChapter}',
                        style: textTheme.headlineMedium?.copyWith(
                          color: AppColors.amber,
                          fontWeight: FontWeight.bold,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: KindlingColors.of(context).parchment,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: KindlingColors.of(context).card),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.schedule,
                        size: 14,
                        color: KindlingColors.of(context).textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        AppStrings.disciplineDuration,
                        style: textTheme.labelSmall?.copyWith(
                          color: KindlingColors.of(context).textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: KindlingColors.of(context).parchment,
                borderRadius: BorderRadius.circular(8),
                border: const Border(
                  left: BorderSide(color: AppColors.amber, width: 4),
                ),
              ),
              child: Text(
                teaser ?? '',
                style: textTheme.bodyLarge?.copyWith(
                  color: KindlingColors.of(context).textSecondary,
                  fontStyle: FontStyle.italic,
                  height: 1.5,
                ),
              ),
            ),
            const SizedBox(height: 24),
            OutlinedButton(
              onPressed: () => context.go(
                disciplineChapterPath(
                  progress,
                  ref.read(disciplineCurrentChapterProvider).asData?.value,
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: KindlingColors.of(context).amberInk,
                side: const BorderSide(color: AppColors.amber, width: 2),
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'Begin Reading',
                style: textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
