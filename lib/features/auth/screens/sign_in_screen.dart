import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/kindling_colors.dart';
import '../../../core/widgets/focus_ring.dart';
import '../../onboarding/providers/onboarding_provider.dart';
import '../../settings/widgets/privacy_link.dart';
import '../providers/auth_provider.dart';
import '../providers/sign_in_count_provider.dart';

class SignInScreen extends ConsumerWidget {
  const SignInScreen({super.key, this.isWeb = kIsWeb});

  /// Apple sign-in is for the native app only (KIN-24). Passed in by tests,
  /// where [kIsWeb] is false.
  final bool isWeb;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final AuthState(:isLoading, :errorLine) = ref.watch(authProvider);
    final guestSigningIn = ref.watch(guestSigningInProvider);

    final from = GoRouterState.of(context).uri.queryParameters['from'];
    final onboarding = ref.read(onboardingProvider.notifier);

    Future<void> finish() async {
      await onboarding.complete();
      if (!context.mounted) return;
      context.go(onboardingExitLocation(from));
    }

    Future<void> handleAuth(Future<bool> action, {bool isGoogle = true}) async {
      // Read before the wait: the reader can leave while the window is open.
      final countGoogleSignIn = ref.read(countGoogleSignInProvider);
      if (!await action) return;
      if (isGoogle) countGoogleSignIn();
      // A reader who left still has their remaining onboarding steps to do.
      if (context.mounted) await finish();
    }

    return Scaffold(
      backgroundColor: KindlingColors.of(context).parchment,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                tooltip: AppStrings.backTooltip,
                icon: const Icon(Icons.arrow_back, color: AppColors.amber),
                onPressed: isLoading ? null : () => Navigator.maybePop(context),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                child: Column(
                  children: [
                    const _SignInHero(),
                    const SizedBox(height: 40),
                    if (!isWeb) ...[
                      _AuthButton(
                        label: 'Continue with Apple',
                        backgroundColor: AppColors.parchmentDark,
                        foregroundColor: AppColors.surfaceLight,
                        borderColor: AppColors.parchmentDark,
                        shadowColor: KindlingColors.of(context).textSecondary,
                        icon: const Icon(Icons.apple, size: 20),
                        isLoading: isLoading,
                        onPressed: () => handleAuth(
                          ref.read(authProvider.notifier).signInWithApple(),
                          isGoogle: false,
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    _AuthButton(
                      label: guestSigningIn
                          ? AppStrings.signInOneMoment
                          : 'Continue with Google',
                      backgroundColor: AppColors.surfaceLight,
                      foregroundColor: AppColors.textPrimary,
                      borderColor: KindlingColors.of(context).card,
                      shadowColor: KindlingColors.of(context).card,
                      icon: Icon(
                        Icons.g_mobiledata,
                        size: 24,
                        color: AppColors.textPrimary,
                      ),
                      isLoading: isLoading,
                      onPressed: guestSigningIn
                          ? null
                          : () => handleAuth(
                              ref
                                  .read(authProvider.notifier)
                                  .signInWithGoogle(),
                            ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Divider(
                            color: KindlingColors.of(context).card,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                            'or',
                            style: textTheme.bodySmall?.copyWith(
                              color: KindlingColors.of(context).textSecondary,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Divider(
                            color: KindlingColors.of(context).card,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: isLoading ? null : finish,
                      style: TextButton.styleFrom(
                        foregroundColor: KindlingColors.of(context).amberInk,
                        minimumSize: const Size.fromHeight(52),
                      ),
                      child: Text(
                        'Continue as guest',
                        style: textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ),
                    if (errorLine != null) ...[
                      const SizedBox(height: 16),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          errorLine,
                          textAlign: TextAlign.center,
                          style: textTheme.bodyMedium?.copyWith(
                            color: KindlingColors.of(context).cautionInk,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 32),
                    PrivacyLink(
                      label: AppStrings.signInPrivacy,
                      onTap: () => context.push('/privacy'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SignInHero extends StatelessWidget {
  const _SignInHero();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 280,
          height: 280,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                AppColors.amber.withValues(alpha: 0.15),
                KindlingColors.of(context).parchment.withValues(alpha: 0),
              ],
            ),
          ),
        ),
        Column(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: KindlingColors.of(context).surface,
                shape: BoxShape.circle,
                border: Border.all(color: KindlingColors.of(context).card),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.amber.withValues(alpha: 0.2),
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(
                Icons.local_fire_department,
                color: AppColors.amber,
                size: 32,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              AppStrings.appName,
              style: textTheme.headlineMedium?.copyWith(
                color: KindlingColors.of(context).textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Pick up where you left off.',
              textAlign: TextAlign.center,
              style: textTheme.titleLarge?.copyWith(
                color: KindlingColors.of(context).textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Sign in to sync your streak, XP, and stories across devices.',
              textAlign: TextAlign.center,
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

class _AuthButton extends StatelessWidget {
  const _AuthButton({
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.borderColor,
    required this.shadowColor,
    required this.icon,
    required this.onPressed,
    required this.isLoading,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color borderColor;
  final Color shadowColor;
  final Widget icon;
  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    // Behind the face: a shadow with nothing drawn over it covers the button.
    return FocusRing(
      borderRadius: BorderRadius.circular(12),
      outside: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(color: shadowColor, offset: const Offset(0, 4)),
          ],
        ),
        child: Material(
          color: backgroundColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: KindlingColors.of(context).control(light: borderColor),
            ),
          ),
          child: InkWell(
            onTap: isLoading ? null : onPressed,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              constraints: const BoxConstraints(minHeight: 56),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              alignment: Alignment.center,
              child: isLoading
                  ? SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: foregroundColor,
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        icon,
                        const SizedBox(width: 12),
                        Flexible(
                          child: Text(
                            label,
                            textAlign: TextAlign.center,
                            style: textTheme.labelLarge?.copyWith(
                              color: foregroundColor,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1,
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
