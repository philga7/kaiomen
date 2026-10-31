import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/kindling_colors.dart';
import '../../settings/providers/guest_storage_nudge_provider.dart';
import '../../settings/widgets/guest_storage_nudge_card.dart';

/// Placeholder values until Riverpod providers are wired in a later pass.
abstract final class _ProfilePlaceholder {
  static const String displayName = 'Alex S.';
  static const String rank = 'Sojourner';
  static const int level = 14;
  static const int totalXp = 2480;
  static const int xpToNext = 240;
  static const double levelProgress = 0.8;
  static const int streakDays = 47;

  static const List<_Milestone> milestones = [
    _Milestone(title: 'First Spark', icon: Icons.lightbulb, unlocked: true),
    _Milestone(
      title: '7-Day Flame',
      icon: Icons.local_fire_department,
      unlocked: true,
    ),
    _Milestone(title: 'Story 10', icon: Icons.menu_book, unlocked: true),
    _Milestone(title: 'Perfect Quiz', icon: Icons.verified, unlocked: false),
  ];

  /// 30-day activity grid (1-indexed day labels with status).
  static const List<_CalendarDay> calendarDays = [
    _CalendarDay(1, _DayStatus.missed),
    _CalendarDay(2, _DayStatus.read),
    _CalendarDay(3, _DayStatus.read),
    _CalendarDay(4, _DayStatus.read),
    _CalendarDay(5, _DayStatus.read),
    _CalendarDay(6, _DayStatus.sabbath),
    _CalendarDay(7, _DayStatus.read),
    _CalendarDay(8, _DayStatus.missed),
    _CalendarDay(9, _DayStatus.read),
    _CalendarDay(10, _DayStatus.read),
    _CalendarDay(11, _DayStatus.read),
    _CalendarDay(12, _DayStatus.read),
    _CalendarDay(13, _DayStatus.sabbath),
    _CalendarDay(14, _DayStatus.read),
    _CalendarDay(15, _DayStatus.missed),
    _CalendarDay(16, _DayStatus.read),
    _CalendarDay(17, _DayStatus.read),
    _CalendarDay(18, _DayStatus.read),
    _CalendarDay(19, _DayStatus.today),
    _CalendarDay(20, _DayStatus.empty),
    _CalendarDay(21, _DayStatus.empty),
    _CalendarDay(22, _DayStatus.empty),
    _CalendarDay(23, _DayStatus.empty),
    _CalendarDay(24, _DayStatus.empty),
    _CalendarDay(25, _DayStatus.empty),
    _CalendarDay(26, _DayStatus.empty),
    _CalendarDay(27, _DayStatus.empty),
    _CalendarDay(28, _DayStatus.empty),
    _CalendarDay(29, _DayStatus.empty),
    _CalendarDay(30, _DayStatus.empty),
  ];
}

enum _DayStatus { missed, read, sabbath, today, empty }

class _CalendarDay {
  const _CalendarDay(this.day, this.status);

  final int day;
  final _DayStatus status;
}

class _Milestone {
  const _Milestone({
    required this.title,
    required this.icon,
    required this.unlocked,
  });

  final String title;
  final IconData icon;
  final bool unlocked;
}

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showNudge = ref.watch(showProfileGuestNudgeProvider);

    return Scaffold(
      backgroundColor: KindlingColors.of(context).parchment,
      appBar: const _ProfileAppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
        children: [
          if (showNudge) ...[
            const GuestStorageNudgeCard(),
            const SizedBox(height: 24),
          ],
          const _IdentityHeader(),
          const SizedBox(height: 24),
          const _XpCard(),
          const SizedBox(height: 24),
          const _ActivitySection(),
          const SizedBox(height: 24),
          const _MilestonesSection(),
        ],
      ),
    );
  }
}

class _ProfileAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _ProfileAppBar();

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AppBar(
      backgroundColor: KindlingColors.of(context).parchment,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      leading: const Icon(Icons.local_fire_department, color: AppColors.amber),
      title: Text(
        'Profile',
        style: textTheme.headlineSmall?.copyWith(
          color: AppColors.amber,
          fontWeight: FontWeight.bold,
          fontStyle: FontStyle.italic,
          letterSpacing: 1,
        ),
      ),
      actions: [
        IconButton(
          tooltip: AppStrings.settingsTooltip,
          icon: const Icon(Icons.settings, color: AppColors.amber),
          onPressed: () => context.push('/profile/settings'),
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(2),
        child: Container(height: 2, color: KindlingColors.of(context).card),
      ),
    );
  }
}

class _IdentityHeader extends StatelessWidget {
  const _IdentityHeader();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: KindlingColors.of(context).card,
                border: Border.all(
                  color: KindlingColors.of(context).surface,
                  width: 4,
                ),
                boxShadow: [
                  BoxShadow(
                    color: KindlingColors.of(context).card,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(Icons.person, size: 48, color: AppColors.amber),
            ),
            Positioned(
              right: -8,
              bottom: -4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.amber,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: [
                    BoxShadow(
                      color: KindlingColors.of(context).card,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Text(
                  'Lvl ${_ProfilePlaceholder.level}',
                  style: textTheme.labelSmall?.copyWith(
                    color: AppColors.surfaceLight,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          _ProfilePlaceholder.displayName,
          style: textTheme.headlineLarge?.copyWith(
            color: KindlingColors.of(context).textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.hiking, size: 16, color: AppColors.amber),
            const SizedBox(width: 4),
            Text(
              _ProfilePlaceholder.rank,
              style: textTheme.bodyLarge?.copyWith(
                color: KindlingColors.of(context).textSecondary,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _XpCard extends StatelessWidget {
  const _XpCard();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final xpLabel = _ProfilePlaceholder.totalXp.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]},',
    );

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: KindlingColors.of(context).surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: KindlingColors.of(context).card),
        boxShadow: [
          BoxShadow(
            color: KindlingColors.of(context).card,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total Experience',
                      style: textTheme.labelSmall?.copyWith(
                        color: KindlingColors.of(context).textSecondary,
                        letterSpacing: 2,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$xpLabel XP',
                      style: textTheme.headlineLarge?.copyWith(
                        color: AppColors.xpGold,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                'Next level: ${_ProfilePlaceholder.xpToNext} XP',
                style: textTheme.labelSmall?.copyWith(
                  color: KindlingColors.of(context).textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: _ProfilePlaceholder.levelProgress,
              minHeight: 12,
              backgroundColor: KindlingColors.of(context).card,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.amber),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivitySection extends StatelessWidget {
  const _ActivitySection();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Activity',
              style: textTheme.headlineSmall?.copyWith(
                color: KindlingColors.of(context).textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: KindlingColors.of(context).parchment,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: KindlingColors.of(context).card),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.local_fire_department,
                    color: AppColors.amber,
                    size: 18,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${_ProfilePlaceholder.streakDays} Days',
                    style: textTheme.labelLarge?.copyWith(
                      color: KindlingColors.of(context).textPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const _CalendarCard(),
      ],
    );
  }
}

class _CalendarCard extends StatelessWidget {
  const _CalendarCard();

  static const _weekdayLabels = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: KindlingColors.of(context).surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: KindlingColors.of(context).card),
        boxShadow: [
          BoxShadow(
            color: KindlingColors.of(context).card,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: _weekdayLabels
                .map(
                  (label) => Expanded(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: textTheme.labelSmall?.copyWith(
                        color: KindlingColors.of(context).textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _ProfilePlaceholder.calendarDays.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
            ),
            itemBuilder: (context, index) {
              final day = _ProfilePlaceholder.calendarDays[index];
              return _CalendarDayCell(day: day);
            },
          ),
          const SizedBox(height: 16),
          Divider(color: KindlingColors.of(context).card, height: 1),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _LegendItem(
                color: AppColors.amber,
                label: 'Read',
                textTheme: textTheme,
              ),
              _LegendItem(
                color: AppColors.sabbathGold,
                label: 'Sabbath',
                textTheme: textTheme,
              ),
              _LegendItem(
                color: Colors.transparent,
                label: 'Missed',
                textTheme: textTheme,
                bordered: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CalendarDayCell extends StatelessWidget {
  const _CalendarDayCell({required this.day});

  final _CalendarDay day;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    final Color background;
    final Color foreground;
    final BoxBorder? border;

    switch (day.status) {
      case _DayStatus.read:
        background = AppColors.amber;
        foreground = AppColors.surfaceLight;
        border = null;
      case _DayStatus.sabbath:
        background = AppColors.sabbathGold;
        foreground = AppColors.textPrimary;
        border = null;
      case _DayStatus.today:
        background = Colors.transparent;
        foreground = AppColors.amber;
        border = Border.all(
          color: AppColors.amber,
          width: 2,
          strokeAlign: BorderSide.strokeAlignInside,
        );
      case _DayStatus.missed:
        background = Colors.transparent;
        foreground = KindlingColors.of(context).textSecondary;
        border = Border.all(color: KindlingColors.of(context).card, width: 2);
      case _DayStatus.empty:
        background = Colors.transparent;
        foreground = KindlingColors.of(context).card;
        border = Border.all(color: KindlingColors.of(context).card, width: 2);
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        shape: BoxShape.circle,
        border: border,
      ),
      child: Center(
        child: Text(
          '${day.day}',
          style: textTheme.labelSmall?.copyWith(
            color: foreground,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.color,
    required this.label,
    required this.textTheme,
    this.bordered = false,
  });

  final Color color;
  final String label;
  final TextTheme textTheme;
  final bool bordered;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: bordered
                ? Border.all(color: KindlingColors.of(context).card, width: 2)
                : null,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: textTheme.labelSmall?.copyWith(
            color: KindlingColors.of(context).textSecondary,
          ),
        ),
      ],
    );
  }
}

class _MilestonesSection extends StatelessWidget {
  const _MilestonesSection();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Milestones',
          style: textTheme.headlineSmall?.copyWith(
            color: KindlingColors.of(context).textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _ProfilePlaceholder.milestones.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            childAspectRatio: 1.15,
          ),
          itemBuilder: (context, index) {
            return _MilestoneCard(
              milestone: _ProfilePlaceholder.milestones[index],
            );
          },
        ),
      ],
    );
  }
}

class _MilestoneCard extends StatelessWidget {
  const _MilestoneCard({required this.milestone});

  final _Milestone milestone;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final unlocked = milestone.unlocked;

    return Opacity(
      opacity: unlocked ? 1 : 0.6,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: KindlingColors.of(context).surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: KindlingColors.of(context).card),
          boxShadow: unlocked
              ? [
                  BoxShadow(
                    color: KindlingColors.of(context).card,
                    offset: Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: KindlingColors.of(context).parchment,
                shape: BoxShape.circle,
                border: Border.all(
                  color: KindlingColors.of(context).card,
                  width: 2,
                  style: unlocked ? BorderStyle.solid : BorderStyle.solid,
                ),
              ),
              child: Icon(
                milestone.icon,
                color: unlocked
                    ? AppColors.amber
                    : KindlingColors.of(context).card,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              milestone.title,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: unlocked
                    ? KindlingColors.of(context).textPrimary
                    : KindlingColors.of(context).textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
