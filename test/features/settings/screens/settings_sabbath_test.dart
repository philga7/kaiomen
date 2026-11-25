import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kindling/core/constants/app_strings.dart';
import 'package:kindling/core/models/sabbath_day.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/core/theme/app_colors.dart';
import 'package:kindling/core/theme/app_theme.dart';
import 'package:kindling/features/settings/models/user_settings.dart';
import 'package:kindling/features/settings/screens/settings_screen.dart';

import '../../../support/in_memory_local_store.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  late InMemoryLocalStore store;

  Future<void> pumpSettings(WidgetTester tester, SabbathDay? day) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    // The test font (Ahem) is wider than the app's; layout is not under test.
    final originalOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.exception.toString().contains('overflowed')) return;
      originalOnError?.call(details);
    };
    addTearDown(() => FlutterError.onError = originalOnError);

    store = InMemoryLocalStore(settings: UserSettings(sabbathDay: day));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [localStoreServiceProvider.overrideWithValue(store)],
        child: MaterialApp(theme: AppTheme.light, home: const SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  final labels = {
    ...SabbathDay.values.map((d) => d.shortLabel),
    AppStrings.noRestDay,
  };

  // Selected Sabbath chips: amber Materials that wrap a Sabbath chip label.
  Finder selectedChips() => find.byWidgetPredicate(
    (w) =>
        w is Material &&
        w.color == AppColors.amber &&
        find
            .descendant(
              of: find.byWidget(w),
              matching: find.byWidgetPredicate(
                (t) => t is Text && labels.contains(t.data),
              ),
            )
            .evaluate()
            .isNotEmpty,
    description: 'selected chip',
  );

  Finder chipsWithText(String text) =>
      find.ancestor(of: find.text(text), matching: selectedChips());

  // Day chips show a one-letter label; Friday's "F" is unique.
  testWidgets('with no rest day only the "No rest day" chip is selected', (
    tester,
  ) async {
    await pumpSettings(tester, null);

    expect(selectedChips(), findsOneWidget);
    expect(chipsWithText(AppStrings.noRestDay), findsOneWidget);
  });

  testWidgets('with a day, that chip is selected and "No rest day" is not', (
    tester,
  ) async {
    await pumpSettings(tester, SabbathDay.friday);

    expect(selectedChips(), findsOneWidget);
    expect(chipsWithText('F'), findsOneWidget);
    expect(chipsWithText(AppStrings.noRestDay), findsNothing);
  });

  testWidgets('day, then no rest day, then a day each save', (tester) async {
    await pumpSettings(tester, SabbathDay.sunday);

    await tester.tap(find.text('F'));
    await tester.pumpAndSettle();
    expect(store.settings.sabbathDay, SabbathDay.friday);
    expect(chipsWithText('F'), findsOneWidget);

    await tester.tap(find.text(AppStrings.noRestDay));
    await tester.pumpAndSettle();
    expect(store.settings.sabbathDay, isNull);
    expect(selectedChips(), findsOneWidget);
    expect(chipsWithText(AppStrings.noRestDay), findsOneWidget);

    await tester.tap(find.text('W'));
    await tester.pumpAndSettle();
    expect(store.settings.sabbathDay, SabbathDay.wednesday);
    expect(chipsWithText('W'), findsOneWidget);
  });
}
