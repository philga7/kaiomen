import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/models/sabbath_day.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/kindling_colors.dart';
import '../../../core/widgets/focus_ring.dart';
import '../../../core/widgets/keyboard_choice.dart';
import '../../settings/providers/settings_provider.dart';
import '../providers/onboarding_provider.dart';

class SabbathOnboardingScreen extends ConsumerStatefulWidget {
  const SabbathOnboardingScreen({super.key});

  @override
  ConsumerState<SabbathOnboardingScreen> createState() =>
      _SabbathOnboardingScreenState();
}

class _SabbathOnboardingScreenState
    extends ConsumerState<SabbathOnboardingScreen> {
  static const _ringRoom = EdgeInsets.symmetric(horizontal: FocusRing.width);

  SabbathDay _selectedDay = SabbathDay.sunday;

  Future<void> _finish(SabbathDay? day) async {
    final route = GoRouterState.of(context);
    final from = route.uri.queryParameters['from'];
    // The time picked on the step before. Missing when this step was opened
    // directly or refreshed.
    final minutes = route.extra;
    ref.read(settingsProvider.notifier).setSabbathDay(day);
    await ref
        .read(onboardingProvider.notifier)
        .complete(
          sabbathSet: day != null,
          timeMinutes: minutes is int ? minutes : null,
        );
    if (mounted) context.go(onboardingExitLocation(from));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: KindlingColors.of(context).parchment,
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              // The sides give FocusRing.width to the scroll view, which would
              // otherwise cut off the outline of a focused choice.
              padding: const EdgeInsets.fromLTRB(
                24 - FocusRing.width,
                16,
                24 - FocusRing.width,
                24,
              ),
              child: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: _ringRoom,
                      child: Column(
                        children: [
                          const SizedBox(height: 16),
                          const _StepIndicator(currentStep: 3, totalSteps: 3),
                          const SizedBox(height: 8),
                          Text(
                            'Step 3 of 3',
                            style: textTheme.labelSmall?.copyWith(
                              color: KindlingColors.of(context).textSecondary,
                              letterSpacing: 2,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 32),
                          const _IllustrationPlaceholder(),
                          const SizedBox(height: 32),
                          Text(
                            'Take a rest day.',
                            textAlign: TextAlign.center,
                            style: textTheme.headlineLarge?.copyWith(
                              color: KindlingColors.of(context).textPrimary,
                              fontWeight: FontWeight.bold,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Choose one day a week where your streak pauses '
                            'automatically. No penalty. The story will be here '
                            'tomorrow.',
                            textAlign: TextAlign.center,
                            style: textTheme.bodyLarge?.copyWith(
                              color: KindlingColors.of(context).textSecondary,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 40),
                          _DaySelectorRow(
                            selectedDay: _selectedDay,
                            onDaySelected: (day) {
                              setState(() => _selectedDay = day);
                            },
                          ),
                          const SizedBox(height: 32),
                          TextButton(
                            onPressed: () => _finish(null),
                            child: Text(
                              'No thanks',
                              style: textTheme.labelSmall?.copyWith(
                                color: KindlingColors.of(context).textSecondary,
                                letterSpacing: 1.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: _ringRoom,
                    child: FilledButton(
                      onPressed: () => _finish(_selectedDay),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.amber,
                        foregroundColor: AppColors.surfaceLight,
                        minimumSize: const Size.fromHeight(56),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Get Started',
                            style: textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              letterSpacing: 2,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(Icons.local_fire_department, size: 20),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StepIndicator extends StatelessWidget {
  const _StepIndicator({required this.currentStep, required this.totalSteps});

  final int currentStep;
  final int totalSteps;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(totalSteps, (index) {
        final isActive = index == currentStep - 1;
        return Padding(
          padding: EdgeInsets.only(right: index < totalSteps - 1 ? 12 : 0),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: isActive
                  ? AppColors.streakOrange
                  : KindlingColors.of(
                      context,
                    ).control(light: KindlingColors.of(context).card),
              shape: BoxShape.circle,
            ),
          ),
        );
      }),
    );
  }
}

class _IllustrationPlaceholder extends StatelessWidget {
  const _IllustrationPlaceholder();

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 200),
      child: AspectRatio(
        aspectRatio: 4 / 3,
        child: Center(
          child: Container(
            width: 160,
            height: 160,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  AppColors.sabbathGold.withValues(alpha: 0.55),
                  AppColors.xpGold.withValues(alpha: 0.2),
                  KindlingColors.of(context).parchment.withValues(alpha: 0),
                ],
              ),
            ),
            child: const Icon(
              Icons.spa_outlined,
              size: 56,
              color: AppColors.amber,
            ),
          ),
        ),
      ),
    );
  }
}

class _DaySelectorRow extends StatelessWidget {
  const _DaySelectorRow({
    required this.selectedDay,
    required this.onDaySelected,
  });

  final SabbathDay selectedDay;
  final ValueChanged<SabbathDay> onDaySelected;

  static const double _maxChip = 48;
  static const double _gap = 8;

  @override
  Widget build(BuildContext context) {
    final days = SabbathDay.values;
    return LayoutBuilder(
      builder: (context, constraints) {
        final gaps = _gap * (days.length - 1);
        final size = math.min(
          _maxChip,
          (constraints.maxWidth - gaps) / days.length,
        );
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < days.length; i++) ...[
              if (i > 0) const SizedBox(width: _gap),
              SizedBox(
                width: size,
                height: size,
                child: _DayChip(
                  label: days[i].label,
                  isSelected: days[i] == selectedDay,
                  onTap: () => onDaySelected(days[i]),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({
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

    return KeyboardChoice(
      onPick: onTap,
      borderRadius: BorderRadius.circular(_DaySelectorRow._maxChip),
      ringOutside: true,
      builder: (context, focusFill) => GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: KeyboardChoice.filled(
              isSelected
                  ? AppColors.streakOrange
                  : KindlingColors.of(context).card,
              focusFill,
            ),
            shape: BoxShape.circle,
            border: isSelected
                ? null
                : Border.all(
                    color: KindlingColors.of(
                      context,
                    ).control(light: KindlingColors.of(context).card),
                    width: 2,
                  ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: textTheme.labelSmall?.copyWith(
              color: isSelected
                  ? AppColors.surfaceLight
                  : focusFill == null
                  ? KindlingColors.of(context).textSecondary
                  : KindlingColors.of(context).textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
