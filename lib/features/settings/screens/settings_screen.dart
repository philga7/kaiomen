import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/models/sabbath_day.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/kindling_colors.dart';
import '../../../core/widgets/focus_ring.dart';
import '../../auth/providers/account_status_provider.dart';
import '../models/user_settings.dart';
import '../providers/settings_provider.dart';
import '../widgets/account_card.dart';
import '../widgets/privacy_settings_card.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: KindlingColors.of(context).parchment,
      appBar: AppBar(
        backgroundColor: KindlingColors.of(context).parchment,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          tooltip: AppStrings.backTooltip,
          icon: const Icon(Icons.arrow_back, color: AppColors.amber),
          onPressed: () => Navigator.maybePop(context),
        ),
        centerTitle: true,
        title: Text(
          'Settings',
          style: textTheme.headlineSmall?.copyWith(
            color: AppColors.amber,
            fontWeight: FontWeight.bold,
            fontStyle: FontStyle.italic,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 48),
        children: [
          if (ref.watch(accountStatusProvider) case final account?) ...[
            _SettingsSection(
              title: AppStrings.accountHeading,
              child: AccountCard(account),
            ),
            const SizedBox(height: 32),
          ],
          _SettingsSection(
            title: 'Your Rhythm',
            child: _RhythmCard(
              sabbathDay: settings.sabbathDay,
              notificationTime: settings.notificationTime,
              onSabbathDaySelected: ref
                  .read(settingsProvider.notifier)
                  .setSabbathDay,
              onNotificationTimeTap: () async {
                final picked = await showTimePicker(
                  context: context,
                  initialTime: settings.notificationTime,
                  builder: (_, dialog) => FocusRingLayer(child: dialog!),
                );
                if (picked != null) {
                  ref
                      .read(settingsProvider.notifier)
                      .setNotificationTime(picked);
                }
              },
            ),
          ),
          const SizedBox(height: 32),
          _SettingsSection(
            title: 'Appearance',
            child: _ThemeSelector(
              themeMode: settings.themeMode,
              onThemeModeSelected: ref
                  .read(settingsProvider.notifier)
                  .setThemeMode,
            ),
          ),
          const SizedBox(height: 32),
          _SettingsSection(
            title: 'Reading Plan',
            child: Column(
              children: [
                _ReadingPlanCard(
                  title: 'The Big Story',
                  subtitle: '50 curated stories at your pace',
                  icon: Icons.menu_book,
                  isSelected: settings.readingPlan == ReadingPlan.bigStory,
                  onTap: () => ref
                      .read(settingsProvider.notifier)
                      .setReadingPlan(ReadingPlan.bigStory),
                ),
                const SizedBox(height: 12),
                _ReadingPlanCard(
                  title: 'The Discipline',
                  subtitle: 'One chapter a day, Bible in order',
                  icon: Icons.local_fire_department,
                  isSelected: settings.readingPlan == ReadingPlan.discipline,
                  onTap: () => ref
                      .read(settingsProvider.notifier)
                      .setReadingPlan(ReadingPlan.discipline),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          const PrivacySettingsCard(),
          const SizedBox(height: 32),
          Text(
            'Settings sync when you\'re signed in.',
            textAlign: TextAlign.center,
            style: textTheme.labelSmall?.copyWith(
              color: KindlingColors.of(context).textSecondary,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title.toUpperCase(),
          style: textTheme.labelSmall?.copyWith(
            color: KindlingColors.of(context).textSecondary,
            letterSpacing: 1.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 16),
        child,
      ],
    );
  }
}

class _RhythmCard extends StatelessWidget {
  const _RhythmCard({
    required this.sabbathDay,
    required this.notificationTime,
    required this.onSabbathDaySelected,
    required this.onNotificationTimeTap,
  });

  final SabbathDay? sabbathDay;
  final TimeOfDay notificationTime;
  final ValueChanged<SabbathDay?> onSabbathDaySelected;
  final VoidCallback onNotificationTimeTap;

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
            color: KindlingColors.of(
              context,
            ).textSecondary.withValues(alpha: 0.10),
            offset: Offset(0, 4),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Sabbath day',
                style: textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: KindlingColors.of(context).textPrimary,
                ),
              ),
              Text(
                'Rest is vital',
                style: textTheme.labelSmall?.copyWith(
                  color: KindlingColors.of(context).textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: SabbathDay.values.map((day) {
              final isSelected = day == sabbathDay;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: day != SabbathDay.saturday ? 8 : 0,
                  ),
                  child: _SabbathDayChip(
                    label: day.shortLabel,
                    isSelected: isSelected,
                    onTap: () => onSabbathDaySelected(day),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _SabbathDayChip(
                  label: AppStrings.noRestDay,
                  isSelected: sabbathDay == null,
                  onTap: () => onSabbathDaySelected(null),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Divider(color: KindlingColors.of(context).card, height: 1),
          const SizedBox(height: 16),
          Row(
            children: [
              Icon(
                Icons.schedule,
                color: KindlingColors.of(context).textSecondary,
                size: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Daily reminder',
                  style: textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: KindlingColors.of(context).textPrimary,
                  ),
                ),
              ),
              _TimePickerButton(
                label: _formatTime(notificationTime),
                onTap: onNotificationTimeTap,
              ),
            ],
          ),
        ],
      ),
    );
  }

  static String _formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }
}

class _SabbathDayChip extends StatelessWidget {
  const _SabbathDayChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return FocusRing(
      borderRadius: BorderRadius.circular(8),
      outside: true,
      child: Material(
        color: isSelected
            ? AppColors.amber
            : KindlingColors.of(context).surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(
            color: isSelected
                ? AppColors.amber
                : KindlingColors.of(
                    context,
                  ).control(light: KindlingColors.of(context).card),
          ),
        ),
        elevation: isSelected ? 0 : 0,
        shadowColor: KindlingColors.of(
          context,
        ).textSecondary.withValues(alpha: 0.10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: isSelected
                ? null
                : BoxDecoration(
                    boxShadow: [
                      BoxShadow(
                        color: KindlingColors.of(
                          context,
                        ).textSecondary.withValues(alpha: 0.10),
                        offset: Offset(0, 4),
                        blurRadius: 0,
                      ),
                    ],
                  ),
            alignment: Alignment.center,
            child: Text(
              label,
              style: textTheme.labelSmall?.copyWith(
                color: isSelected
                    ? AppColors.surfaceLight
                    : KindlingColors.of(context).textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TimePickerButton extends StatelessWidget {
  const _TimePickerButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return FocusRing(
      borderRadius: BorderRadius.circular(8),
      outside: true,
      child: Material(
        color: KindlingColors.of(context).card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(
            color: KindlingColors.of(
              context,
            ).control(light: KindlingColors.of(context).card),
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: KindlingColors.of(
                    context,
                  ).textSecondary.withValues(alpha: 0.10),
                  offset: Offset(0, 4),
                  blurRadius: 0,
                ),
              ],
            ),
            child: Text(
              label,
              style: textTheme.labelLarge?.copyWith(
                color: KindlingColors.of(context).amberInk,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ThemeSelector extends StatelessWidget {
  const _ThemeSelector({
    required this.themeMode,
    required this.onThemeModeSelected,
  });

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: KindlingColors.of(context).surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: KindlingColors.of(context).card),
        boxShadow: [
          BoxShadow(
            color: KindlingColors.of(
              context,
            ).textSecondary.withValues(alpha: 0.10),
            offset: Offset(0, 4),
            blurRadius: 0,
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _ThemeOption(
              label: 'Light',
              icon: Icons.light_mode,
              isSelected: themeMode == ThemeMode.light,
              onTap: () => onThemeModeSelected(ThemeMode.light),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _ThemeOption(
              label: 'Dark',
              icon: Icons.dark_mode,
              isSelected: themeMode == ThemeMode.dark,
              isDarkStyle: true,
              onTap: () => onThemeModeSelected(ThemeMode.dark),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _ThemeOption(
              label: 'System',
              icon: Icons.settings_suggest,
              isSelected: themeMode == ThemeMode.system,
              isSplitStyle: true,
              onTap: () => onThemeModeSelected(ThemeMode.system),
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
    this.isDarkStyle = false,
    this.isSplitStyle = false,
  });

  final String label;
  final IconData icon;
  final bool isSelected;
  final bool isDarkStyle;

  /// Unselected, the left half is painted as the Light tile and the right half
  /// as the Dark one.
  final bool isSplitStyle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final split = isSplitStyle && !isSelected;
    final background = isSelected
        ? AppColors.amber
        : isDarkStyle
        ? AppColors.parchmentDark
        : AppColors.parchment;
    final foreground = isSelected
        ? AppColors.surfaceLight
        : isDarkStyle
        ? AppColors.surfaceLight
        : AppColors.textSecondary;

    Widget content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: foreground, size: 22),
        const SizedBox(height: 8),
        Text(
          label,
          style: textTheme.bodyMedium?.copyWith(
            color: foreground,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
    if (split) {
      // The mask swaps the light colors for the Dark tile's on the right.
      content = ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (bounds) =>
            _halves(foreground, AppColors.surfaceLight).createShader(bounds),
        child: content,
      );
    }
    Widget tile = Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: isSelected
          ? null
          : BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: KindlingColors.of(
                    context,
                  ).textSecondary.withValues(alpha: 0.10),
                  offset: Offset(0, 4),
                  blurRadius: 0,
                ),
              ],
            ),
      child: content,
    );
    if (split) {
      // Ink paints on the Material, so hover and splash still show over it.
      tile = Ink(
        decoration: BoxDecoration(
          gradient: _halves(background, AppColors.parchmentDark),
          borderRadius: BorderRadius.circular(8),
        ),
        child: tile,
      );
    }

    return FocusRing(
      borderRadius: BorderRadius.circular(8),
      outside: true,
      child: Material(
        color: background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(
            color: isSelected
                ? AppColors.amber
                : KindlingColors.of(
                    context,
                  ).control(light: KindlingColors.of(context).card),
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: tile,
        ),
      ),
    );
  }

  /// [left] up to the middle, then [right].
  static LinearGradient _halves(Color left, Color right) => LinearGradient(
    colors: [left, left, right, right],
    stops: const [0, 0.5, 0.5, 1],
  );
}

class _ReadingPlanCard extends StatelessWidget {
  const _ReadingPlanCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return FocusRing(
      borderRadius: BorderRadius.circular(12),
      outside: true,
      child: Material(
        color: KindlingColors.of(context).surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: isSelected
                ? AppColors.amber
                : KindlingColors.of(
                    context,
                  ).control(light: KindlingColors.of(context).card),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              boxShadow: isSelected
                  ? null
                  : [
                      BoxShadow(
                        color: KindlingColors.of(
                          context,
                        ).textSecondary.withValues(alpha: 0.10),
                        offset: Offset(0, 4),
                        blurRadius: 0,
                      ),
                    ],
            ),
            child: Stack(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.amber.withValues(alpha: 0.1)
                            : KindlingColors.of(context).card,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        icon,
                        color: isSelected
                            ? AppColors.amber
                            : KindlingColors.of(context).textSecondary,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: textTheme.headlineSmall?.copyWith(
                              color: KindlingColors.of(context).textPrimary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            subtitle,
                            style: textTheme.bodyMedium?.copyWith(
                              color: KindlingColors.of(context).textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 32),
                  ],
                ),
                Positioned(
                  top: 0,
                  right: 0,
                  child: Icon(
                    isSelected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: isSelected
                        ? AppColors.amber
                        : KindlingColors.of(
                            context,
                          ).control(light: KindlingColors.of(context).card),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
