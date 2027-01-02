import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pumpAndSettle();
}

Future<void> tab(WidgetTester tester) => press(tester, LogicalKeyboardKey.tab);

/// The text inside whatever has focus, such as a choice's label.
String focusedText() {
  final texts = <String>[];
  void visit(Element element) {
    final widget = element.widget;
    if (widget is Text && widget.data != null) texts.add(widget.data!);
    element.visitChildren(visit);
  }

  final node = FocusManager.instance.primaryFocus;
  // A scope has focus when no control does.
  final context = node is FocusScopeNode ? null : node?.context;
  if (context != null) visit(context as Element);
  return texts.join('|');
}

/// Tabs until the control showing [text] has focus.
Future<void> tabTo(WidgetTester tester, String text) async {
  for (var i = 0; i < 20; i++) {
    await tab(tester);
    if (focusedText().split('|').contains(text)) return;
  }
  fail('Tab never reached "$text"');
}
