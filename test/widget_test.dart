import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

import 'package:kindling/app.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/features/settings/models/user_settings.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('widget_test');
    Hive.init(tempDir.path);
    await LocalStoreService.init();
    await const LocalStoreService().writeSettings(
      const UserSettings(onboardingComplete: true),
    );
  });

  tearDown(() async {
    await Hive.deleteFromDisk();
    await tempDir.delete(recursive: true);
  });

  testWidgets('App loads home screen once onboarded', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: App()));
    await tester.pumpAndSettle();

    expect(find.text('Kindling'), findsOneWidget);
    expect(find.text('The Big Story'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Genesis 1'), 200);
    expect(find.text('Genesis 1'), findsOneWidget);
  });
}
