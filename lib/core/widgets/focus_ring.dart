import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:kindling/core/theme/app_colors.dart';
import 'package:kindling/core/theme/app_spacing.dart';

bool _isDark(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

/// Whether the reader is on a keyboard or mouse, not touch.
bool get _showsFocus =>
    FocusManager.instance.highlightMode == FocusHighlightMode.traditional;

/// Draws the line just inside [bounds].
void _paintRing(Canvas canvas, RRect bounds) => canvas.drawRRect(
  bounds.deflate(FocusRing.width / 2),
  Paint()
    ..color = AppColors.amberLight
    ..style = PaintingStyle.stroke
    ..strokeWidth = FocusRing.width,
);

/// In dark, a 2px outline over [child] while something in it has keyboard
/// focus (KIN-47). Light draws nothing: its stronger focus fill is enough.
///
/// Adds no tab stop and no semantics, and takes no room.
class FocusRing extends StatefulWidget {
  const FocusRing({
    required this.child,
    this.borderRadius = BorderRadius.zero,
    this.outside = false,
    this.inset = EdgeInsets.zero,
    super.key,
  });

  static const double width = 2;

  final Widget child;

  /// The child's own corner radius.
  final BorderRadius borderRadius;

  /// Draws around the child instead of over its edge, for a child that can be
  /// amber itself. Nothing above may clip it.
  final bool outside;

  /// Pulls sides in from where they would be, such as one that a neighbor
  /// covers.
  final EdgeInsets inset;

  @override
  State<FocusRing> createState() => _FocusRingState();
}

class _FocusRingState extends State<FocusRing> {
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addHighlightModeListener(_onModeChange);
  }

  @override
  void dispose() {
    FocusManager.instance.removeHighlightModeListener(_onModeChange);
    super.dispose();
  }

  void _onModeChange(FocusHighlightMode _) {
    if (_focused) setState(() {});
  }

  void _onFocusChange(bool focused) {
    setState(() => _focused = focused);
    if (!focused || !widget.outside || !_isDark(context) || !_showsFocus) {
      return;
    }
    // Tab scrolls the child to the very edge of the view, which would cut the
    // outline off. A child that is off screen stays there: the browser gives
    // focus back when the reader returns to the tab, wherever they scrolled.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final box = context.findRenderObject()! as RenderBox;
      final view = Scrollable.maybeOf(context)?.context.findRenderObject();
      if (view is! RenderBox) return;
      final visible = (Offset.zero & view.size).inflate(0.5);
      final child = MatrixUtils.transformRect(
        box.getTransformTo(view),
        Offset.zero & box.size,
      );
      if (!visible.contains(child.topLeft) ||
          !visible.contains(child.bottomRight)) {
        return;
      }
      box.showOnScreen(rect: (Offset.zero & box.size).inflate(FocusRing.width));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      includeSemantics: false,
      onFocusChange: _onFocusChange,
      child: CustomPaint(
        foregroundPainter: _focused && _isDark(context) && _showsFocus
            ? _RingPainter(widget.borderRadius, widget.outside, widget.inset)
            : null,
        child: widget.child,
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.borderRadius, this.outside, this.inset);

  final BorderRadius borderRadius;
  final bool outside;
  final EdgeInsets inset;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = borderRadius.toRRect(Offset.zero & size);
    final ring = outside ? bounds.inflate(FocusRing.width) : bounds;
    _paintRing(
      canvas,
      RRect.fromRectAndCorners(
        inset.deflateRect(ring.outerRect),
        topLeft: ring.tlRadius,
        topRight: ring.trRadius,
        bottomLeft: ring.blRadius,
        bottomRight: ring.brRadius,
      ),
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.borderRadius != borderRadius ||
      old.outside != outside ||
      old.inset != inset;
}

/// In dark, outlines whatever has keyboard focus inside [child], for Flutter's
/// own controls that no theme or [FocusRing] can reach, such as the time
/// picker's (KIN-47).
///
/// Buttons and text fields outline themselves, so they are skipped.
class FocusRingLayer extends StatefulWidget {
  const FocusRingLayer({required this.child, super.key});

  final Widget child;

  @override
  State<FocusRingLayer> createState() => _FocusRingLayerState();
}

/// Where to draw, in the layer's coordinates. [clip] is the visible part of
/// the scroll views around the control.
typedef _Target = ({Rect rect, Rect clip});

class _FocusRingLayerState extends State<FocusRingLayer> {
  final _target = ValueNotifier<_Target?>(null);
  bool _dark = false;
  bool _measuring = false;

  @override
  void initState() {
    super.initState();
    FocusManager.instance
      ..addListener(_onFocusChange)
      ..addHighlightModeListener(_onModeChange);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _dark = _isDark(context);
    _measureAfterFrame();
  }

  @override
  void dispose() {
    FocusManager.instance
      ..removeListener(_onFocusChange)
      ..removeHighlightModeListener(_onModeChange);
    _target.dispose();
    super.dispose();
  }

  void _onModeChange(FocusHighlightMode _) => _onFocusChange();

  void _onFocusChange() {
    if (_dark) SchedulerBinding.instance.ensureVisualUpdate();
  }

  /// Measures after every frame in dark, so the outline follows scrolling and
  /// resizing. This never asks for a frame itself.
  void _measureAfterFrame() {
    if (_measuring || !_dark) return;
    _measuring = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _measuring = false;
      if (!mounted) return;
      _target.value = _dark && _showsFocus ? _measure() : null;
      _measureAfterFrame();
    });
  }

  _Target? _measure() {
    final node = FocusManager.instance.primaryFocus;
    final focused = node?.context;
    if (node == null || node is FocusScopeNode) return null;
    if (focused == null || !focused.mounted || !_needsRing(focused)) {
      return null;
    }
    final box = focused.findRenderObject();
    if (box is! RenderBox || !box.hasSize || box.size.isEmpty) return null;

    final layer = context.findRenderObject()! as RenderBox;
    Rect toLayer(Rect global) => Rect.fromPoints(
      layer.globalToLocal(global.topLeft),
      layer.globalToLocal(global.bottomRight),
    );

    var clip = Rect.largest;
    var scrollable = focused.findAncestorStateOfType<ScrollableState>();
    while (scrollable != null) {
      final view = scrollable.context.findRenderObject()! as RenderBox;
      final visible = view.localToGlobal(Offset.zero) & view.size;
      // Room for the outline of a control at the edge of the view.
      clip = clip.intersect(
        toLayer(visible).inflate(_LayerPainter.gap + FocusRing.width),
      );
      scrollable = scrollable.context
          .findAncestorStateOfType<ScrollableState>();
    }
    return (rect: toLayer(node.rect), clip: clip);
  }

  /// Whether [focused] is inside this layer and does not outline itself.
  bool _needsRing(BuildContext focused) {
    bool outlinesItself(Widget widget) =>
        widget is ButtonStyleButton || widget is TextField;

    if (outlinesItself(focused.widget)) return false;
    var inside = false;
    focused.visitAncestorElements((element) {
      inside = element == context;
      return !inside && !outlinesItself(element.widget);
    });
    return inside;
  }

  @override
  Widget build(BuildContext context) {
    // The same tree in light, so a theme change keeps the child's state.
    return CustomPaint(
      foregroundPainter: _dark ? _LayerPainter(_target) : null,
      child: widget.child,
    );
  }
}

class _LayerPainter extends CustomPainter {
  _LayerPainter(this.target) : super(repaint: target);

  /// Between the control and its outline, which is the same color as a
  /// selected control.
  static const double gap = 2;

  final ValueNotifier<_Target?> target;

  @override
  void paint(Canvas canvas, Size size) {
    final target = this.target.value;
    if (target == null || target.clip.isEmpty) return;
    canvas
      ..save()
      ..clipRect(target.clip);
    _paintRing(
      canvas,
      RRect.fromRectAndRadius(
        target.rect,
        const Radius.circular(AppRadius.inner),
      ).inflate(gap + FocusRing.width),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LayerPainter old) => old.target != target;
}
