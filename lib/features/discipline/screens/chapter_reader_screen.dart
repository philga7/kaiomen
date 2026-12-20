import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/kindling_colors.dart';
import '../../../shared/widgets/passage_text.dart';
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
          _ChapterReaderAppBar(chapterTitle: chapterTitle),
          Expanded(child: Center(child: child)),
        ],
      ),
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
        padding: const EdgeInsets.symmetric(horizontal: 24),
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
  static const double _footerHeight = 88;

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
    final success = await ref.read(chapterReaderProvider.notifier).markAsRead((
      book: widget.chapter.bookSlug,
      chapter: widget.chapter.number,
    ));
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

    return Scaffold(
      backgroundColor: KindlingColors.of(context).parchment,
      body: Stack(
        children: [
          Column(
            children: [
              _ChapterReaderAppBar(
                chapterTitle:
                    '${widget.chapter.bookName} ${widget.chapter.number}',
              ),
              Expanded(
                child: NotificationListener<ScrollMetricsNotification>(
                  onNotification: (_) {
                    _onScroll();
                    return false;
                  },
                  child: ListView(
                    controller: _scrollController,
                    padding: EdgeInsets.fromLTRB(
                      24,
                      32,
                      24,
                      _footerHeight + 16,
                    ),
                    children: [
                      for (final verse in widget.chapter.verses)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 32),
                          child: PassageText(
                            verseNumber: verse.number,
                            text: verse.text,
                          ),
                        ),
                      // Inline after the last verse, so it never floats
                      // over scripture (KIN-178).
                      IgnorePointer(
                        ignoring: !_showMarkAsRead || isMarkingRead,
                        child: AnimatedOpacity(
                          opacity: _showMarkAsRead ? 1 : 0,
                          duration: const Duration(milliseconds: 300),
                          child: Center(
                            child: _MarkAsReadButton(
                              isLoading: isMarkingRead,
                              onPressed: _handleMarkAsRead,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _ChapterProgressFooter(progress: _scrollProgress),
          ),
        ],
      ),
    );
  }
}

class _ChapterReaderAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  const _ChapterReaderAppBar({required this.chapterTitle});

  final String chapterTitle;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: KindlingColors.of(context).parchment.withValues(alpha: 0.95),
      child: SafeArea(
        bottom: false,
        child: Container(
          height: kToolbarHeight,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: KindlingColors.of(context).card),
            ),
          ),
          child: Row(
            children: [
              IconButton(
                tooltip: AppStrings.backTooltip,
                icon: const Icon(
                  Icons.arrow_back_ios_new,
                  color: AppColors.amber,
                  size: 20,
                ),
                onPressed: () =>
                    context.canPop() ? context.pop() : context.go('/home'),
              ),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.local_fire_department,
                          size: 14,
                          color: AppColors.streakOrange,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          AppStrings.disciplineLabel,
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.streakOrange,
                            letterSpacing: 1.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      chapterTitle,
                      style: textTheme.headlineSmall?.copyWith(
                        color: AppColors.amber,
                        fontStyle: FontStyle.italic,
                        fontWeight: FontWeight.w400,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: AppStrings.settingsTooltip,
                icon: const Icon(Icons.settings, color: AppColors.amber),
                onPressed: () => context.push('/profile/settings'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MarkAsReadButton extends StatelessWidget {
  const _MarkAsReadButton({required this.isLoading, required this.onPressed});

  final bool isLoading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: AppColors.amber,
      elevation: 8,
      shadowColor: AppColors.amber.withValues(alpha: 0.2),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
        side: BorderSide(
          color: AppColors.textPrimary.withValues(alpha: 0.3),
          width: 4,
        ),
      ),
      child: InkWell(
        onTap: isLoading ? null : onPressed,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isLoading)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.surfaceLight,
                  ),
                )
              else
                const Icon(
                  Icons.check_circle,
                  color: AppColors.surfaceLight,
                  size: 20,
                ),
              const SizedBox(width: 8),
              Text(
                AppStrings.markAsRead,
                style: textTheme.labelLarge?.copyWith(
                  color: AppColors.surfaceLight,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChapterProgressFooter extends StatelessWidget {
  const _ChapterProgressFooter({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final percent = (progress * 100).round();

    return DecoratedBox(
      decoration: BoxDecoration(
        color: KindlingColors.of(context).surface,
        border: Border(
          top: BorderSide(color: KindlingColors.of(context).card, width: 2),
        ),
        boxShadow: [
          BoxShadow(
            color: KindlingColors.of(
              context,
            ).textSecondary.withValues(alpha: 0.05),
            offset: const Offset(0, -4),
            blurRadius: 20,
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    AppStrings.chapterProgress,
                    style: textTheme.labelSmall?.copyWith(
                      color: KindlingColors.of(context).textSecondary,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '$percent%',
                    style: textTheme.bodyLarge?.copyWith(
                      color: KindlingColors.of(context).amberInk,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  height: 12,
                  decoration: BoxDecoration(
                    color: KindlingColors.of(context).card,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: KindlingColors.of(
                        context,
                      ).textSecondary.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: progress.clamp(0.0, 1.0),
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.streakOrange,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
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
