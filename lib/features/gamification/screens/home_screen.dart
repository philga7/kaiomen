import 'package:flutter/material.dart' hide DateUtils;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/models/sabbath_day.dart';
import '../../../core/models/xp_level.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/kindling_colors.dart';
import '../../../core/theme/ledger_text.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/ledger/hairline_progress.dart';
import '../../../core/widgets/ledger/label_chip.dart';
import '../../../core/widgets/ledger/ledger_panel.dart';
import '../../../core/widgets/ledger/ledger_row.dart';
import '../../../core/widgets/ledger/ledger_text_helpers.dart';
import '../../big_story/providers/big_story_provider.dart';
import '../../big_story/providers/story_provider.dart';
import '../../discipline/providers/discipline_provider.dart';
import '../../ledger/models/ledger_entry.dart';
import '../../ledger/providers/ledger_provider.dart';
import '../../settings/providers/guest_storage_nudge_provider.dart';
import '../../settings/providers/privacy_change_provider.dart';
import '../../settings/providers/settings_provider.dart';
import '../../settings/widgets/guest_storage_nudge_card.dart';
import '../../settings/widgets/privacy_change_card.dart';
import '../providers/milestone_card_provider.dart';
import '../providers/rest_message_provider.dart';
import '../providers/save_progress_offer_provider.dart';
import '../providers/stats_provider.dart';
import '../providers/streak_provider.dart';
import '../providers/xp_provider.dart';
import '../widgets/milestone_card.dart';
import '../widgets/rest_message_card.dart';

/// Home in the Ledger look (KIN-173): a mono status line, then the TODAY,
/// STREAK and YOUR LEDGER panels. Everything reads Hive-backed providers.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  static const todayPanelKey = Key('home-today-panel');
  static const streakPanelKey = Key('home-streak-panel');
  static const ledgerPanelKey = Key('home-ledger-panel');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final milestone = ref.watch(milestoneCardProvider);
    final offersToSave = ref.watch(saveProgressOfferProvider);
    final showPrivacyChange = ref.watch(showPrivacyChangeProvider);
    final showRestMessage = ref.watch(showRestMessageProvider);
    final showNudge = ref.watch(showHomeGuestNudgeProvider);

    return Scaffold(
      backgroundColor: KindlingColors.of(context).parchment,
      appBar: const _HomeAppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
        children: [
          const _StatusLine(),
          if (milestone != null) ...[
            MilestoneCard(
              days: milestone,
              onDismiss: () =>
                  ref.read(milestoneCardProvider.notifier).dismiss(),
              onSave: offersToSave ? () => context.push('/sign-in') : null,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (showPrivacyChange) ...[
            const PrivacyChangeCard(),
            const SizedBox(height: AppSpacing.md),
          ],
          if (showRestMessage) ...[
            RestMessageCard(
              onDismiss: () => ref.read(restMessageProvider.notifier).dismiss(),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (showNudge) ...[
            GuestStorageNudgeCard(
              onDismiss: () {
                ref.read(guestStorageNudgeProvider.notifier).dismissHomeNudge();
              },
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          const _TodayPanel(),
          const SizedBox(height: AppSpacing.md),
          const _StreakPanel(),
          const SizedBox(height: AppSpacing.md),
          const _LedgerPanel(),
        ],
      ),
    );
  }
}

/// Days the reader read: every logged reading plus the stored last read
/// date, as `YYYY-MM-DD`. Rest days are not reads.
Set<String> _readDays(LedgerLog log, String? lastReadDate) => {
  for (final entry in log.entries)
    if (entry.kind != LedgerEntryKind.restDay) entry.date,
  ?lastReadDate,
};

final _dayMonth = DateFormat('EEE MMM d', 'en_US');

/// Its own semantics node, so screen readers (and the web smoke) get each
/// line on its own instead of one merged label for the whole screen.
Widget _node(Widget child) => Semantics(container: true, child: child);

class _HomeAppBar extends ConsumerWidget implements PreferredSizeWidget {
  const _HomeAppBar();

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = KindlingColors.of(context);
    final tier = ref.watch(xpProvider).tierName;

    return AppBar(
      backgroundColor: colors.parchment,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleSpacing: AppSpacing.lg + AppSpacing.xs,
      title: Row(
        children: [
          const Icon(
            Icons.local_fire_department,
            color: AppColors.amber,
            size: 22,
          ),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Text(
              AppStrings.appName,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontSize: 22,
                height: 28 / 22,
                fontWeight: FontWeight.w600,
                fontStyle: FontStyle.italic,
                color: colors.amberInk,
              ),
            ),
          ),
        ],
      ),
      actions: [
        Padding(
          padding: const EdgeInsetsDirectional.only(
            end: AppSpacing.lg + AppSpacing.xs,
          ),
          child: LabelChip(tier, variant: LabelChipVariant.accent),
        ),
      ],
    );
  }
}

/// "FRI DEC 18 · DAY 4 · REST DAY SUN" in mono under the app bar.
class _StatusLine extends ConsumerWidget {
  const _StatusLine();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(statsProvider);
    final streak =
        ref.watch(streakProvider).value?.streakCount ?? stats.streakCount;
    final sabbath = ref.watch(settingsProvider.select((s) => s.sabbathDay));
    final now = ref.watch(streakClockProvider)();

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xs,
        0,
        AppSpacing.xs,
        AppSpacing.md + 2,
      ),
      child: _node(
        MetaText(
          AppStrings.homeStatusLine(
            date: _dayMonth.format(now).toUpperCase(),
            day: streak,
            restDay: sabbath?.label.toUpperCase(),
          ),
        ),
      ),
    );
  }
}

/// Edge-to-edge panel heading: a kicker and an optional trailing action.
class _PanelHeading extends StatelessWidget {
  const _PanelHeading(this.kicker, {this.action});

  final String kicker;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        AppSpacing.md + 2,
        action == null ? AppSpacing.md : AppSpacing.xs,
        action == null ? AppSpacing.md + 2 : AppSpacing.xs,
        action == null ? AppSpacing.sm + 2 : AppSpacing.xs,
      ),
      child: Row(
        children: [
          Expanded(child: _node(Kicker(kicker))),
          ?action,
        ],
      ),
    );
  }
}

ButtonStyle _actionShape(ButtonStyle style) => style.copyWith(
  minimumSize: const WidgetStatePropertyAll(Size(64, 44)),
  padding: const WidgetStatePropertyAll(
    EdgeInsets.symmetric(horizontal: AppSpacing.lg),
  ),
  shape: WidgetStatePropertyAll(
    RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.control),
    ),
  ),
);

ButtonStyle _outlinedAction(BuildContext context) {
  final colors = KindlingColors.of(context);
  return _actionShape(
    OutlinedButton.styleFrom(
      foregroundColor: colors.textPrimary,
      textStyle: _buttonText(context),
    ).copyWith(side: colors.outlinedSide(light: colors.ruleStrong)),
  );
}

TextStyle? _lora(BuildContext context, double size, double lineHeight) =>
    Theme.of(context).textTheme.headlineSmall?.copyWith(
      fontSize: size,
      height: lineHeight / size,
      fontWeight: FontWeight.w600,
      color: KindlingColors.of(context).textPrimary,
    );

TextStyle _buttonText(BuildContext context) => LedgerText.of(
  context,
).meta.copyWith(fontSize: 13, fontWeight: FontWeight.w500);

/// The current Big Story, or once every live one is finished, the last one.
/// Only the label shows until the story list and saved progress have loaded.
class _StoryRow extends ConsumerWidget {
  const _StoryRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = KindlingColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final catalog = ref.watch(storyCatalogProvider);
    final progress = ref.watch(bigStoryProvider);
    final stories = catalog.value;
    final saved = progress.value;
    final failed =
        catalog.hasError || progress.hasError || (stories?.isEmpty ?? false);
    final small = textTheme.bodyMedium?.copyWith(
      fontSize: 13,
      height: 19 / 13,
      color: colors.textSecondary,
    );
    const label = LabelChip(
      AppStrings.navBigStory,
      variant: LabelChipVariant.accent,
    );

    if (failed || stories == null || saved == null) {
      return LedgerRow(
        highlighted: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _node(label),
            if (failed) ...[
              const SizedBox(height: AppSpacing.sm),
              _node(Text(AppStrings.storyLoadError, style: small)),
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton(
                onPressed: () {
                  ref.invalidate(storyCatalogProvider);
                  ref.invalidate(bigStoryProvider);
                },
                style: _outlinedAction(context),
                child: const Text(AppStrings.tryAgain),
              ),
            ],
          ],
        ),
      );
    }

    final current = saved.currentStory(stories.length);
    final number = current ?? stories.length;
    final story = stories[number - 1];

    return LedgerRow(
      highlighted: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _node(label),
              _node(
                MetaText(
                  AppStrings.homeStoryMeta(
                    number,
                    stories.length,
                    story.minutes,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          _node(Text(story.title, style: _lora(context, 19, 25))),
          _node(
            Text(
              current == null
                  ? AppStrings.caughtUp
                  : AppStrings.storyPart(story.part),
              style: small,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          // Under the title, so a long one or large text gets the full width.
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilledButton(
                onPressed: () => context.push('/story/$number'),
                style: _actionShape(
                  FilledButton.styleFrom(
                    backgroundColor: AppColors.amber,
                    // Dark ink on amber in both themes: white is 3.1:1.
                    foregroundColor: AppColors.textPrimary,
                    textStyle: _buttonText(context),
                  ),
                ),
                child: Text(
                  current == null
                      ? AppStrings.homeReadAgain
                      : saved.completedStories.isEmpty
                      ? AppStrings.startLabel
                      : AppStrings.continueLabel,
                ),
              ),
              TextButton(
                onPressed: () => context.push('/stories'),
                style: TextButton.styleFrom(
                  foregroundColor: colors.amberInk,
                  minimumSize: const Size(48, 44),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm + 2,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.control),
                  ),
                ),
                child: Semantics(
                  label: AppStrings.allStories,
                  excludeSemantics: true,
                  child: MetaText(
                    AppStrings.homeAllStories,
                    color: colors.amberInk,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TodayPanel extends ConsumerWidget {
  const _TodayPanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(disciplineProvider);
    final minutes = ref.watch(disciplineChapterMinutesProvider).asData?.value;

    return LedgerPanel(
      key: HomeScreen.todayPanelKey,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _PanelHeading(AppStrings.homeToday),
          const _StoryRow(),
          LedgerRow(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _node(const LabelChip(AppStrings.navDiscipline)),
                          if (minutes != null)
                            _node(MetaText(AppStrings.homeMinutes(minutes))),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs + 2),
                      _node(
                        Text(
                          '${progress.currentBook} ${progress.currentChapter}',
                          style: _lora(context, 17, 23),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                OutlinedButton(
                  onPressed: () => context.go(
                    disciplineChapterPath(
                      progress,
                      ref.read(disciplineCurrentChapterProvider).asData?.value,
                    ),
                  ),
                  style: _outlinedAction(context),
                  child: const Text(AppStrings.homeRead),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StreakPanel extends ConsumerWidget {
  const _StreakPanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = KindlingColors.of(context);
    final stats = ref.watch(statsProvider);
    final snapshot = ref.watch(streakProvider).value;
    final streak = snapshot?.streakCount ?? stats.streakCount;
    final best = snapshot?.longestStreak ?? stats.longestStreak;
    final xp = ref.watch(xpProvider);
    final next = xp.nextLevel;

    return LedgerPanel(
      key: HomeScreen.streakPanelKey,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md + 2,
        AppSpacing.md,
        AppSpacing.md + 2,
        AppSpacing.md + 2,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: _node(const Kicker(AppStrings.homeStreak))),
              if (best > 0) _node(MetaText(AppStrings.homeBest(best))),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          _node(
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  '$streak',
                  style: LedgerText.of(context).meta.copyWith(
                    fontSize: 34,
                    height: 40 / 34,
                    fontWeight: FontWeight.w500,
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Flexible(
                  child: Text(
                    AppStrings.homeDaysInARow(streak),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm + 2),
          const _WeekStrip(),
          const SizedBox(height: AppSpacing.md),
          ColoredBox(color: colors.rule, child: const SizedBox(height: 1)),
          const SizedBox(height: AppSpacing.sm + 2),
          // Side by side, the second from the middle, or stacked when they
          // don't fit (KIN-208).
          LayoutBuilder(
            builder: (context, constraints) => Wrap(
              spacing: AppSpacing.sm,
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(
                    minWidth: (constraints.maxWidth - AppSpacing.sm) / 2,
                  ),
                  child: _node(
                    MetaText(
                      AppStrings.homeXpLine(xp.totalXpLabel, xp.tierName),
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                if (next != null)
                  _node(
                    MetaText(
                      AppStrings.homeXpToNext(
                        xp.xpToNextLevel,
                        next.displayName,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs + 2),
          _node(
            HairlineProgress(
              value: xp.progressToNextLevel,
              tone: HairlineTone.gold,
              thickness: 4,
            ),
          ),
        ],
      ),
    );
  }
}

/// Sun to Sat: amber squares for days read, a dashed outline for today, and
/// an outlined REST cell on the Sabbath day.
class _WeekStrip extends ConsumerWidget {
  const _WeekStrip();

  static const double _cell = 30;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Rebuild at the day rollover with the streak.
    ref.watch(streakProvider);
    final colors = KindlingColors.of(context);
    final now = ref.watch(streakClockProvider)();
    final today = DateUtils.calendarDay(now);
    final sunday = DateTime(
      today.year,
      today.month,
      today.day - today.weekday % 7,
    );
    final sabbath = ref.watch(settingsProvider.select((s) => s.sabbathDay));
    final read = _readDays(
      ref.watch(ledgerProvider),
      ref.watch(statsProvider.select((s) => s.lastReadDate)),
    );
    final meta = LedgerText.of(context).meta;

    return Row(
      children: [
        for (var i = 0; i < 7; i++)
          Expanded(
            child: Builder(
              builder: (context) {
                final day = SabbathDay.values[i];
                final date = DateTime(
                  sunday.year,
                  sunday.month,
                  sunday.day + i,
                );
                final isRead = read.contains(DateUtils.isoDay(date));
                final isToday = date == today;
                final isRest = day == sabbath && !isRead;

                final Widget cell;
                if (isRead) {
                  cell = const DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.amber,
                      borderRadius: BorderRadius.all(
                        Radius.circular(AppRadius.control),
                      ),
                    ),
                  );
                } else if (isRest) {
                  // One line, shrunk to the cell when the text is large.
                  final rest = Padding(
                    padding: const EdgeInsets.all(2),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        AppStrings.homeRestCell,
                        style: meta.copyWith(
                          fontSize: 9,
                          height: 1,
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                  );
                  cell = isToday
                      ? CustomPaint(
                          painter: const _DashedOutlinePainter(
                            color: AppColors.amber,
                          ),
                          child: rest,
                        )
                      : DecoratedBox(
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: colors.control(light: colors.ruleStrong),
                            ),
                            borderRadius: BorderRadius.circular(
                              AppRadius.control,
                            ),
                          ),
                          child: rest,
                        );
                } else if (isToday) {
                  cell = const CustomPaint(
                    painter: _DashedOutlinePainter(color: AppColors.amber),
                  );
                } else {
                  cell = DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: colors.control(light: colors.rule),
                      ),
                      borderRadius: BorderRadius.circular(AppRadius.control),
                    ),
                  );
                }

                return Semantics(
                  container: true,
                  excludeSemantics: true,
                  label: AppStrings.homeWeekCell(
                    day.fullName,
                    rest: day == sabbath && !isRead,
                    read: isRead,
                    today: isToday,
                  ),
                  child: Column(
                    children: [
                      Text(
                        day.shortLabel,
                        style: meta.copyWith(
                          fontSize: 11,
                          color: colors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs + 2),
                      SizedBox.square(dimension: _cell, child: cell),
                    ],
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _DashedOutlinePainter extends CustomPainter {
  const _DashedOutlinePainter({required this.color});

  final Color color;

  static const double _stroke = 1.5;
  static const double _dash = 3;
  static const double _gap = 2.5;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(_stroke / 2);
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(AppRadius.control)),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + _dash), paint);
        distance += _dash + _gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedOutlinePainter oldDelegate) =>
      oldDelegate.color != color;
}

class _LedgerPanel extends ConsumerWidget {
  const _LedgerPanel();

  static const _count = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = KindlingColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final recent = ref.watch(ledgerProvider).recent(_count);

    return LedgerPanel(
      key: HomeScreen.ledgerPanelKey,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _PanelHeading(
            AppStrings.homeYourLedger,
            action: Semantics(
              link: true,
              label: AppStrings.homeLedgerAllLabel,
              excludeSemantics: true,
              child: TextButton(
                onPressed: () => context.go('/profile'),
                style: TextButton.styleFrom(
                  foregroundColor: colors.amberInk,
                  minimumSize: const Size(48, 44),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm + 2,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.control),
                  ),
                ),
                child: MetaText(
                  AppStrings.homeLedgerAll,
                  color: colors.amberInk,
                ),
              ),
            ),
          ),
          if (recent.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md + 2,
                0,
                AppSpacing.md + 2,
                AppSpacing.md + 2,
              ),
              child: _node(
                Text(
                  AppStrings.homeLedgerEmpty,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
            )
          else
            for (final entry in recent)
              _node(
                LedgerRow(
                  leading: _dayMonth.format(DateTime.parse(entry.date)),
                  leadingWidth: 84,
                  figure: entry.xp == null
                      ? null
                      : AppStrings.homeLedgerXp(entry.xp!),
                  figureColor: colors.amberInk,
                  child: Text(
                    AppStrings.homeLedgerTitle(entry.title, entry.detail),
                    style: textTheme.bodyMedium?.copyWith(
                      fontSize: 14,
                      height: 20 / 14,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
