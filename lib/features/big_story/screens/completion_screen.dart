import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/kindling_colors.dart';

/// Placeholder values until Riverpod providers are wired in a later pass.
abstract final class _CompletionPlaceholder {
  static const String storyName = 'The Arrival';
  static const String reference = 'Mark 1:1–20';
  static const int xpAwarded = 50;
  static const int streakDays = 47;
  static const int nextStoryNumber = 2;
}

class CompletionScreen extends StatelessWidget {
  const CompletionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final size = MediaQuery.sizeOf(context);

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
                          '${_CompletionPlaceholder.storyName} · '
                          '${_CompletionPlaceholder.reference}',
                          textAlign: TextAlign.center,
                          style: textTheme.labelSmall?.copyWith(
                            color: KindlingColors.of(context).textSecondary,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 32),
                        const _XpAwardCard(),
                        const SizedBox(height: 16),
                        const _StreakBadge(),
                      ],
                    ),
                  ),
                ),
                const _BottomActions(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _XpAwardCard extends StatelessWidget {
  const _XpAwardCard();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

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
          Text(
            '+${_CompletionPlaceholder.xpAwarded} XP',
            style: textTheme.displaySmall?.copyWith(
              color: AppColors.xpGold,
              fontWeight: FontWeight.w800,
              height: 1,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '+25 bonus for perfect score',
            style: textTheme.labelSmall?.copyWith(
              color: KindlingColors.of(context).textSecondary,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}

class _StreakBadge extends StatelessWidget {
  const _StreakBadge();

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
            '${_CompletionPlaceholder.streakDays}-day streak',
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
  const _BottomActions();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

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
              FilledButton(
                onPressed: () => context.go(
                  '/story/${_CompletionPlaceholder.nextStoryNumber}',
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.amber,
                  foregroundColor: AppColors.surfaceLight,
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Continue to Story ${_CompletionPlaceholder.nextStoryNumber}',
                      style: textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.arrow_forward, size: 20),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => context.go('/home'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.amber,
                  side: BorderSide.none,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'Return Home',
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
