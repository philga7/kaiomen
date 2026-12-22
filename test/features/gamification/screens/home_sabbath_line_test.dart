import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kindling/core/models/sabbath_day.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/core/theme/app_theme.dart';
import 'package:kindling/features/gamification/screens/home_screen.dart';
import 'package:kindling/features/settings/models/user_settings.dart';
import 'package:kindling/features/settings/providers/guest_storage_nudge_provider.dart';
import 'package:kindling/features/settings/providers/settings_provider.dart';

import '../../../support/in_memory_local_store.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  late ProviderContainer container;

  Future<void> pumpHome(
    WidgetTester tester,
    UserSettings settings, {
    LocalStoreService? store,
  }) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    container = ProviderContainer(
      overrides: [
        localStoreServiceProvider.overrideWithValue(
          store ?? InMemoryLocalStore(settings: settings),
        ),
        isGuestUserProvider.overrideWithValue(false),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(theme: AppTheme.light, home: const HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows the Sabbath day', (tester) async {
    await pumpHome(
      tester,
      const UserSettings(
        onboardingComplete: true,
        sabbathDay: SabbathDay.sunday,
      ),
    );
    expect(find.textContaining('REST DAY SUN'), findsOneWidget);
    expect(find.textContaining('NO REST DAY'), findsNothing);
  });

  testWidgets('shows "No rest day" when there is no rest day', (tester) async {
    await pumpHome(
      tester,
      const UserSettings(onboardingComplete: true, sabbathDay: null),
    );
    expect(find.textContaining('NO REST DAY'), findsOneWidget);
    expect(find.textContaining('REST DAY SUN'), findsNothing);
  });

  testWidgets('a day changed in Settings shows without a reload', (
    tester,
  ) async {
    await pumpHome(
      tester,
      const UserSettings(
        onboardingComplete: true,
        sabbathDay: SabbathDay.sunday,
      ),
    );
    final notifier = container.read(settingsProvider.notifier);

    notifier.setSabbathDay(SabbathDay.friday);
    await tester.pump();
    expect(find.textContaining('REST DAY FRI'), findsOneWidget);

    notifier.setSabbathDay(null);
    await tester.pump();
    expect(find.textContaining('NO REST DAY'), findsOneWidget);
    expect(find.textContaining('REST DAY FRI'), findsNothing);
  });

  testWidgets('a day that could not be saved goes back to the stored day', (
    tester,
  ) async {
    final reported = <FlutterErrorDetails>[];
    final original = FlutterError.onError;
    FlutterError.onError = reported.add;
    addTearDown(() => FlutterError.onError = original);

    const settings = UserSettings(
      onboardingComplete: true,
      sabbathDay: SabbathDay.sunday,
    );
    await pumpHome(tester, settings, store: _FailingWriteStore(settings));

    container.read(settingsProvider.notifier).setSabbathDay(SabbathDay.friday);
    await tester.pumpAndSettle();
    FlutterError.onError = original;

    expect(reported, hasLength(1));
    expect(find.textContaining('REST DAY SUN'), findsOneWidget);
    expect(find.textContaining('REST DAY FRI'), findsNothing);
  });
}

class _FailingWriteStore extends InMemoryLocalStore {
  _FailingWriteStore(UserSettings settings) : super(settings: settings);

  @override
  Future<void> writeSettings(UserSettings value) async =>
      throw StateError('write failed');
}
