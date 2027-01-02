import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/core/theme/app_theme.dart';
import 'package:kindling/features/big_story/models/big_story_progress.dart';
import 'package:kindling/features/big_story/providers/story_provider.dart';
import 'package:kindling/features/gamification/models/user_stats.dart';
import 'package:kindling/features/gamification/providers/streak_provider.dart';
import 'package:kindling/features/settings/models/user_settings.dart';
import 'package:kindling/features/settings/providers/guest_storage_nudge_provider.dart';

import 'file_asset_bundle.dart';
import 'in_memory_local_store.dart';

const _shotKey = Key('shot');

/// Leaves the theme's fonts loading for ever. They are not bundled for tests,
/// and [paintedColors] waits in real time, where the failed load would fail
/// the test. Call it from `setUpAll`.
void stubThemeFonts() {
  GoogleFonts.config.allowRuntimeFetching = false;
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  messenger.setMockMessageHandler(
    'flutter/assets',
    (_) => Completer<ByteData?>().future,
  );
  AppTheme.light;
  AppTheme.dark;
  messenger.setMockMessageHandler('flutter/assets', null);
  // Drops the asset list that never arrived.
  rootBundle.clear();
}

/// Pretends the reader is on a keyboard, for sides that check the input mode.
void useKeyboard() {
  final focus = FocusManager.instance;
  final before = focus.highlightStrategy;
  focus.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
  addTearDown(() => focus.highlightStrategy = before);
}

/// [home] in the app's light or dark theme, over an in-memory store.
Future<void> pumpThemed(
  WidgetTester tester,
  Widget home, {
  required bool dark,
  UserSettings settings = const UserSettings(),
  UserStats stats = const UserStats(),
  BigStoryProgress progress = const BigStoryProgress(),
  bool catalogFails = false,
  Size size = const Size(600, 1600),
  String route = '/',
  String? location,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  // The test font (Ahem) is wider than the app's; layout is not under test.
  final originalOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    if (details.exception.toString().contains('overflowed')) return;
    originalOnError?.call(details);
  };
  addTearDown(() => FlutterError.onError = originalOnError);

  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        ...bundledContentOverrides,
        localStoreServiceProvider.overrideWithValue(
          InMemoryLocalStore(
            settings: settings,
            stats: stats,
            bigStoryProgress: progress,
          ),
        ),
        isGuestUserProvider.overrideWithValue(false),
        streakClockProvider.overrideWithValue(() => DateTime(2026, 12, 10)),
        if (catalogFails)
          storyCatalogProvider.overrideWith(
            (ref) async => throw Exception('no stories'),
          ),
      ],
      // Sign-in reads the current route.
      child: RepaintBoundary(
        key: _shotKey,
        child: MaterialApp.router(
          theme: dark ? AppTheme.dark : AppTheme.light,
          routerConfig: GoRouter(
            initialLocation: location ?? route,
            routes: [
              GoRoute(
                path: route,
                builder: (_, _) =>
                    Material(type: MaterialType.transparency, child: home),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Painted colors at [points].
Future<List<Color>> paintedColors(
  WidgetTester tester,
  List<Offset> points,
) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_shotKey),
  );
  return (await tester.runAsync(() async {
    final image = await boundary.toImage();
    final data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    final colors = [
      for (final point in points)
        () {
          final i = (point.dy.floor() * image.width + point.dx.floor()) * 4;
          return Color.fromARGB(
            data.getUint8(i + 3),
            data.getUint8(i),
            data.getUint8(i + 1),
            data.getUint8(i + 2),
          );
        }(),
    ];
    image.dispose();
    return colors;
  }))!;
}
