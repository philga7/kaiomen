import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/analytics_service.dart';
import '../../../core/services/local_store_service.dart';
import '../../../core/services/storage_persistence_service.dart';
import '../../settings/providers/settings_provider.dart';

const _homeLocation = '/home';

class OnboardingNotifier extends Notifier<bool> {
  @override
  bool build() =>
      ref.watch(localStoreServiceProvider).readSettings().onboardingComplete;

  /// Records that the reader went on from Welcome, where the privacy notice
  /// is. Nothing is counted for a reader who opens a later step directly, so
  /// [complete] must not set this. Never blocks the way out of Welcome.
  void markNoticeSeen() => unawaited(
    ref
        .read(settingsProvider.notifier)
        .queueWrite(
          (latest) => latest.copyWith(
            privacyNoticeSeen: true,
            // Unless they were here before the page behind the notice changed.
            privacyChangeSeen:
                latest.privacyChangeSeen || !latest.privacyNoticeSeen,
          ),
        )
        .onError<Object>(
          (error, stack) =>
              _reportSaveError(error, stack, 'privacy_notice_seen'),
        ),
  );

  /// Ends onboarding and saves it. A reader who did the last step passes
  /// [sabbathSet], whether they took a rest day, and [timeMinutes], null when
  /// they picked no time. That is counted once. Sign-in skips the steps, so it
  /// passes nothing and is not counted as finishing them.
  Future<void> complete({bool? sabbathSet, int? timeMinutes}) async {
    try {
      // Same queue as the settings setters, so a rest-day pick made just
      // before this call is saved first and never overwritten.
      await ref
          .read(settingsProvider.notifier)
          .queueWrite((latest) => latest.copyWith(onboardingComplete: true));
    } on Object catch (error, stack) {
      _reportSaveError(error, stack, 'onboarding_complete');
      return;
    }
    final isFirst = !state;
    state = true;
    // After the line above: nothing may be counted until it is true.
    if (isFirst && sabbathSet != null) {
      ref
          .read(analyticsServiceProvider)
          .onboardingComplete(timeMinutes: timeMinutes, sabbathSet: sabbathSet);
    }
    // Fire-and-forget: never block the onboarding exit on persist().
    unawaited(ref.read(storagePersistenceServiceProvider).requestPersistence());
  }

  static void _reportSaveError(Object error, StackTrace stack, String field) =>
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'kindling',
          context: ErrorDescription('while saving $field'),
        ),
      );
}

final onboardingProvider = NotifierProvider<OnboardingNotifier, bool>(
  OnboardingNotifier.new,
);

bool _isUnder(String path, String prefix) =>
    path == prefix || path.startsWith('$prefix/');

// Browsers strip tab/CR/LF from URLs and treat `\` like `/`, so any of these
// can turn an in-app looking path into `//host`.
final _unsafeChars = RegExp(r'[\s\x00-\x1f\x7f\\]');

/// Where to go once onboarding ends: [from] if it is a safe in-app path
/// (single leading `/` after dot-segment normalisation, no scheme or
/// authority, not an onboarding or sign-in route), otherwise `/home`.
/// Returns the canonical normalised form, never the raw input.
String onboardingExitLocation(String? from) {
  if (from == null || from.contains(_unsafeChars)) return _homeLocation;
  final parsed = Uri.tryParse(from);
  if (parsed == null || parsed.hasScheme || parsed.hasAuthority) {
    return _homeLocation;
  }
  final uri = parsed.normalizePath();
  final path = uri.path;
  if (!path.startsWith('/') || path.startsWith('//')) return _homeLocation;
  if (_isUnder(path, '/onboarding') || _isUnder(path, '/sign-in')) {
    return _homeLocation;
  }
  return uri.toString();
}

/// [path] with the deep-link target [from] carried as a query parameter.
String onboardingStepLocation(String path, String? from) => Uri(
  path: path,
  queryParameters: from == null ? null : {'from': from},
).toString();
