import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/kindling_colors.dart';
import '../../../core/theme/ledger_text.dart';
import '../../../core/widgets/keyboard_choice.dart';
import '../../../core/widgets/ledger/label_chip.dart';
import '../../../core/widgets/ledger/ledger_panel.dart';
import '../../../core/widgets/ledger/ledger_text_helpers.dart';
import '../../../core/widgets/ledger/now_box.dart';
import '../models/quiz_result.dart';
import '../models/story.dart';
import '../providers/quiz_results_provider.dart';
import '../providers/story_provider.dart';
import '../widgets/story_gate.dart';
import '../widgets/story_status.dart';

enum _OptionVisualState { normal, selected, correct, wrong }

/// The quiz of a live story. Nothing can be answered until its file loads.
class QuizScreen extends ConsumerWidget {
  const QuizScreen({super.key});

  static const headerRuleKey = Key('quiz-header-rule');

  /// Progress segment for question [index], from 0.
  static Key segmentKey(int index) => Key('quiz-segment-$index');

  /// Answer row by its letter, such as "A".
  static Key answerRowKey(String letter) => Key('quiz-answer-$letter');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = GoRouterState.of(context).pathParameters['id'] ?? '';
    return StoryGate(
      id: id,
      child: _QuizPage(id: id),
    );
  }
}

class _QuizPage extends ConsumerWidget {
  const _QuizPage({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(storyProvider(id))
        .when(
          data: (live) => _QuizBody(key: ValueKey(id), story: live.story),
          loading: () => StoryStatus.loading(id: id),
          error: (_, _) => StoryStatus.error(id: id),
        );
  }
}

class _QuizBody extends ConsumerStatefulWidget {
  const _QuizBody({required this.story, super.key});

  final Story story;

  @override
  ConsumerState<_QuizBody> createState() => _QuizBodyState();
}

class _QuizBodyState extends ConsumerState<_QuizBody> {
  int? _selectedIndex;
  int? _pressedIndex;

  /// Card that keeps its press dip briefly after a quick tap (KIN-42).
  int? _tapPulseIndex;
  Timer? _tapPulseTimer;
  bool _hasAnswered = false;
  int _questionIndex = 0;
  int _correctCount = 0;
  bool _finishing = false;
  String? _saveError;

  /// Around the answers. Tab skips it. It holds focus while they are locked,
  /// so the next Tab reaches the footer button.
  final _answersFocus = FocusNode(skipTraversal: true);
  final _nextFocus = FocusNode();

  List<StoryQuestion> get _questions => widget.story.questions;
  StoryQuestion get _question => _questions[_questionIndex];
  String get _storyId => '${widget.story.id}';

  @override
  void dispose() {
    _tapPulseTimer?.cancel();
    _answersFocus.dispose();
    _nextFocus.dispose();
    super.dispose();
  }

  void _onOptionTap(int index) {
    if (_hasAnswered) return;
    if (_answersFocus.hasFocus) _answersFocus.requestFocus();
    // A quick tap fires down, up and tap in one frame, so hold the dip
    // for one tap duration to make it visible.
    _tapPulseTimer?.cancel();
    _tapPulseTimer = Timer(_AnswerRow._tapDuration, () {
      if (mounted) setState(() => _tapPulseIndex = null);
    });
    setState(() {
      _tapPulseIndex = index;
      _selectedIndex = index;
      _pressedIndex = null;
      _hasAnswered = true;
      if (index == _question.correctIndex) _correctCount++;
    });
  }

  Future<void> _onNextQuestion() async {
    if (_finishing) return;
    if (_questionIndex < _questions.length - 1) {
      // The button is about to go. Only a keyboard reader has focus on it.
      if (_nextFocus.hasPrimaryFocus) _focusFirstAnswer();
      setState(() {
        _questionIndex++;
        _tapPulseTimer?.cancel();
        _tapPulseIndex = null;
        _selectedIndex = null;
        _pressedIndex = null;
        _hasAnswered = false;
      });
      return;
    }
    setState(() {
      _finishing = true;
      _saveError = null;
    });
    final storyId = _storyId;
    try {
      await ref
          .read(quizResultsProvider.notifier)
          .recordFinish(
            storyId: storyId,
            correctCount: _correctCount,
            questionCount: _questions.length,
          );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _finishing = false;
        _saveError = AppStrings.quizSaveError;
      });
      return;
    }
    if (!mounted) return;
    context.go('/completion/$storyId');
  }

  /// Once the next question's answers are unlocked.
  void _focusFirstAnswer() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      FocusTraversalPolicy.defaultTraversalRequestFocusCallback(
        _answersFocus.traversalDescendants.first,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      );
    });
  }

  _OptionVisualState _optionState(int index) {
    if (!_hasAnswered) {
      if (_pressedIndex == index || _selectedIndex == index) {
        return _OptionVisualState.selected;
      }
      return _OptionVisualState.normal;
    }

    if (index == _question.correctIndex) {
      return _OptionVisualState.correct;
    }
    if (index == _selectedIndex) {
      return _OptionVisualState.wrong;
    }
    return _OptionVisualState.normal;
  }

  bool get _isLastQuestion => _questionIndex == _questions.length - 1;

  /// The most XP finishing this quiz can still pay, counting unanswered
  /// questions as correct. Mirrors [QuizResultsNotifier.recordFinish].
  int _reachableXp(StoryQuizResult? previous) {
    final remaining = _questions.length - _questionIndex - 1;
    final best = _correctCount + remaining;
    final bestCorrect = previous == null || best > previous.correctCount
        ? best
        : previous.correctCount;
    final bestQuestions = previous == null || best > previous.correctCount
        ? _questions.length
        : previous.questionCount;
    final owed = xpForQuizFinish(
      correctCount: bestCorrect,
      questionCount: bestQuestions,
    );
    final already = previous?.xpAwarded ?? 0;
    return owed > already ? owed - already : 0;
  }

  @override
  Widget build(BuildContext context) {
    final colors = KindlingColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final previous = ref.watch(quizResultsProvider)[_storyId];

    return Scaffold(
      backgroundColor: colors.parchment,
      body: Column(
        children: [
          _QuizHeader(
            storyTitle: widget.story.title,
            current: _questionIndex + 1,
            total: _questions.length,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md + 2,
                AppSpacing.lg,
                AppSpacing.xl,
              ),
              children: [
                _ProgressSegments(
                  current: _questionIndex + 1,
                  total: _questions.length,
                ),
                const SizedBox(height: AppSpacing.xl - 4),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _question.question,
                        style: textTheme.headlineSmall?.copyWith(
                          fontSize: 24,
                          height: 31 / 24,
                          fontWeight: FontWeight.w600,
                          color: colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        _question.reference.toUpperCase(),
                        style: LedgerText.of(context).meta.copyWith(
                          color: colors.textSecondary,
                          letterSpacing: 12 * 0.06,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                LedgerPanel(
                  padding: EdgeInsets.zero,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.panel - 1),
                    child: Focus(
                      focusNode: _answersFocus,
                      includeSemantics: false,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (
                            var index = 0;
                            index < _question.options.length;
                            index++
                          )
                            _answerRow(index),
                        ],
                      ),
                    ),
                  ),
                ),
                if (_hasAnswered) ...[
                  const SizedBox(height: AppSpacing.md),
                  NowBox(
                    kicker: AppStrings.quizWhy,
                    text: AppStrings.quizWhyQuote(
                      _question.quote,
                      _question.reference,
                    ),
                    textStyle: GoogleFonts.lora(
                      fontSize: 15,
                      height: 22 / 15,
                      fontStyle: FontStyle.italic,
                      color: colors.textPrimary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (_hasAnswered)
            _QuizFooter(
              xp: _reachableXp(previous),
              upTo: !_isLastQuestion,
              retake: previous != null,
              buttonLabel: _isLastQuestion
                  ? AppStrings.finishQuiz
                  : AppStrings.nextQuestion,
              busy: _finishing,
              onPressed: _onNextQuestion,
              buttonFocus: _nextFocus,
              errorText: _saveError,
            ),
        ],
      ),
    );
  }

  Widget _answerRow(int index) {
    final letter = String.fromCharCode('A'.codeUnitAt(0) + index);
    return _AnswerRow(
      key: QuizScreen.answerRowKey(letter),
      letter: letter,
      answer: _question.options[index],
      first: index == 0,
      last: index == _question.options.length - 1,
      state: _optionState(index),
      wrongMessage: _optionState(index) == _OptionVisualState.wrong
          ? AppStrings.quizWrongMessage
          : null,
      onTapDown: _hasAnswered
          ? null
          : () => setState(() => _pressedIndex = index),
      onTapCancel: _hasAnswered
          ? null
          : () => setState(() => _pressedIndex = null),
      pressed:
          (!_hasAnswered && _pressedIndex == index) || _tapPulseIndex == index,
      onTap: _hasAnswered ? null : () => _onOptionTap(index),
    );
  }
}

/// Close button, mono "DAILY QUIZ · story title" kicker, mono "1 of 2" and a 1px
/// `rule` underneath.
class _QuizHeader extends StatelessWidget {
  const _QuizHeader({
    required this.storyTitle,
    required this.current,
    required this.total,
  });

  final String storyTitle;
  final int current;
  final int total;

  @override
  Widget build(BuildContext context) {
    final colors = KindlingColors.of(context);

    return Material(
      color: colors.parchment,
      child: SafeArea(
        bottom: false,
        child: DecoratedBox(
          key: QuizScreen.headerRuleKey,
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: colors.rule)),
          ),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpacing.xs,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: Row(
              children: [
                IconButton(
                  tooltip: AppStrings.closeTooltip,
                  icon: Icon(Icons.close, size: 20, color: colors.textPrimary),
                  onPressed: () => Navigator.maybePop(context),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Kicker(AppStrings.dailyQuizKicker(storyTitle)),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Semantics(
                  label: AppStrings.questionProgress(current, total),
                  excludeSemantics: true,
                  child: MetaText(AppStrings.quizPosition(current, total)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One 3px segment per question; amber for each one done or current.
class _ProgressSegments extends StatelessWidget {
  const _ProgressSegments({required this.current, required this.total});

  final int current;
  final int total;

  @override
  Widget build(BuildContext context) {
    final colors = KindlingColors.of(context);

    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
        child: Row(
          children: [
            for (var index = 0; index < total; index++) ...[
              if (index > 0) const SizedBox(width: AppSpacing.xs + 2),
              Expanded(
                child: SizedBox(
                  height: 3,
                  child: ColoredBox(
                    key: QuizScreen.segmentKey(index),
                    color: index < current
                        ? AppColors.amber
                        : colors.control(light: colors.rule),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A divided answer row: mono letter chip, the answer and, once answered, a
/// CORRECT or NOT QUITE chip. Color always comes with words.
class _AnswerRow extends StatelessWidget {
  const _AnswerRow({
    required this.letter,
    required this.answer,
    required this.state,
    required this.first,
    required this.last,
    this.wrongMessage,
    this.onTap,
    this.onTapDown,
    this.onTapCancel,
    this.pressed = false,
    super.key,
  });

  /// Press-down scale for the tap micro-interaction (KIN-42).
  static const double _pressedScale = 0.97;
  static const Duration _tapDuration = Duration(milliseconds: 150);
  static const double _minHeight = 52;
  static const double _barWidth = 3;

  final String letter;
  final String answer;
  final _OptionVisualState state;

  /// The first row has no top rule; the panel border is above it.
  final bool first;

  /// The end rows follow the panel's inner corners, so their outline shows.
  final bool last;
  final String? wrongMessage;
  final bool pressed;
  final VoidCallback? onTap;
  final VoidCallback? onTapDown;
  final VoidCallback? onTapCancel;

  @override
  Widget build(BuildContext context) {
    final colors = KindlingColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration = reduceMotion ? Duration.zero : _tapDuration;

    final tint = switch (state) {
      _OptionVisualState.correct => colors.amberWash,
      _OptionVisualState.selected => colors.card,
      _ => null,
    };
    final letterVariant = switch (state) {
      _OptionVisualState.correct => LabelChipVariant.positive,
      _OptionVisualState.wrong => LabelChipVariant.caution,
      _OptionVisualState.selected => LabelChipVariant.accent,
      _OptionVisualState.normal => LabelChipVariant.neutral,
    };

    const corner = Radius.circular(AppRadius.panel - 1);

    return Semantics(
      button: onTap != null,
      child: KeyboardChoice(
        onPick: onTap,
        borderRadius: BorderRadius.vertical(
          top: first ? corner : Radius.zero,
          bottom: last ? corner : Radius.zero,
        ),
        builder: (context, focusFill) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: onTapDown == null ? null : (_) => onTapDown!(),
          onTapUp: onTapDown == null ? null : (_) => onTapCancel?.call(),
          onTapCancel: onTapCancel,
          onTap: onTap,
          child: AnimatedScale(
            scale: pressed && !reduceMotion ? _pressedScale : 1.0,
            duration: duration,
            curve: Curves.easeOut,
            child: AnimatedContainer(
              duration: duration,
              curve: Curves.easeOut,
              constraints: const BoxConstraints(minHeight: _minHeight),
              decoration: BoxDecoration(
                color: KeyboardChoice.filled(tint, focusFill),
                border: first
                    ? null
                    : Border(top: BorderSide(color: colors.rule)),
              ),
              child: Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md + 2,
                      vertical: AppSpacing.md,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: LabelChip(letter, variant: letterVariant),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                answer,
                                style: textTheme.bodyLarge?.copyWith(
                                  fontSize: 15,
                                  height: 22 / 15,
                                  color: colors.textPrimary,
                                ),
                              ),
                              if (wrongMessage != null) ...[
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  wrongMessage!,
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: colors.textSecondary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (state == _OptionVisualState.correct ||
                            state == _OptionVisualState.wrong) ...[
                          const SizedBox(width: AppSpacing.sm),
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: state == _OptionVisualState.correct
                                ? const LabelChip(
                                    AppStrings.quizCorrect,
                                    variant: LabelChipVariant.positive,
                                  )
                                : const LabelChip(
                                    AppStrings.quizNotQuite,
                                    variant: LabelChipVariant.caution,
                                  ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (state == _OptionVisualState.correct)
                    PositionedDirectional(
                      start: 0,
                      top: 0,
                      bottom: 0,
                      width: _barWidth,
                      child: ColoredBox(color: colors.positiveInk),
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

/// Pinned footer: a mono XP line and the primary Next question (or Finish
/// quiz) button, with a save error above them when a finish fails.
class _QuizFooter extends StatelessWidget {
  const _QuizFooter({
    required this.xp,
    required this.upTo,
    required this.retake,
    required this.buttonLabel,
    required this.busy,
    required this.onPressed,
    required this.buttonFocus,
    this.errorText,
  });

  final int xp;
  final bool upTo;
  final bool retake;
  final String buttonLabel;
  final bool busy;
  final Future<void> Function() onPressed;
  final FocusNode buttonFocus;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final colors = KindlingColors.of(context);
    final meta = LedgerText.of(
      context,
    ).meta.copyWith(color: colors.textSecondary);

    final xpLine = xp == 0
        ? Text(AppStrings.retakeAlreadyEarned, style: meta)
        : Text.rich(
            TextSpan(
              children: [
                if (upTo) const TextSpan(text: AppStrings.quizXpUpTo),
                TextSpan(
                  text: AppStrings.quizXpAmount(xp),
                  style: meta.copyWith(color: colors.amberInk),
                ),
                TextSpan(
                  text: retake
                      ? AppStrings.quizXpRetake
                      : AppStrings.quizXpFirstTry,
                ),
              ],
            ),
            style: meta,
          );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.parchment,
        border: Border(top: BorderSide(color: colors.rule)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (errorText != null) ...[
                Text(
                  errorText!,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: colors.cautionInk),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              Row(
                children: [
                  Expanded(child: xpLine),
                  const SizedBox(width: AppSpacing.md),
                  FilledButton(
                    focusNode: buttonFocus,
                    onPressed: busy ? null : () => onPressed(),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.amber,
                      foregroundColor: AppColors.surfaceLight,
                      disabledBackgroundColor: busy ? AppColors.amber : null,
                      disabledForegroundColor: busy
                          ? AppColors.surfaceLight
                          : null,
                      minimumSize: const Size(0, 48),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg + 4,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.control),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(buttonLabel),
                        const SizedBox(width: AppSpacing.sm),
                        const Icon(Icons.arrow_forward, size: 18),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
