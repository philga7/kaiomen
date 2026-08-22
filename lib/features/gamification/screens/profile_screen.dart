import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';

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
    _Milestone(
      title: 'First Spark',
      icon: Icons.lightbulb,
      unlocked: true,
    ),
    _Milestone(
      title: '7-Day Flame',
      icon: Icons.local_fire_department,
      unlocked: true,
    ),
    _Milestone(
      title: 'Story 10',
      icon: Icons.menu_book,
      unlocked: true,
    ),
    _Milestone(
      title: 'Perfect Quiz',
      icon: Icons.verified,
      unlocked: false,
    ),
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

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.parchment,
      appBar: const _ProfileAppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
        children: const [
          _IdentityHeader(),
          SizedBox(height: 24),
          _XpCard(),
          SizedBox(height: 24),
          _ActivitySection(),
          SizedBox(height: 24),
          _MilestonesSection(),
        ],
      ),
      bottomNavigationBar: const _ProfileBottomNav(selectedIndex: 2),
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
      backgroundColor: AppColors.parchment,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      leading: const Icon(
        Icons.local_fire_department,
        color: AppColors.amber,
      ),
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
          icon: const Icon(Icons.settings, color: AppColors.amber),
          onPressed: () {
            // Settings screen (KIN-52) will wire here later.
          },
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(2),
        child: Container(height: 2, color: AppColors.cardLight),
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
                color: AppColors.cardLight,
                border: Border.all(color: AppColors.surfaceLight, width: 4),
                boxShadow: const [
                  BoxShadow(
                    color: AppColors.cardLight,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(
                Icons.person,
                size: 48,
                color: AppColors.amber,
              ),
            ),
            Positioned(
              right: -8,
              bottom: -4,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.amber,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: const [
                    BoxShadow(
                      color: AppColors.cardLight,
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
            color: AppColors.textPrimary,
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
                color: AppColors.textSecondary,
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
    final xpLabel = _ProfilePlaceholder.totalXp
        .toString()
        .replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]},',
        );

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardLight),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardLight,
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
                        color: AppColors.textSecondary,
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
                  color: AppColors.textSecondary,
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
              backgroundColor: AppColors.cardLight,
              valueColor:
                  const AlwaysStoppedAnimation<Color>(AppColors.amber),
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
                color: AppColors.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.parchment,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.cardLight),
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
                      color: AppColors.textPrimary,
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
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardLight),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardLight,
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
                        color: AppColors.textSecondary,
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
          const Divider(color: AppColors.cardLight, height: 1),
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
        foreground = AppColors.textSecondary;
        border = Border.all(color: AppColors.cardLight, width: 2);
      case _DayStatus.empty:
        background = Colors.transparent;
        foreground = AppColors.cardLight;
        border = Border.all(color: AppColors.cardLight, width: 2);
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
                ? Border.all(color: AppColors.cardLight, width: 2)
                : null,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: textTheme.labelSmall?.copyWith(
            color: AppColors.textSecondary,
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
            color: AppColors.textPrimary,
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
          color: AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.cardLight),
          boxShadow: unlocked
              ? const [
                  BoxShadow(
                    color: AppColors.cardLight,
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
                color: AppColors.parchment,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.cardLight,
                  width: 2,
                  style: unlocked ? BorderStyle.solid : BorderStyle.solid,
                ),
              ),
              child: Icon(
                milestone.icon,
                color: unlocked ? AppColors.amber : AppColors.cardLight,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              milestone.title,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: unlocked
                    ? AppColors.textPrimary
                    : AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileBottomNav extends StatelessWidget {
  const _ProfileBottomNav({required this.selectedIndex});

  final int selectedIndex;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        border: Border(
          top: BorderSide(color: AppColors.cardLight, width: 4),
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NavTab(
                label: 'Big Story',
                icon: Icons.menu_book,
                isSelected: selectedIndex == 0,
                textTheme: textTheme,
                onTap: () => context.go('/home'),
              ),
              _NavTab(
                label: 'Discipline',
                icon: Icons.local_fire_department,
                isSelected: selectedIndex == 1,
                textTheme: textTheme,
                onTap: () {
                  // Discipline chapter reader (KIN-51) wires here later.
                },
              ),
              _NavTab(
                label: 'Profile',
                icon: Icons.person,
                isSelected: selectedIndex == 2,
                textTheme: textTheme,
                onTap: () => context.go('/profile'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavTab extends StatelessWidget {
  const _NavTab({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.textTheme,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isSelected;
  final TextTheme textTheme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? AppColors.amber : AppColors.textSecondary;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: isSelected
            ? BoxDecoration(
                color: AppColors.parchment,
                borderRadius: BorderRadius.circular(8),
                border: Border(
                  bottom: BorderSide(color: AppColors.amber, width: 4),
                ),
              )
            : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 4),
            Text(
              label,
              style: textTheme.labelSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
