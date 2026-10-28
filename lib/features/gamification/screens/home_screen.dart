import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/kindling_colors.dart';
import '../../discipline/providers/discipline_provider.dart';
import '../../settings/providers/guest_storage_nudge_provider.dart';
import '../../settings/widgets/guest_storage_nudge_card.dart';

/// Placeholder values until the remaining Riverpod providers are wired.
abstract final class _HomePlaceholder {
  static const int level = 14;
  static const int streakDays = 47;
  static const String sabbathDay = 'Sunday';
  static const String rank = 'Sojourner';
  static const int xpToNext = 240;
  static const double xpProgress = 0.65;
  static const int bigStoryCurrent = 12;
  static const int bigStoryTotal = 50;
  static const double bigStoryProgress = 0.24;
  static const String disciplineDuration = '6 min';
  static const String disciplineVerse =
      '"Daughter, your faith has healed you. Go in peace and be freed from your suffering."';
}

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

class _HomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _HomeAppBar();

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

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
              'Kindling',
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
              Text(
                'Lvl ${_HomePlaceholder.level}',
                style: textTheme.labelSmall?.copyWith(
                  color: AppColors.amber,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StreakSection extends StatelessWidget {
  const _StreakSection();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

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
            Positioned(
              bottom: -4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  // Ink chip: dark label plate in both themes.
                  color: AppColors.textPrimary,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Active',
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
              Text(
                '${_HomePlaceholder.streakDays} days',
                overflow: TextOverflow.ellipsis,
                style: textTheme.headlineLarge?.copyWith(
                  color: KindlingColors.of(context).textPrimary,
                  fontWeight: FontWeight.w800,
                  height: 1,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Sabbath: ${_HomePlaceholder.sabbathDay}',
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

class _XpProgressSection extends StatelessWidget {
  const _XpProgressSection();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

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
                      child: Text(
                        _HomePlaceholder.rank,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelLarge?.copyWith(
                          color: AppColors.amber,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Next: ${_HomePlaceholder.xpToNext} XP',
                style: textTheme.labelSmall?.copyWith(
                  color: KindlingColors.of(context).textSecondary,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: _HomePlaceholder.xpProgress,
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
                Text(
                  'Story ${_HomePlaceholder.bigStoryCurrent} of ${_HomePlaceholder.bigStoryTotal}',
                  style: textTheme.bodyMedium?.copyWith(
                    color: KindlingColors.of(context).textSecondary,
                  ),
                ),
                const SizedBox(height: 20),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: _HomePlaceholder.bigStoryProgress,
                    minHeight: 10,
                    backgroundColor: KindlingColors.of(context).card,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.amber,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () => context.push(
                    '/story/${_HomePlaceholder.bigStoryCurrent}',
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.amber,
                    foregroundColor: AppColors.surfaceLight,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    'Continue',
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

String? _currentChapterPath(WidgetRef ref) {
  final chapterRef = ref.watch(disciplineCurrentChapterProvider).value;
  return chapterRef == null
      ? null
      : '/chapter/${chapterRef.book}/${chapterRef.chapter}';
}

class _DisciplineCard extends ConsumerWidget {
  const _DisciplineCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final progress = ref.watch(disciplineProvider);
    final chapterPath = _currentChapterPath(ref);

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
                        _HomePlaceholder.disciplineDuration,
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
                _HomePlaceholder.disciplineVerse,
                style: textTheme.bodyLarge?.copyWith(
                  color: KindlingColors.of(context).textSecondary,
                  fontStyle: FontStyle.italic,
                  height: 1.5,
                ),
              ),
            ),
            const SizedBox(height: 24),
            OutlinedButton(
              onPressed: chapterPath == null
                  ? null
                  : () => context.go(chapterPath),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.amber,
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
