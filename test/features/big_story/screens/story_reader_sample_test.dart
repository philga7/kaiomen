import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kindling/core/constants/app_strings.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/features/big_story/screens/story_reader_screen.dart';

import '../../../support/file_asset_bundle.dart';
import '../../../support/in_memory_local_store.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('/story/1 header is The Arrival, first of the live stories', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final router = GoRouter(
      initialLocation: '/story/1',
      routes: [
        GoRoute(
          path: '/story/:id',
          builder: (_, _) => const StoryReaderScreen(),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...bundledContentOverrides,
          localStoreServiceProvider.overrideWithValue(InMemoryLocalStore()),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('The Arrival'), findsOneWidget);
    expect(find.textContaining('STORY 1 OF $liveStoryCount'), findsOneWidget);
    expect(find.textContaining('PART 1: THE PROTAGONIST'), findsOneWidget);
    expect(find.textContaining('OF 50'), findsNothing);
    expect(find.text(AppStrings.storyLoadError), findsNothing);
  });
}
