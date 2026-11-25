import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kindling/core/constants/app_strings.dart';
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

  Future<void> pumpHome(WidgetTester tester, UserSettings settings) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    container = ProviderContainer(
      overrides: [
        localStoreServiceProvider.overrideWithValue(
          InMemoryLocalStore(settings: settings),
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
    expect(find.text('Sabbath: Sunday'), findsOneWidget);
    expect(find.text(AppStrings.noRestDay), findsNothing);
  });

  testWidgets('shows "No rest day" when there is no rest day', (tester) async {
    await pumpHome(
      tester,
      const UserSettings(onboardingComplete: true, sabbathDay: null),
    );
    expect(find.text(AppStrings.noRestDay), findsOneWidget);
    expect(find.textContaining('Sabbath:'), findsNothing);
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
    expect(find.text('Sabbath: Friday'), findsOneWidget);

    notifier.setSabbathDay(null);
    await tester.pump();
    expect(find.text(AppStrings.noRestDay), findsOneWidget);
    expect(find.textContaining('Sabbath:'), findsNothing);
  });
}
