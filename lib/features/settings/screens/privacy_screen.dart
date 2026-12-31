import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/constants/breakpoints.dart';
import '../../../core/services/web_page_bridge.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/kindling_colors.dart';
import '../../../core/widgets/ledger/ledger_panel.dart';
import '../../onboarding/providers/onboarding_provider.dart';
import '../widgets/privacy_link.dart';

/// The privacy page, open before and after onboarding. `web/privacy.html` has
/// the same words, and a test keeps the two the same.
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key, this.isWeb = kIsWeb});

  /// Only the web app has `privacy.html` beside it. Passed in by tests, where
  /// [kIsWeb] is false.
  final bool isWeb;

  /// Opened by its address there is nothing to pop, so go to `from` or Home.
  /// Before onboarding the router gate turns either into Welcome.
  void _back(BuildContext context) {
    if (context.canPop()) return context.pop();
    final from = GoRouterState.of(context).uri.queryParameters['from'];
    context.go(onboardingExitLocation(from));
  }

  @override
  Widget build(BuildContext context) {
    final colors = KindlingColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final bodyStyle = textTheme.bodyLarge?.copyWith(
      color: colors.textPrimary,
      height: 1.5,
    );

    return Scaffold(
      backgroundColor: colors.parchment,
      appBar: AppBar(
        backgroundColor: colors.parchment,
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: Border(bottom: BorderSide(color: colors.rule)),
        leading: IconButton(
          tooltip: AppStrings.backTooltip,
          icon: Icon(
            Icons.arrow_back_ios_new,
            size: 18,
            color: colors.amberInk,
          ),
          onPressed: () => _back(context),
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: Breakpoints.maxContentWidth,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.xl,
                  AppSpacing.xl,
                  AppSpacing.xl * 2,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        AppStrings.privacyTitle,
                        style: textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w500,
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    LedgerPanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: AppSpacing.lg,
                        children: [
                          for (final section in AppStrings.privacySections)
                            Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: section.lead,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  TextSpan(text: section.body),
                                ],
                              ),
                              style: bodyStyle,
                            ),
                        ],
                      ),
                    ),
                    if (isWeb) ...[
                      const SizedBox(height: AppSpacing.sm),
                      const PrivacyLink(
                        label: AppStrings.privacyWebPage,
                        onTap: openPrivacyWebPage,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
