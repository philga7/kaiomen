import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/kindling_colors.dart';
import '../../../core/utils/reading_time.dart';
import '../../../shared/widgets/passage_text.dart';
import '../../../shared/widgets/reader_chrome.dart';
import '../../gamification/widgets/grace_reset_offer.dart';
import '../models/bible_text.dart';
import '../providers/bible_content_provider.dart';
import '../providers/chapter_reader_provider.dart';

class ChapterReaderScreen extends ConsumerWidget {
  const ChapterReaderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final book = GoRouterState.of(context).pathParameters['book'] ?? 'mark';
    final chapter = GoRouterState.of(context).pathParameters['chapter'] ?? '5';
    final routeTitle = _routeChapterTitle(book, chapter);
    final chapterNumber = int.tryParse(chapter);

    if (chapterNumber == null || chapterNumber < 1) {
      return _ChapterReaderError(chapterTitle: routeTitle);
    }

    return ref
        .watch(bibleChapterProvider((book: book, chapter: chapterNumber)))
        .when(
          data: (bibleChapter) => _ChapterReaderBody(chapter: bibleChapter),
          loading: () => _ChapterReaderStatus(
            chapterTitle: routeTitle,
            child: const CircularProgressIndicator(color: AppColors.amber),
          ),
          error: (_, _) => _ChapterReaderError(chapterTitle: routeTitle),
        );
  }

  static String _routeChapterTitle(String book, String chapter) {
    final bookName = book
        .split('-')
        .where((word) => word.isNotEmpty)
        .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
        .join(' ');
    return '$bookName $chapter';
  }
}

class _ChapterReaderStatus extends StatelessWidget {
  const _ChapterReaderStatus({required this.chapterTitle, required this.child});

  final String chapterTitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KindlingColors.of(context).parchment,
      body: Column(
        children: [
          _ChapterReaderHeader(chapterTitle: chapterTitle),
          Expanded(child: Center(child: child)),
        ],
      ),
    );
  }
}

class _ChapterReaderHeader extends StatelessWidget {
  const _ChapterReaderHeader({required this.chapterTitle});

  final String chapterTitle;

  @override
  Widget build(BuildContext context) {
    return ReaderHeader(
      kicker: AppStrings.disciplineLabel,
      title: chapterTitle,
      onBack: () => context.canPop() ? context.pop() : context.go('/home'),
      actions: [
        IconButton(
          tooltip: AppStrings.settingsTooltip,
          icon: Icon(
            Icons.settings,
            size: 20,
            color: KindlingColors.of(context).amberInk,
          ),
          onPressed: () => context.push('/profile/settings'),
        ),
      ],
    );
  }
}

class _ChapterReaderError extends StatelessWidget {
  const _ChapterReaderError({required this.chapterTitle});

  final String chapterTitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return _ChapterReaderStatus(
      chapterTitle: chapterTitle,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              AppStrings.chapterLoadError,
              textAlign: TextAlign.center,
              style: textTheme.bodyLarge?.copyWith(
                color: KindlingColors.of(context).textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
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
    );
  }
}

class _ChapterReaderBody extends ConsumerStatefulWidget {
  const _ChapterReaderBody({required this.chapter});

  final BibleChapter chapter;

  @override
  ConsumerState<_ChapterReaderBody> createState() => _ChapterReaderBodyState();
}

class _ChapterReaderBodyState extends ConsumerState<_ChapterReaderBody> {
  final ScrollController _scrollController = ScrollController();
  double _scrollProgress = 0;
  bool _showMarkAsRead = false;

  static const double _markAsReadThreshold = 0.8;

  // Set for the whole finish, so a double tap asks and saves once.
  bool _finishing = false;

  late final int _minutes = readingMinutes(
    widget.chapter.verses.map((verse) => verse.text),
  );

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

    final showButton = progress >= _markAsReadThreshold;

    if (progress == _scrollProgress && showButton == _showMarkAsRead) {
      return;
    }

    setState(() {
      _scrollProgress = progress;
      _showMarkAsRead = showButton;
    });
  }

  Future<void> _handleMarkAsRead() async {
    if (_finishing) return;
    _finishing = true;
    try {
      await _finishChapter();
    } finally {
      // A finished chapter stays on screen until the next frame shows Home. A
      // second tap before then must not count again.
      await WidgetsBinding.instance.endOfFrame;
      _finishing = false;
    }
  }

  Future<void> _finishChapter() async {
    // Asked before anything is saved, so backing out records nothing.
    final chapter = widget.chapter;
    final grace = await offerGraceReset(context, ref);
    if (grace == null || !mounted) return;
    // The tabs stay live behind the offer. If they opened another chapter
    // here, this answer was not about that one.
    if (widget.chapter.bookSlug != chapter.bookSlug ||
        widget.chapter.number != chapter.number) {
      return;
    }
    final success = await ref.read(chapterReaderProvider.notifier).markAsRead((
      book: chapter.bookSlug,
      chapter: chapter.number,
    ), keepStreakAsOf: grace.keepStreakAsOf);
    if (!mounted) return;
    if (success) {
      context.go('/home');
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text(AppStrings.markAsReadError)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMarkingRead = ref.watch(chapterReaderProvider).isMarkingRead;
    final chapter = widget.chapter;
    final position = ref
        .watch(
          chapterPositionProvider((
            book: chapter.bookSlug,
            chapter: chapter.number,
          )),
        )
        .value;

    return Scaffold(
      backgroundColor: KindlingColors.of(context).parchment,
      body: Column(
        children: [
          _ChapterReaderHeader(
            chapterTitle: '${chapter.bookName} ${chapter.number}',
          ),
          Expanded(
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
                    verseCount: chapter.verses.length,
                    minutes: _minutes,
                    position: position == null
                        ? null
                        : AppStrings.chapterPosition(
                            _grouped.format(position.index),
                            _grouped.format(position.total),
                          ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  for (final verse in chapter.verses)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                      child: PassageText(
                        verseNumber: verse.number,
                        text: verse.text,
                      ),
                    ),
                  const SizedBox(height: AppSpacing.lg),
                  // Inline after the last verse, so it never floats over
                  // scripture (KIN-178).
                  IgnorePointer(
                    ignoring: !_showMarkAsRead || isMarkingRead,
                    child: AnimatedOpacity(
                      opacity: _showMarkAsRead ? 1 : 0,
                      duration: const Duration(milliseconds: 300),
                      child: ReaderPrimaryButton(
                        label: AppStrings.markAsRead,
                        icon: Icons.check,
                        isLoading: isMarkingRead,
                        onPressed: _handleMarkAsRead,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          ReaderProgressFooter(
            progress: _scrollProgress,
            verseCount: chapter.verses.length,
          ),
        ],
      ),
    );
  }
}

final _grouped = NumberFormat.decimalPattern('en_US');
