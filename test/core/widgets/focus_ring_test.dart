import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderCustomPaint;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/core/theme/app_colors.dart';
import 'package:kindling/core/widgets/focus_ring.dart';

/// A plain theme is enough: only its brightness matters here.
Future<void> _pump(WidgetTester tester, Widget body, {bool dark = true}) =>
    tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(brightness: dark ? Brightness.dark : Brightness.light),
        themeAnimationDuration: Duration.zero,
        home: Scaffold(body: body),
      ),
    );

Future<void> _tab(WidgetTester tester) async {
  await tester.sendKeyEvent(LogicalKeyboardKey.tab);
  await tester.pumpAndSettle();
}

/// The outlines painted by the ring or layer of type [T].
List<RRect> _rings<T extends Widget>(WidgetTester tester) {
  final paint = tester.renderObject<RenderCustomPaint>(
    find
        .descendant(of: find.byType(T), matching: find.byType(CustomPaint))
        .first,
  );
  final rings = <RRect>[];
  final painter = paint.foregroundPainter;
  if (painter == null) return rings;
  final canvas = TestRecordingCanvas();
  painter.paint(canvas, paint.size);
  for (final call in canvas.invocations) {
    if (call.invocation.memberName != #drawRRect) continue;
    final args = call.invocation.positionalArguments;
    final line = args[1] as Paint;
    expect(line.color, isSameColorAs(AppColors.amberLight));
    expect(line.strokeWidth, 2);
    rings.add(args[0] as RRect);
  }
  return rings;
}

Widget _box(Key key, {VoidCallback? onTap}) => InkWell(
  key: key,
  onTap: onTap ?? () {},
  child: const SizedBox(width: 100, height: 40),
);

const _a = Key('a');
const _b = Key('b');

void main() {
  group('FocusRing', () {
    testWidgets('inside and outside geometry, following the corners', (
      tester,
    ) async {
      for (final outside in [false, true]) {
        await _pump(
          tester,
          Center(
            child: FocusRing(
              key: ValueKey(outside),
              borderRadius: BorderRadius.circular(8),
              outside: outside,
              child: _box(_a),
            ),
          ),
        );
        expect(_rings<FocusRing>(tester), isEmpty);
        await _tab(tester);
        final edge = RRect.fromLTRBR(0, 0, 100, 40, const Radius.circular(8));
        expect(_rings<FocusRing>(tester), [
          outside ? edge.inflate(1) : edge.deflate(1),
        ]);
      }
    });

    testWidgets('comes and goes with the input mode, and light has none', (
      tester,
    ) async {
      final ring = Center(child: FocusRing(child: _box(_a)));
      await _pump(tester, ring);
      await _tab(tester);
      expect(_rings<FocusRing>(tester), hasLength(1));

      await tester.tapAt(const Offset(1, 1));
      await tester.pumpAndSettle();
      expect(_rings<FocusRing>(tester), isEmpty);

      await tester.sendKeyEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pumpAndSettle();
      expect(_rings<FocusRing>(tester), hasLength(1));

      final focused = FocusManager.instance.primaryFocus;
      await _pump(tester, ring, dark: false);
      expect(FocusManager.instance.primaryFocus, focused);
      expect(_rings<FocusRing>(tester), isEmpty);
    });

    testWidgets('getting focus back never scrolls to a control off screen', (
      tester,
    ) async {
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await _pump(
        tester,
        SingleChildScrollView(
          controller: scroll,
          child: Column(
            children: [
              const SizedBox(height: 1000),
              FocusRing(outside: true, child: _box(_a)),
              const SizedBox(height: 1000),
            ],
          ),
        ),
      );
      await _tab(tester);
      final node = FocusManager.instance.primaryFocus!;
      // Tab brings the control in, with room for its outline.
      expect(tester.getRect(find.byKey(_a)).bottom, 598);

      // The browser takes focus away and gives it back.
      scroll.jumpTo(0);
      node.unfocus();
      await tester.pumpAndSettle();
      node.requestFocus();
      await tester.pumpAndSettle();
      expect(_rings<FocusRing>(tester), hasLength(1));
      expect(scroll.offset, 0);
    });

    testWidgets('adds no tab stop and no semantics', (tester) async {
      final semantics = tester.ensureSemantics();
      Widget body({required bool ringed}) => Column(
        children: [
          for (final key in [_a, _b])
            ringed ? FocusRing(child: _box(key)) : _box(key),
        ],
      );
      String tree() => tester
          .getSemantics(find.byType(Scaffold))
          .toStringDeep()
          .replaceAll(RegExp(r'#\d+'), '');

      await _pump(tester, body(ringed: false));
      final plain = tree();
      await _pump(tester, const SizedBox());
      await _pump(tester, body(ringed: true));
      expect(tree(), plain);

      for (final key in [_a, _b]) {
        await _tab(tester);
        expect(
          FocusManager.instance.primaryFocus!.rect,
          tester.getRect(find.byKey(key)),
        );
      }
      semantics.dispose();
    });
  });

  group('FocusRingLayer', () {
    testWidgets('outlines only what does not outline itself', (tester) async {
      await _pump(
        tester,
        Column(
          children: [
            FocusRingLayer(
              child: Column(
                children: [
                  _box(_a),
                  TextButton(onPressed: () {}, child: const Text('text')),
                  IconButton(onPressed: () {}, icon: const Icon(Icons.add)),
                  const TextField(),
                ],
              ),
            ),
            _box(_b),
          ],
        ),
      );

      await _tab(tester);
      final layer = tester.getTopLeft(find.byType(FocusRingLayer));
      final control = tester.getRect(find.byKey(_a)).shift(-layer);
      // 2px clear of the control, then the 2px line.
      expect(
        _rings<FocusRingLayer>(tester).single.outerRect,
        control.inflate(3),
      );

      // The two buttons, the field, then the control outside the layer.
      for (var i = 0; i < 4; i++) {
        await _tab(tester);
        expect(_rings<FocusRingLayer>(tester), isEmpty, reason: 'stop $i');
      }
      expect(
        FocusManager.instance.primaryFocus!.rect,
        tester.getRect(find.byKey(_b)),
      );
    });

    testWidgets('follows scrolling and stays inside the scroll view', (
      tester,
    ) async {
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await _pump(
        tester,
        FocusRingLayer(
          child: Padding(
            padding: const EdgeInsets.only(top: 100),
            child: SingleChildScrollView(
              controller: scroll,
              child: Column(children: [_box(_a), const SizedBox(height: 3000)]),
            ),
          ),
        ),
      );
      await _tab(tester);
      final before = _rings<FocusRingLayer>(tester).single;

      scroll.jumpTo(20);
      await tester.pumpAndSettle();
      expect(
        _rings<FocusRingLayer>(tester).single,
        before.shift(const Offset(0, -20)),
      );
      expect(
        find.byType(FocusRingLayer),
        paints..something(
          (method, arguments) =>
              method == #clipRect &&
              // The scroll view and 4px around it.
              arguments.first == const Rect.fromLTRB(-4, 96, 104, 604),
        ),
      );

      scroll.jumpTo(500);
      await tester.pumpAndSettle();
      // Above the clip, so nothing shows.
      expect(_rings<FocusRingLayer>(tester).single.bottom, lessThan(96));
    });

    testWidgets('light draws nothing, and switching keeps the child', (
      tester,
    ) async {
      final layer = FocusRingLayer(child: Center(child: _box(_a)));
      await _pump(tester, layer, dark: false);
      await _tab(tester);
      expect(_rings<FocusRingLayer>(tester), isEmpty);

      final focused = FocusManager.instance.primaryFocus;
      await _pump(tester, layer);
      await tester.pumpAndSettle();
      expect(FocusManager.instance.primaryFocus, focused);
      expect(_rings<FocusRingLayer>(tester), hasLength(1));

      await _pump(tester, layer, dark: false);
      await tester.pumpAndSettle();
      expect(_rings<FocusRingLayer>(tester), isEmpty);
    });

    testWidgets('can go away while it is drawing', (tester) async {
      await _pump(tester, FocusRingLayer(child: _box(_a)));
      await _tab(tester);
      await _pump(tester, _box(_b));
      await _tab(tester);
      await tester.tapAt(const Offset(300, 300));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(tester.binding.hasScheduledFrame, isFalse);
    });
  });
}
