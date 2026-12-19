import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/kindling_colors.dart';
import '../../gamification/providers/streak_provider.dart';
import '../../ledger/providers/ledger_provider.dart';
import '../data/sample_story.dart';

/// Passage copy for [sampleStory] until a catalog exists.
abstract final class _StoryReaderPlaceholder {
  static const String introText =
      '"In the quiet moments before the storm, a message of hope begins to '
      'take root. This is where the story of redemption truly starts."';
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

class _StoryReaderBody extends StatefulWidget {
  const _StoryReaderBody();

  @override
  State<_StoryReaderBody> createState() => _StoryReaderBodyState();
}

class _StoryReaderBodyState extends State<_StoryReaderBody> {
  final ScrollController _scrollController = ScrollController();
  double _scrollProgress = 0;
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
      appBar: const _StoryReaderAppBar(),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
              children: [
                const _ContextCard(),
                const SizedBox(height: 32),
                ..._StoryReaderPlaceholder.verses.map(
                  (verse) => Padding(
                    padding: const EdgeInsets.only(bottom: 32),
                    child: _PassageVerse(verse: verse),
                  ),
                ),
                const _PassageDivider(),
                AnimatedOpacity(
                  opacity: _showContinueButton ? 1 : 0,
                  duration: const Duration(milliseconds: 300),
                  child: IgnorePointer(
                    ignoring: !_showContinueButton,
                    child: const _ContinueSection(),
                  ),
                ),
                const SizedBox(height: 80),
              ],
            ),
          ),
          _ScrollProgressFooter(progress: _scrollProgress),
        ],
      ),
    );
  }
}

class _StoryReaderAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  const _StoryReaderAppBar();

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AppBar(
      backgroundColor: KindlingColors.of(context).parchment,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: IconButton(
        tooltip: AppStrings.backTooltip,
        icon: const Icon(Icons.arrow_back, color: AppColors.amber),
        onPressed: () => Navigator.maybePop(context),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            sampleStory.title.toUpperCase(),
            style: textTheme.labelLarge?.copyWith(
              color: KindlingColors.of(context).amberInk,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.5,
            ),
          ),
          Text(
            '${AppStrings.storyPosition(sampleStory.number, sampleStory.total)} · '
            '${sampleStory.partLabel}',
            style: textTheme.labelSmall?.copyWith(
              color: KindlingColors.of(context).textSecondary,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: AppStrings.settingsTooltip,
          icon: const Icon(Icons.settings, color: AppColors.amber),
          onPressed: () {},
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(2),
        child: Container(height: 2, color: KindlingColors.of(context).card),
      ),
    );
  }
}

class _ContextCard extends StatelessWidget {
  const _ContextCard();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: KindlingColors.of(context).card,
        borderRadius: BorderRadius.circular(12),
        border: const Border(
          left: BorderSide(color: AppColors.amber, width: 4),
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: 0,
            right: 0,
            child: Icon(
              Icons.auto_stories,
              size: 72,
              color: AppColors.amber.withValues(alpha: 0.1),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _StoryReaderPlaceholder.introText,
                style: textTheme.bodyLarge?.copyWith(
                  color: KindlingColors.of(context).textPrimary,
                  fontStyle: FontStyle.italic,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Icon(
                    Icons.keyboard_double_arrow_down,
                    size: 16,
                    color: AppColors.amber,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Swipe to read',
                    style: textTheme.labelSmall?.copyWith(
                      color: KindlingColors.of(context).amberInk,
                      letterSpacing: 2,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PassageVerse extends StatelessWidget {
  const _PassageVerse({required this.verse});

  final _Verse verse;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final passageStyle = textTheme.headlineSmall?.copyWith(
      color: KindlingColors.of(context).textPrimary,
      fontWeight: FontWeight.w400,
      height: 1.8,
      fontSize: 20,
    );
    final verseNumberStyle = textTheme.headlineSmall?.copyWith(
      color: AppColors.amber,
      fontWeight: FontWeight.bold,
      fontSize: 20,
      height: 1.8,
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 4,
          height: 32,
          margin: const EdgeInsets.only(right: 12, top: 4),
          decoration: BoxDecoration(
            color: AppColors.amber.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: '${verse.number} ', style: verseNumberStyle),
                TextSpan(text: verse.text, style: passageStyle),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PassageDivider extends StatelessWidget {
  const _PassageDivider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          Icon(
            Icons.local_fire_department,
            size: 40,
            color: KindlingColors.of(
              context,
            ).textSecondary.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 8),
          Container(
            width: 96,
            height: 1,
            color: KindlingColors.of(context).card,
          ),
        ],
      ),
    );
  }
}

class _ContinueSection extends ConsumerWidget {
  const _ContinueSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(top: 32),
      child: Column(
        children: [
          FilledButton(
            onPressed: () async {
              final storyId =
                  GoRouterState.of(context).pathParameters['id'] ?? '1';
              // Reaching the end of the story counts as a day's reading.
              await ref.read(streakProvider.notifier).recordReading();
              try {
                // The story's XP is paid with the quiz, so this line says 0.
                await ref
                    .read(ledgerProvider.notifier)
                    .recordStoryCompleted(storyId: storyId);
              } catch (_) {
                // A missed history line must not block the quiz.
              }
              if (!context.mounted) return;
              context.push('/quiz/$storyId');
            },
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
                  'Continue to Summary',
                  style: textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(width: 12),
                const Icon(Icons.arrow_forward, size: 20),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            _StoryReaderPlaceholder.endLabel.toUpperCase(),
            style: textTheme.labelSmall?.copyWith(
              color: KindlingColors.of(context).textSecondary,
              letterSpacing: 2,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScrollProgressFooter extends StatelessWidget {
  const _ScrollProgressFooter({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final percent = (progress * 100).round();

    return DecoratedBox(
      decoration: BoxDecoration(
        color: KindlingColors.of(context).parchment.withValues(alpha: 0.9),
        border: Border(
          top: BorderSide(color: KindlingColors.of(context).card, width: 2),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(32, 12, 32, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Chapter Progress',
                    style: textTheme.labelSmall?.copyWith(
                      color: KindlingColors.of(context).amberInk,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                  Text(
                    '$percent%',
                    style: textTheme.labelSmall?.copyWith(
                      color: KindlingColors.of(context).amberInk,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 4,
                  backgroundColor: KindlingColors.of(context).card,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.amber,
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
