import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

import 'package:kindling/app.dart';
import 'package:kindling/core/services/auth_service.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/features/settings/models/user_settings.dart';

import 'support/fake_auth_backend.dart';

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
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authBackendProvider.overrideWithValue(FakeAuthBackend())],
        child: const App(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Kaiomen'), findsOneWidget);
    expect(find.text('The Arrival'), findsOneWidget);
    expect(find.text('Genesis 1'), findsOneWidget);
  });
}
