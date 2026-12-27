import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/services/analytics_service.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/kindling_colors.dart';
import '../../../core/utils/reading_time.dart';
import '../../../core/widgets/ledger/ledger_text_helpers.dart';
import '../../../core/widgets/ledger/now_box.dart';
import '../../../shared/widgets/passage_text.dart';
import '../../../shared/widgets/reader_chrome.dart';
import '../../gamification/providers/streak_provider.dart';
import '../../gamification/widgets/grace_reset_offer.dart';
import '../../ledger/providers/ledger_provider.dart';
import '../data/sample_story.dart';

/// Passage copy for [sampleStory] until a catalog exists.
abstract final class _StoryReaderPlaceholder {
  static const String endLabel = 'End of Part 1';

  static const List<_Verse> verses = [
    _Verse(
      number: 1,
      text: 'The beginning of the Good News of Jesus Christ, the Son of God.',
    ),
    _Verse(
      number: 2,
      text:
          'As it is written in Isaiah the prophet: “Behold, I send my messenger '
          'before your face, who will prepare your way,',
    ),
    _Verse(
      number: 3,
      text:
          'the voice of one crying in the wilderness: ‘Prepare the way of the '
          'Lord, make his paths straight,’”',
    ),
    _Verse(
      number: 4,
      text:
          'John appeared, baptizing in the wilderness and proclaiming a baptism '
          'of repentance for the forgiveness of sins.',
    ),
    _Verse(
      number: 5,
      text:
          'And all the country of Judea and all Jerusalem were going out to him '
          'and were being baptized by him in the river Jordan, confessing their '
          'sins.',
    ),
  ];
}

/// Reading minutes for [sampleStory], shown on Home's TODAY panel (KIN-173).
final int sampleStoryMinutes = readingMinutes(
  _StoryReaderPlaceholder.verses.map((verse) => verse.text),
);

class _Verse {
  const _Verse({required this.number, required this.text});

  final int number;
  final String text;
}

class StoryReaderScreen extends StatelessWidget {
  const StoryReaderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final id = GoRouterState.of(context).pathParameters['id'];
    if (id != sampleStory.id) return const _StoryNotFound();
    return const _StoryReaderBody();
  }
}

class _StoryNotFound extends StatelessWidget {
  const _StoryNotFound();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: KindlingColors.of(context).parchment,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  AppStrings.storyLoadError,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyLarge?.copyWith(
                    color: KindlingColors.of(context).textPrimary,
                  ),
                ),
                const SizedBox(height: 16),
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: KindlingColors.of(context).amberInk,
                  ),
                  onPressed: () => context.go('/home'),
                  child: const Text(AppStrings.backToHome),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StoryReaderBody extends ConsumerStatefulWidget {
  const _StoryReaderBody();

  @override
  ConsumerState<_StoryReaderBody> createState() => _StoryReaderBodyState();
}

class _StoryReaderBodyState extends ConsumerState<_StoryReaderBody> {
  final ScrollController _scrollController = ScrollController();
  double _scrollProgress = 0;
  bool _showContinueButton = false;

  static const double _continueThreshold = 0.8;
  static const _verses = _StoryReaderPlaceholder.verses;

  late final int _minutes = readingMinutes(_verses.map((verse) => verse.text));

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    // This state lasts as long as the story page, so this counts one opening.
    // The route is checked after the first frame: a page built underneath the
    // quiz, as when a browser restores its history, was not opened.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
      ref
          .read(analyticsServiceProvider)
          .storyStarted(
            storyId: int.parse(sampleStory.id),
            storyTitle: storyTitleFor(sampleStory.id),
          );
    });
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

    if (progress == _scrollProgress && showButton == _showContinueButton) {
      return;
    }

    setState(() {
      _scrollProgress = progress;
      _showContinueButton = showButton;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KindlingColors.of(context).parchment,
      body: Column(
        children: [
          ReaderHeader(
            kicker: AppStrings.bigStoryLabel,
            title: sampleStory.title,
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
              child: ListView(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.lg,
                  AppSpacing.xl,
                  AppSpacing.xl,
                ),
                children: [
                  ReaderMetaLine(
                    verseCount: _verses.length,
                    minutes: _minutes,
                    position: AppStrings.storyMetaPosition(
                      sampleStory.number,
                      sampleStory.total,
                      sampleStory.partLabel,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  NowBox(text: sampleStory.orientation),
                  const SizedBox(height: AppSpacing.xl),
                  for (final verse in _verses)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                      child: PassageText(
                        verseNumber: verse.number,
                        text: verse.text,
                      ),
                    ),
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
          ReaderProgressFooter(
            progress: _scrollProgress,
            verseCount: _verses.length,
            label: AppStrings.storyProgress,
          ),
        ],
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
    return Column(
      children: [
        ReaderPrimaryButton(
          label: AppStrings.continueToSummary,
          icon: Icons.arrow_forward,
          isLoading: _busy,
          onPressed: _continue,
        ),
        const SizedBox(height: AppSpacing.lg),
        const Kicker(_StoryReaderPlaceholder.endLabel),
      ],
    );
  }
}
