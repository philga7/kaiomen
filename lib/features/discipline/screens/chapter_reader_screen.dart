import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../providers/chapter_reader_provider.dart';

/// Placeholder WEB chapter text until bundled JSON assets are wired.
abstract final class _ChapterReaderPlaceholder {
  static const List<_Verse> mark5Verses = [
    _Verse(
      number: 1,
      text: 'They went across the lake to the region of the Gerasenes.',
    ),
    _Verse(
      number: 2,
      text:
          'When Jesus got out of the boat, a man with an impure spirit came '
          'from the tombs to meet him.',
    ),
    _Verse(
      number: 3,
      text:
          'This man lived in the tombs, and no one could bind him anymore, '
          'not even with a chain.',
    ),
    _Verse(
      number: 4,
      text:
          'For he had often been chained hand and foot, but he tore the chains '
          'apart and broke the irons on his feet. No one was strong enough to '
          'subdue him.',
    ),
    _Verse(
      number: 5,
      text:
          'Night and day among the tombs and in the hills he would cry out and '
          'cut himself with stones.',
    ),
    _Verse(
      number: 6,
      text:
          'When he saw Jesus from a distance, he ran and fell on his knees in '
          'front of him.',
    ),
    _Verse(
      number: 7,
      text:
          'He shouted at the top of his voice, "What do you want with me, '
          'Jesus, Son of the Most High God? In God\'s name don\'t torture me!"',
    ),
    _Verse(
      number: 8,
      text:
          'For Jesus had said to him, "Come out of this man, you impure spirit!"',
    ),
    _Verse(
      number: 9,
      text:
          'Then Jesus asked him, "What is your name?" "My name is Legion," he '
          'replied, "for we are many."',
    ),
    _Verse(
      number: 10,
      text:
          'And he begged Jesus again and again not to send them out of the area.',
    ),
    _Verse(
      number: 11,
      text: 'A large herd of pigs was feeding on the nearby hillside.',
    ),
    _Verse(
      number: 12,
      text:
          'The demons begged Jesus, "Send us among the pigs; allow us to go '
          'into them."',
    ),
  ];
}

class _Verse {
  const _Verse({required this.number, required this.text});

  final int number;
  final String text;
}

class ChapterReaderScreen extends StatelessWidget {
  const ChapterReaderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final book = GoRouterState.of(context).pathParameters['book'] ?? 'mark';
    final chapter = GoRouterState.of(context).pathParameters['chapter'] ?? '5';

    return _ChapterReaderBody(
      book: book,
      chapter: chapter,
      verses: _ChapterReaderPlaceholder.mark5Verses,
    );
  }
}

class _ChapterReaderBody extends ConsumerStatefulWidget {
  const _ChapterReaderBody({
    required this.book,
    required this.chapter,
    required this.verses,
  });

  final String book;
  final String chapter;
  final List<_Verse> verses;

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

  String get _chapterTitle {
    final bookName = widget.book.isEmpty
        ? widget.book
        : '${widget.book[0].toUpperCase()}${widget.book.substring(1)}';
    return '$bookName ${widget.chapter}';
  }

  Future<void> _handleMarkAsRead() async {
    final success = await ref.read(chapterReaderProvider.notifier).markAsRead();
    if (success && mounted) {
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMarkingRead = ref.watch(chapterReaderProvider).isMarkingRead;

    return Scaffold(
      backgroundColor: AppColors.parchment,
      body: Stack(
        children: [
          Column(
            children: [
              _ChapterReaderAppBar(chapterTitle: _chapterTitle),
              Expanded(
                child: ListView(
                  controller: _scrollController,
                  padding: EdgeInsets.fromLTRB(
                    24,
                    32,
                    24,
                    _footerHeight + 80,
                  ),
                  children: widget.verses
                      .map(
                        (verse) => Padding(
                          padding: const EdgeInsets.only(bottom: 32),
                          child: _PassageVerse(verse: verse),
                        ),
                      )
                      .toList(),
                ),
              ),
            ],
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: _footerHeight + 16,
            child: IgnorePointer(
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

class _ChapterReaderAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _ChapterReaderAppBar({required this.chapterTitle});

  final String chapterTitle;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: AppColors.parchment.withValues(alpha: 0.95),
      child: SafeArea(
        bottom: false,
        child: Container(
          height: kToolbarHeight,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.cardLight)),
          ),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(
                  Icons.arrow_back_ios_new,
                  color: AppColors.amber,
                  size: 20,
                ),
                onPressed: () => Navigator.maybePop(context),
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
                          'THE DISCIPLINE',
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
                icon: const Icon(Icons.settings, color: AppColors.amber),
                onPressed: () => context.push('/settings'),
              ),
            ],
          ),
        ),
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
    final passageStyle = textTheme.bodyLarge?.copyWith(
      color: AppColors.textPrimary,
      fontWeight: FontWeight.w400,
      height: 1.6,
      fontSize: 20,
    );
    final verseNumberStyle = textTheme.labelLarge?.copyWith(
      color: AppColors.amber,
      fontWeight: FontWeight.bold,
    );

    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: '${verse.number} ', style: verseNumberStyle),
          TextSpan(text: verse.text, style: passageStyle),
        ],
      ),
    );
  }
}

class _MarkAsReadButton extends StatelessWidget {
  const _MarkAsReadButton({
    required this.isLoading,
    required this.onPressed,
  });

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
                'Mark as Read',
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
        color: AppColors.surfaceLight,
        border: Border(
          top: BorderSide(color: AppColors.cardLight, width: 2),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.textSecondary.withValues(alpha: 0.05),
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
                    'CHAPTER PROGRESS',
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.textSecondary,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '$percent%',
                    style: textTheme.bodyLarge?.copyWith(
                      color: AppColors.amber,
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
                    color: AppColors.cardLight,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: AppColors.textSecondary.withValues(alpha: 0.2),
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
