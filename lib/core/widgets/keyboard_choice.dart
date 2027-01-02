import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kindling/core/widgets/focus_ring.dart';

/// Lets the keyboard reach a choice drawn with its own gesture detector:
/// Tab stops on it, Enter or Space picks it, and it shows focus (KIN-211).
///
/// Touch and screen reader names and roles are left to the child.
class KeyboardChoice extends StatefulWidget {
  const KeyboardChoice({
    required this.onPick,
    required this.builder,
    this.borderRadius = BorderRadius.zero,
    this.ringOutside = false,
    super.key,
  });

  /// Null while the choice is locked, when it takes no focus.
  final VoidCallback? onPick;

  /// [focusFill] is the theme's focus color while keyboard focus should show,
  /// else null. The child puts it on its own background with [filled], under
  /// its text, because an opaque child would hide an ink highlight.
  final Widget Function(BuildContext context, Color? focusFill) builder;

  /// As in [FocusRing].
  final BorderRadius borderRadius;

  /// As [FocusRing.outside].
  final bool ringOutside;

  /// [color] with [focusFill] over it.
  static Color? filled(Color? color, Color? focusFill) => focusFill == null
      ? color
      : Color.alphaBlend(focusFill, color ?? Colors.transparent);

  @override
  State<KeyboardChoice> createState() => _KeyboardChoiceState();
}

class _KeyboardChoiceState extends State<KeyboardChoice> {
  bool _showFocus = false;

  /// Enter on the web sends [ButtonActivateIntent]; Space, and Enter
  /// elsewhere, send [ActivateIntent].
  late final Map<Type, Action<Intent>> _actions = {
    ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: _pick),
    ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(onInvoke: _pick),
  };

  Object? _pick(Intent _) {
    widget.onPick?.call();
    return null;
  }

  static final _pickKeys = {
    LogicalKeyboardKey.enter,
    LogicalKeyboardKey.numpadEnter,
    LogicalKeyboardKey.space,
  };

  /// Swallows the repeats of a held key, so holding Enter on a button that
  /// moves focus here doesn't also pick this choice.
  static KeyEventResult _ignoreHeldKey(FocusNode _, KeyEvent event) =>
      event is KeyRepeatEvent && _pickKeys.contains(event.logicalKey)
      ? KeyEventResult.handled
      : KeyEventResult.ignored;

  @override
  Widget build(BuildContext context) {
    return FocusRing(
      borderRadius: widget.borderRadius,
      outside: widget.ringOutside,
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        includeSemantics: false,
        onKeyEvent: _ignoreHeldKey,
        child: FocusableActionDetector(
          enabled: widget.onPick != null,
          actions: _actions,
          onShowFocusHighlight: (show) => setState(() => _showFocus = show),
          child: widget.builder(
            context,
            _showFocus ? Theme.of(context).focusColor : null,
          ),
        ),
      ),
    );
  }
}
