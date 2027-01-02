import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/kindling_colors.dart';
import '../../../core/widgets/focus_ring.dart';
import '../../../core/widgets/keyboard_choice.dart';
import '../providers/onboarding_provider.dart';

enum CommitmentDuration {
  fiveMin('5 min', minutes: 5),
  tenMin('10 min', minutes: 10),
  decideLater("I'll decide later");

  const CommitmentDuration(this.label, {this.minutes});

  final String label;

  /// Null when no time was picked.
  final int? minutes;
}

class CommitmentOnboardingScreen extends StatefulWidget {
  const CommitmentOnboardingScreen({super.key});

  @override
  State<CommitmentOnboardingScreen> createState() =>
      _CommitmentOnboardingScreenState();
}

class _CommitmentOnboardingScreenState
    extends State<CommitmentOnboardingScreen> {
  static const _ringRoom = EdgeInsets.symmetric(horizontal: FocusRing.width);

  CommitmentDuration _selected = CommitmentDuration.tenMin;

  /// [minutes] is not saved. It only goes along to the last step, which reads
  /// it when onboarding ends.
  void _goToSabbath({int? minutes}) => context.push(
    onboardingStepLocation(
      '/onboarding/sabbath',
      GoRouterState.of(context).uri.queryParameters['from'],
    ),
    extra: minutes,
  );

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: KindlingColors.of(context).parchment,
      body: SafeArea(
        child: Padding(
          // The sides give FocusRing.width to the scroll view, which would
          // otherwise cut off the outline of a focused choice.
          padding: const EdgeInsets.fromLTRB(
            24 - FocusRing.width,
            8,
            24 - FocusRing.width,
            24,
          ),
          child: Column(
            children: [
              Padding(
                padding: _ringRoom,
                child: Row(
                  children: [
                    IconButton(
                      tooltip: AppStrings.backTooltip,
                      icon: const Icon(
                        Icons.arrow_back,
                        color: AppColors.amber,
                      ),
                      onPressed: () => context.pop(),
                    ),
                    Expanded(
                      child: Text(
                        'Step 2 of 3',
                        textAlign: TextAlign.center,
                        style: textTheme.titleLarge?.copyWith(
                          color: KindlingColors.of(context).amberInk,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: _ringRoom,
                  child: Column(
                    children: [
                      const SizedBox(height: 24),
                      const _SparkIllustration(),
                      const SizedBox(height: 32),
                      Text(
                        'Show up for a few minutes a day.',
                        textAlign: TextAlign.center,
                        style: textTheme.headlineMedium?.copyWith(
                          color: KindlingColors.of(context).textPrimary,
                          fontWeight: FontWeight.bold,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Build a light daily habit with the Big Story. It only '
                        'takes a few minutes to keep the fire tending. You can '
                        'even choose your rest day later so your streak stays '
                        'safe.',
                        textAlign: TextAlign.center,
                        style: textTheme.bodyLarge?.copyWith(
                          color: KindlingColors.of(context).textSecondary,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 32),
                      ...CommitmentDuration.values.map((option) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _CommitmentChip(
                            label: option.label,
                            isSelected: option == _selected,
                            onTap: () => setState(() => _selected = option),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: _ringRoom,
                child: FilledButton(
                  onPressed: () => _goToSabbath(minutes: _selected.minutes),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.amber,
                    foregroundColor: AppColors.surfaceLight,
                    minimumSize: const Size.fromHeight(56),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  child: Text(
                    'Continue',
                    style: textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _goToSabbath,
                child: Text(
                  'Skip for now',
                  style: textTheme.bodyMedium?.copyWith(
                    color: KindlingColors.of(context).textSecondary,
                    fontWeight: FontWeight.w600,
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

class _SparkIllustration extends StatelessWidget {
  const _SparkIllustration();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 192,
      height: 192,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 192,
            height: 192,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  AppColors.amberLight.withValues(alpha: 0.25),
                  KindlingColors.of(context).parchment.withValues(alpha: 0),
                ],
              ),
            ),
          ),
          Container(
            width: 128,
            height: 128,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.amberLight.withValues(alpha: 0.35),
            ),
          ),
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.amberLight,
            ),
          ),
        ],
      ),
    );
  }
}

class _CommitmentChip extends StatelessWidget {
  const _CommitmentChip({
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
      borderRadius: BorderRadius.circular(12),
      ringOutside: true,
      builder: (context, focusFill) => GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            color: KeyboardChoice.filled(
              isSelected
                  ? AppColors.amber.withValues(alpha: 0.12)
                  : KindlingColors.of(context).surface,
              focusFill,
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? AppColors.amber
                  : KindlingColors.of(
                      context,
                    ).control(light: KindlingColors.of(context).card),
              width: isSelected ? 2 : 1,
            ),
            boxShadow: isSelected
                ? null
                : [
                    BoxShadow(
                      color: KindlingColors.of(context).card,
                      offset: Offset(0, 4),
                    ),
                  ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: textTheme.bodyLarge?.copyWith(
                    color: KindlingColors.of(context).textPrimary,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                  ),
                ),
              ),
              if (isSelected)
                const Icon(
                  Icons.check_circle,
                  color: AppColors.amber,
                  size: 24,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
