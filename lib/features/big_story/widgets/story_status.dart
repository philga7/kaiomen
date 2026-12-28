import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/kindling_colors.dart';
import '../../../shared/widgets/reader_chrome.dart';

/// The reader, quiz and completion pages while their story loads, or when it
/// can't: laid out as the chapter reader's two states.
class StoryStatus extends StatelessWidget {
  const StoryStatus.loading({required this.id, super.key}) : failed = false;
  const StoryStatus.error({required this.id, super.key}) : failed = true;

  /// The route id, for the header while there is no story title.
  final String id;
  final bool failed;

  @override
  Widget build(BuildContext context) {
    final colors = KindlingColors.of(context);

    return Scaffold(
      backgroundColor: colors.parchment,
      body: Column(
        children: [
          ReaderHeader(
            kicker: AppStrings.bigStoryLabel,
            // As the chapter reader titles itself from its address.
            title: int.tryParse(id) == null
                ? ''
                : AppStrings.ledgerStoryFallbackTitle(id),
            onBack: () =>
                context.canPop() ? context.pop() : context.go('/home'),
          ),
          Expanded(
            child: Center(
              child: failed
                  ? Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xl,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            AppStrings.storyLoadError,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyLarge
                                ?.copyWith(color: colors.textPrimary),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          TextButton(
                            style: TextButton.styleFrom(
                              foregroundColor: colors.amberInk,
                            ),
                            onPressed: () => context.go('/home'),
                            child: const Text(AppStrings.backToHome),
                          ),
                        ],
                      ),
                    )
                  : const CircularProgressIndicator(color: AppColors.amber),
            ),
          ),
        ],
      ),
    );
  }
}
