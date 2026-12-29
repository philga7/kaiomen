import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/services/analytics_service.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/kindling_colors.dart';
import '../../../core/widgets/ledger/ledger_text_helpers.dart';
import '../../../core/widgets/ledger/now_box.dart';
import '../../../shared/widgets/passage_text.dart';
import '../../../shared/widgets/reader_chrome.dart';
import '../../gamification/providers/streak_provider.dart';
import '../../gamification/widgets/grace_reset_offer.dart';
import '../../ledger/providers/ledger_provider.dart';
import '../models/story.dart';
import '../providers/story_provider.dart';
import '../widgets/story_gate.dart';
import '../widgets/story_status.dart';

class StoryReaderScreen extends StatelessWidget {
  const StoryReaderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final id = GoRouterState.of(context).pathParameters['id'] ?? '';
    return StoryGate(
      id: id,
      child: _StoryPage(key: ValueKey(id), id: id),
    );
  }
}

/// The page for one story, from opening it, through loading, to reading.
class _StoryPage extends ConsumerStatefulWidget {
  const _StoryPage({required this.id, super.key});

  final String id;

  @override
  ConsumerState<_StoryPage> createState() => _StoryPageState();
}

class _StoryPageState extends ConsumerState<_StoryPage> {
  @override
  void initState() {
    super.initState();
    // This state lasts as long as the story page, so this counts one opening.
    // The route is checked after the first frame: a page built underneath the
    // quiz, as when a browser restores its history, was not opened.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
      unawaited(_countOpening());
    });
  }

  /// Counted once the story is on screen, and not at all if it can't be.
  Future<void> _countOpening() async {
    final Story story;
    try {
      await ref.read(storyTextProvider(widget.id).future);
      if (!mounted) return;
      story = (await ref.read(storyProvider(widget.id).future)).story;
    } catch (_) {
      return;
    }
    if (!mounted) return;
    ref
        .read(analyticsServiceProvider)
        .storyStarted(storyId: story.id, storyTitle: story.title);
  }

  @override
  Widget build(BuildContext context) {
    final live = ref.watch(storyProvider(widget.id));
    final text = ref.watch(storyTextProvider(widget.id));
    if (live.hasError || text.hasError) return StoryStatus.error(id: widget.id);
    final story = live.value;
    final sections = text.value;
    if (story == null || sections == null) {
      return StoryStatus.loading(id: widget.id);
    }
    return _StoryReaderBody(live: story, sections: sections);
  }
}

class _StoryReaderBody extends ConsumerStatefulWidget {
  const _StoryReaderBody({required this.live, required this.sections});

  final LiveStory live;
  final List<StorySection> sections;

  @override
  ConsumerState<_StoryReaderBody> createState() => _StoryReaderBodyState();
}

class _StoryReaderBodyState extends ConsumerState<_StoryReaderBody> {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _versesEndKey = GlobalKey();
  double _scrollProgress = 0;
  double _verseProgress = 0;
  bool _showContinueButton = false;

  static const double _continueThreshold = 0.8;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;

    final position = _scrollController.position;
    final maxScroll = position.maxScrollExtent;
    final progress = maxScroll <= 0
        ? 1.0
        : (position.pixels / maxScroll).clamp(0.0, 1.0);

    final showButton = progress >= _continueThreshold;
    final verseProgress = _versesRead(position);

    if (progress == _scrollProgress &&
        verseProgress == _verseProgress &&
        showButton == _showContinueButton) {
      return;
    }

    setState(() {
      _scrollProgress = progress;
      _verseProgress = verseProgress;
      _showContinueButton = showButton;
    });
  }

  /// How far the verses have been read: 1 once the last one is on screen,
  /// though the summary after it is still to come.
  double _versesRead(ScrollPosition position) {
    final end = _versesEndKey.currentContext?.findRenderObject();
    if (end == null) return 0;
    final lastVerseShown = RenderAbstractViewport.of(
      end,
    ).getOffsetToReveal(end, 1).offset;
    if (lastVerseShown <= 0) return 1;
    return (position.pixels / lastVerseShown).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final colors = KindlingColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final story = widget.live.story;
    final sections = widget.sections;
    final verseCount = sections.fold<int>(
      0,
      (count, section) => count + section.verses.length,
    );
    final prose = textTheme.bodyLarge?.copyWith(color: colors.textPrimary);

    return Scaffold(
      backgroundColor: colors.parchment,
      body: Column(
        children: [
          ReaderHeader(
            kicker: AppStrings.bigStoryLabel,
            title: story.title,
            onBack: () =>
                context.canPop() ? context.pop() : context.go('/home'),
          ),
          Expanded(
            // Also fires on first layout and resize, so a story that fits on
            // screen can be finished without scrolling (KIN-179).
            child: NotificationListener<ScrollMetricsNotification>(
              onNotification: (_) {
                _onScroll();
                return false;
              },
              // Not a lazy list: that only guesses its length, so the progress
              // would jump about. A story is one short passage or two.
              child: SingleChildScrollView(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.lg,
                  AppSpacing.xl,
                  AppSpacing.xl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ReaderMetaLine(
                      verseCount: verseCount,
                      minutes: story.estimatedMinutes,
                      position: AppStrings.storyMetaPosition(
                        story.id,
                        widget.live.total,
                        AppStrings.storyPart(story.part),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    MetaText(
                      sections
                          .map((section) => section.reference)
                          .join('; ')
                          .toUpperCase(),
                      color: colors.amberInk,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    NowBox(text: story.contextCard),
                    const SizedBox(height: AppSpacing.xl),
                    for (final (index, section) in sections.indexed) ...[
                      if (index > 0) _SectionHeading(section.reference),
                      for (final verse in section.verses)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                          child: PassageText(
                            verseNumber: verse.number,
                            text: verse.text,
                          ),
                        ),
                    ],
                    SizedBox(key: _versesEndKey),
                    const _SectionHeading(AppStrings.storySummaryHeading),
                    Text(story.summary, style: prose),
                    const SizedBox(height: AppSpacing.lg),
                    Text(story.bridge, style: prose),
                    const SizedBox(height: AppSpacing.lg),
                    AnimatedOpacity(
                      opacity: _showContinueButton ? 1 : 0,
                      duration: const Duration(milliseconds: 300),
                      child: IgnorePointer(
                        ignoring: !_showContinueButton,
                        child: const _ContinueSection(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          ReaderProgressFooter(
            progress: _scrollProgress,
            verseProgress: _verseProgress,
            verseCount: verseCount,
            label: AppStrings.storyProgress,
          ),
        ],
      ),
    );
  }
}

/// A rule and a kicker between the parts of a story.
class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = KindlingColors.of(context);

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm, bottom: AppSpacing.lg),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: colors.rule)),
        ),
        child: Padding(
          padding: const EdgeInsets.only(top: AppSpacing.lg),
          child: Semantics(
            header: true,
            child: SizedBox(width: double.infinity, child: Kicker(text)),
          ),
        ),
      ),
    );
  }
}

class _ContinueSection extends ConsumerStatefulWidget {
  const _ContinueSection();

  @override
  ConsumerState<_ContinueSection> createState() => _ContinueSectionState();
}

class _ContinueSectionState extends ConsumerState<_ContinueSection> {
  // Set while the finish is saving, so a double tap records it once and
  // opens the quiz once.
  bool _busy = false;
  // Set while Grace Reset is being offered; no spinner behind the dialog.
  bool _offering = false;

  Future<void> _continue() async {
    if (_busy || _offering) return;
    final storyId = GoRouterState.of(context).pathParameters['id'] ?? '1';
    // Asked before anything is saved, so backing out records nothing.
    _offering = true;
    final GraceResetDecision? grace;
    try {
      grace = await offerGraceReset(context, ref);
    } finally {
      _offering = false;
    }
    if (grace == null || !mounted) return;
    setState(() => _busy = true);
    try {
      // Reaching the end of the story counts as a day's reading.
      final streak = ref.read(streakProvider.notifier);
      if (grace.keepStreakAsOf != null) {
        await streak.invokeGraceReset(now: grace.keepStreakAsOf);
      }
      await streak.recordReading(now: grace.keepStreakAsOf);
      try {
        // The story's XP is paid with the quiz, so this line says 0.
        await ref
            .read(ledgerProvider.notifier)
            .recordStoryCompleted(storyId: storyId);
      } catch (_) {
        // A missed history line must not block the quiz.
      }
      if (!mounted) return;
      // Not awaited: a later go() back to the story can leave that future
      // open. The quiz route blocks taps once its first frame is up, so the
      // button frees itself after that frame.
      unawaited(context.push('/quiz/$storyId'));
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _busy = false);
      });
    } catch (_) {
      if (mounted) setState(() => _busy = false);
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ReaderPrimaryButton(
      label: AppStrings.takeQuiz,
      icon: Icons.arrow_forward,
      isLoading: _busy,
      onPressed: _continue,
    );
  }
}
