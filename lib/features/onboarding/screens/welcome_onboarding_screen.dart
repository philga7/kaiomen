import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_flags.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/kindling_colors.dart';
import '../providers/onboarding_provider.dart';
import '../widgets/privacy_notice.dart';

class WelcomeOnboardingScreen extends ConsumerWidget {
  const WelcomeOnboardingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signInEnabled = ref.watch(signInEnabledProvider);
    final textTheme = Theme.of(context).textTheme;
    final from = GoRouterState.of(context).uri.queryParameters['from'];

    void leaveTo(String path) {
      ref.read(onboardingProvider.notifier).markNoticeSeen();
      context.push(onboardingStepLocation(path, from));
    }

    return Scaffold(
      backgroundColor: KindlingColors.of(context).parchment,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: LayoutBuilder(
            builder: (context, constraints) => Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        const SizedBox(height: 16),
                        const _StepIndicator(currentStep: 1, totalSteps: 3),
                        const SizedBox(height: 12),
                        Text(
                          'STEP 1 OF 3',
                          style: textTheme.labelSmall?.copyWith(
                            color: KindlingColors.of(context).textSecondary,
                            letterSpacing: 2,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 48),
                        const _FlameIllustration(),
                        const SizedBox(height: 40),
                        Text(
                          'A story worth tending.',
                          textAlign: TextAlign.center,
                          style: textTheme.headlineMedium?.copyWith(
                            color: KindlingColors.of(context).textPrimary,
                            fontWeight: FontWeight.bold,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Read the Big Story at your own pace. No pressure, '
                          'just a steady rhythm of discovery. We\'re glad '
                          'you\'re here.',
                          textAlign: TextAlign.center,
                          style: textTheme.bodyLarge?.copyWith(
                            color: KindlingColors.of(context).textSecondary,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Scrolls too when large text on a small screen needs more than
                // the whole height. The notice and CONTINUE come first.
                ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: constraints.maxHeight),
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        const SizedBox(height: 12),
                        PrivacyNotice(
                          onPrivacyTap: () => context.push(
                            onboardingStepLocation('/privacy', from),
                          ),
                        ),
                        FilledButton(
                          onPressed: () => leaveTo('/onboarding/commitment'),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.amber,
                            foregroundColor: AppColors.surfaceLight,
                            minimumSize: const Size.fromHeight(56),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'CONTINUE',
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
                        if (signInEnabled) ...[
                          const SizedBox(height: 16),
                          TextButton(
                            onPressed: () => leaveTo('/sign-in'),
                            child: Text(
                              'I already have an account',
                              style: textTheme.labelSmall?.copyWith(
                                color: KindlingColors.of(context).textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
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
          padding: EdgeInsets.only(right: index < totalSteps - 1 ? 8 : 0),
          child: Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: isActive
                  ? AppColors.amber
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

class _FlameIllustration extends StatelessWidget {
  const _FlameIllustration();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 280,
      height: 280,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 280,
            height: 280,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  AppColors.amber.withValues(alpha: 0.2),
                  KindlingColors.of(context).parchment.withValues(alpha: 0),
                ],
              ),
            ),
          ),
          Icon(
            Icons.local_fire_department,
            size: 80,
            color: AppColors.amber.withValues(alpha: 0.85),
          ),
        ],
      ),
    );
  }
}
