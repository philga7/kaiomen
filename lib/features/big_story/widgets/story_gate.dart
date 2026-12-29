import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/big_story_provider.dart';
import '../providers/quiz_results_provider.dart';
import '../providers/story_provider.dart';
import 'story_status.dart';

/// Shows [child] only for a story the reader may open: a live one that is
/// finished or unlocked. A locked or unknown story goes to Home. Nothing is
/// decided until both the story list and saved progress have loaded.
class StoryGate extends ConsumerWidget {
  const StoryGate({
    required this.id,
    required this.child,
    this.needsFinish = false,
    super.key,
  });

  /// The route id.
  final String id;

  /// For the completion page, which also needs the story finished. A saved
  /// quiz result counts too, so a reader whose progress could not be saved
  /// still sees the page after the quiz.
  final bool needsFinish;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(storyCatalogProvider);
    final progress = ref.watch(bigStoryProvider);
    if (catalog.hasError || progress.hasError) return StoryStatus.error(id: id);
    final stories = catalog.value;
    final saved = progress.value;
    if (stories == null || saved == null) return StoryStatus.loading(id: id);

    final story = storyNumber(id);
    final open =
        story != null &&
        saved.canOpen(story, stories.length) &&
        (!needsFinish ||
            saved.isFinished(story) ||
            ref.watch(quizResultsProvider).byStory.containsKey(id));
    if (open) return child;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // A page underneath another one must not take the reader off it.
      if (context.mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
        // Replaces this address in the browser's history: Back would return
        // to it and be sent Home again.
        Router.neglect(context, () => context.go('/home'));
      }
    });
    return StoryStatus.loading(id: id);
  }
}
