import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/kindling_colors.dart';
import '../../settings/providers/guest_storage_nudge_provider.dart';
import '../../settings/widgets/guest_storage_nudge_card.dart';
import '../providers/stats_provider.dart';
import '../providers/streak_provider.dart';
import '../providers/xp_provider.dart';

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

class _IdentityHeader extends ConsumerWidget {
  const _IdentityHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final tier = ref.watch(xpProvider).tierName;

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
                child: Semantics(
                  container: true,
                  label: tier,
                  child: Text(
                    tier,
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.surfaceLight,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Semantics(
          container: true,
          label: AppStrings.guestName,
          child: Text(
            AppStrings.guestName,
            style: textTheme.headlineLarge?.copyWith(
              color: KindlingColors.of(context).textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.hiking, size: 16, color: AppColors.amber),
            const SizedBox(width: 4),
            Semantics(
              container: true,
              label: tier,
              child: Text(
                tier,
                style: textTheme.bodyLarge?.copyWith(
                  color: KindlingColors.of(context).textSecondary,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _XpCard extends ConsumerWidget {
  const _XpCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final xp = ref.watch(xpProvider);
    final dark = Theme.of(context).brightness == Brightness.dark;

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
                    Semantics(
                      container: true,
                      label: xp.totalXpLabel,
                      child: Text(
                        xp.totalXpLabel,
                        style: textTheme.headlineLarge?.copyWith(
                          color: AppColors.xpGold,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Semantics(
                container: true,
                label: xp.distanceToNextLabel,
                child: Text(
                  xp.distanceToNextLabel,
                  style: textTheme.labelSmall?.copyWith(
                    color: KindlingColors.of(context).textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: xp.progressToNextLevel,
              minHeight: 12,
              backgroundColor: KindlingColors.of(
                context,
              ).control(light: KindlingColors.of(context).card),
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.amber),
              // Dark parts the fill from the track. Only the 2024 bar draws a
              // gap; its stop dot and rounded ends stay off.
              // ignore: deprecated_member_use
              year2023: dark ? false : null,
              trackGap: dark ? 2 : null,
              stopIndicatorRadius: dark ? 0 : null,
              borderRadius: dark ? BorderRadius.zero : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivitySection extends ConsumerWidget {
  const _ActivitySection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final stats = ref.watch(statsProvider);
    final streak =
        ref.watch(streakProvider).value?.streakCount ?? stats.streakCount;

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
                  Semantics(
                    container: true,
                    label: AppStrings.streakDaysTitle(streak),
                    child: Text(
                      AppStrings.streakDaysTitle(streak),
                      style: textTheme.labelLarge?.copyWith(
                        color: KindlingColors.of(context).textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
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

class _CalendarCard extends ConsumerWidget {
  const _CalendarCard();

  static const _weekdayLabels = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final now = ref.watch(streakClockProvider)();
    final lastRead = ref.watch(statsProvider).lastReadDate;
    final first = DateTime(now.year, now.month);
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final leading = first.weekday % 7;
    final cellCount = leading + daysInMonth;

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
            itemCount: cellCount,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
            ),
            itemBuilder: (context, index) {
              if (index < leading) return const SizedBox.shrink();
              final day = index - leading + 1;
              final read = _isStoredReadDay(
                lastRead,
                DateTime(now.year, now.month, day),
              );
              return _CalendarDayCell(day: day, read: read);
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
  const _CalendarDayCell({required this.day, required this.read});

  final int day;
  final bool read;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final background = read ? AppColors.amber : Colors.transparent;
    final foreground = read
        ? AppColors.surfaceLight
        : Theme.of(context).brightness == Brightness.dark
        ? KindlingColors.of(context).textSecondary
        : KindlingColors.of(context).card;
    final border = read
        ? null
        : Border.all(
            color: KindlingColors.of(
              context,
            ).control(light: KindlingColors.of(context).card),
            width: 2,
          );

    return Semantics(
      label: read ? 'Read day $day' : 'Open day $day',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: background,
          shape: BoxShape.circle,
          border: border,
        ),
        child: Center(
          child: Text(
            '$day',
            style: textTheme.labelSmall?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

bool _isStoredReadDay(String? lastReadDate, DateTime day) {
  if (lastReadDate == null || lastReadDate.isEmpty) return false;
  final parts = lastReadDate.split('-');
  if (parts.length < 3) return false;
  final year = int.tryParse(parts[0]);
  final month = int.tryParse(parts[1]);
  final date = int.tryParse(parts[2]);
  return year == day.year && month == day.month && date == day.day;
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
                ? Border.all(
                    color: KindlingColors.of(
                      context,
                    ).control(light: KindlingColors.of(context).card),
                    width: 2,
                  )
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
