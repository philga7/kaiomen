import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/kindling_colors.dart';
import '../providers/quiz_results_provider.dart';

/// Placeholder questions until a story catalog exists.
abstract final class _QuizPlaceholder {
  static const List<_SampleQuestion> questions = [
    _SampleQuestion(
      text: AppStrings.quizQuestion1,
      reference: AppStrings.quizQuestion1Reference,
      options: [
        _QuizOption(label: 'A', text: AppStrings.quizOptionDove),
        _QuizOption(label: 'B', text: AppStrings.quizOptionFire),
        _QuizOption(label: 'C', text: AppStrings.quizOptionCloud),
        _QuizOption(label: 'D', text: AppStrings.quizOptionAngel),
      ],
      correctIndex: 0,
      explanation: AppStrings.quizQuestion1Explanation,
      wrongMessage: AppStrings.quizWrongMessage,
    ),
    _SampleQuestion(
      text: AppStrings.quizQuestion2,
      reference: AppStrings.quizQuestion2Reference,
      options: [
        _QuizOption(label: 'A', text: AppStrings.quizOptionPeter),
        _QuizOption(label: 'B', text: AppStrings.quizOptionJohn),
        _QuizOption(label: 'C', text: AppStrings.quizOptionAndrew),
        _QuizOption(label: 'D', text: AppStrings.quizOptionJames),
      ],
      correctIndex: 1,
      explanation: AppStrings.quizQuestion2Explanation,
      wrongMessage: AppStrings.quizWrongMessage,
    ),
  ];
}

class _SampleQuestion {
  const _SampleQuestion({
    required this.text,
    required this.reference,
    required this.options,
    required this.correctIndex,
    required this.explanation,
    required this.wrongMessage,
  });

  final String text;
  final String reference;
  final List<_QuizOption> options;
  final int correctIndex;
  final String explanation;
  final String wrongMessage;
}

class _QuizOption {
  const _QuizOption({required this.label, required this.text});

  final String label;
  final String text;
}

enum _OptionVisualState { normal, selected, correct, wrong }

class QuizScreen extends ConsumerStatefulWidget {
  const QuizScreen({super.key});

  @override
  ConsumerState<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends ConsumerState<QuizScreen> {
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

  List<_SampleQuestion> get _questions => _QuizPlaceholder.questions;
  _SampleQuestion get _question => _questions[_questionIndex];

  @override
  void dispose() {
    _tapPulseTimer?.cancel();
    super.dispose();
  }

  void _onOptionTap(int index) {
    if (_hasAnswered) return;
    // A quick tap fires down, up and tap in one frame, so hold the dip
    // for one tap duration to make it visible.
    _tapPulseTimer?.cancel();
    _tapPulseTimer = Timer(_AnswerOptionCard._tapDuration, () {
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
    final storyId = GoRouterState.of(context).pathParameters['id'] ?? '1';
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

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: KindlingColors.of(context).parchment,
      appBar: AppBar(
        backgroundColor: KindlingColors.of(context).parchment,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          tooltip: AppStrings.closeTooltip,
          icon: const Icon(Icons.close, color: AppColors.amber),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: Text(
          AppStrings.dailyQuizTitle,
          style: textTheme.titleMedium?.copyWith(
            color: KindlingColors.of(context).amberInk,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.5,
          ),
        ),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2),
          child: Container(height: 2, color: KindlingColors.of(context).card),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
              children: [
                _ProgressSection(
                  current: _questionIndex + 1,
                  total: _questions.length,
                ),
                const SizedBox(height: 40),
                Text(
                  _question.text,
                  style: textTheme.headlineSmall?.copyWith(
                    color: KindlingColors.of(context).textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _question.reference,
                  style: textTheme.bodyMedium?.copyWith(
                    color: KindlingColors.of(context).textSecondary,
                    fontStyle: FontStyle.italic,
                  ),
                ),
                const SizedBox(height: 32),
                ...List.generate(_question.options.length, (index) {
                  final option = _question.options[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: _AnswerOptionCard(
                      option: option,
                      state: _optionState(index),
                      explanation: index == _question.correctIndex
                          ? _question.explanation
                          : null,
                      wrongMessage:
                          index == _selectedIndex &&
                              _hasAnswered &&
                              index != _question.correctIndex
                          ? _question.wrongMessage
                          : null,
                      onTapDown: _hasAnswered
                          ? null
                          : () => setState(() => _pressedIndex = index),
                      onTapCancel: _hasAnswered
                          ? null
                          : () => setState(() => _pressedIndex = null),
                      pressed:
                          (!_hasAnswered && _pressedIndex == index) ||
                          _tapPulseIndex == index,
                      onTap: _hasAnswered ? null : () => _onOptionTap(index),
                    ),
                  );
                }),
              ],
            ),
          ),
          if (_hasAnswered)
            _NextQuestionBar(onPressed: _onNextQuestion, errorText: _saveError),
        ],
      ),
    );
  }
}

class _ProgressSection extends StatelessWidget {
  const _ProgressSection({required this.current, required this.total});

  final int current;
  final int total;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              AppStrings.questionProgress(current, total),
              style: textTheme.labelSmall?.copyWith(
                color: KindlingColors.of(context).textSecondary,
                letterSpacing: 2,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Icon(
              Icons.local_fire_department,
              color: AppColors.streakOrange,
              size: 24,
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: List.generate(total, (index) {
            final isActive = index < current;
            final isCurrent = index == current - 1;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: index < total - 1 ? 8 : 0),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  height: 12,
                  decoration: BoxDecoration(
                    color: isActive || isCurrent
                        ? AppColors.streakOrange
                        : KindlingColors.of(context).card,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _AnswerOptionCard extends StatelessWidget {
  const _AnswerOptionCard({
    required this.option,
    required this.state,
    this.explanation,
    this.wrongMessage,
    this.onTap,
    this.onTapDown,
    this.onTapCancel,
    this.pressed = false,
  });

  /// Press-down scale for the tap micro-interaction (KIN-42).
  static const double _pressedScale = 0.97;
  static const Duration _tapDuration = Duration(milliseconds: 150);

  final _QuizOption option;
  final bool pressed;
  final _OptionVisualState state;
  final String? explanation;
  final String? wrongMessage;
  final VoidCallback? onTap;
  final VoidCallback? onTapDown;
  final VoidCallback? onTapCancel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    final borderColor = switch (state) {
      _OptionVisualState.selected => AppColors.amber,
      _OptionVisualState.correct => AppColors.correctGreen,
      _OptionVisualState.wrong => AppColors.wrongRose,
      _OptionVisualState.normal => KindlingColors.of(context).card,
    };

    final backgroundColor = switch (state) {
      _OptionVisualState.selected => AppColors.amber.withValues(alpha: 0.08),
      _OptionVisualState.correct => AppColors.correctGreen.withValues(
        alpha: 0.08,
      ),
      _OptionVisualState.wrong => AppColors.wrongRose.withValues(alpha: 0.25),
      _OptionVisualState.normal => KindlingColors.of(context).surface,
    };

    final labelColor = switch (state) {
      _OptionVisualState.selected => AppColors.amber,
      _OptionVisualState.correct => AppColors.correctGreen,
      _OptionVisualState.wrong => KindlingColors.of(context).textPrimary,
      _OptionVisualState.normal => KindlingColors.of(context).textSecondary,
    };

    final textColor = switch (state) {
      _OptionVisualState.correct => AppColors.correctGreen,
      _ => KindlingColors.of(context).textPrimary,
    };

    return GestureDetector(
      onTapDown: onTapDown == null ? null : (_) => onTapDown!(),
      onTapUp: onTapDown == null ? null : (_) => onTapCancel?.call(),
      onTapCancel: onTapCancel,
      onTap: onTap,
      child: AnimatedScale(
        scale: pressed ? _pressedScale : 1.0,
        duration: _tapDuration,
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: _tapDuration,
          curve: Curves.easeOut,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor, width: 2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    option.label,
                    style: textTheme.labelLarge?.copyWith(
                      color: labelColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      option.text,
                      style: textTheme.bodyLarge?.copyWith(
                        color: textColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  if (state == _OptionVisualState.correct)
                    const Icon(
                      Icons.check_circle,
                      color: AppColors.correctGreen,
                      size: 24,
                    ),
                ],
              ),
              if (explanation != null &&
                  state == _OptionVisualState.correct) ...[
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.only(left: 28),
                  child: Text(
                    explanation!,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.correctGreen,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ],
              if (wrongMessage != null) ...[
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.only(left: 28),
                  child: Text(
                    wrongMessage!,
                    style: textTheme.bodyMedium?.copyWith(
                      color: KindlingColors.of(context).textSecondary,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _NextQuestionBar extends StatelessWidget {
  const _NextQuestionBar({required this.onPressed, this.errorText});

  final Future<void> Function() onPressed;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: KindlingColors.of(context).parchment,
        border: Border(
          top: BorderSide(color: KindlingColors.of(context).card, width: 2),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
          child: Column(
            children: [
              if (errorText != null) ...[
                Text(
                  errorText!,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.wrongRose,
                  ),
                ),
                const SizedBox(height: 12),
              ],
              FilledButton(
                onPressed: () {
                  onPressed();
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.amber,
                  foregroundColor: AppColors.surfaceLight,
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      AppStrings.nextQuestion,
                      style: textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.arrow_forward, size: 20),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
