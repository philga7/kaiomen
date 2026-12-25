import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/onboarding/providers/onboarding_provider.dart';
import '../../features/settings/providers/settings_provider.dart';
import 'firebase_ready.dart';
import 'local_store_service.dart';

/// The only site that counts anything. Previews, CI and localhost never do.
const _countedSite = 'kaiomen.informedcrew.com';

/// The Firebase calls, so tests can replace them. On web the first call, of
/// either kind, is what starts Google Analytics and its automatic events, so
/// make none until [analyticsAllowedProvider] is true.
abstract interface class AnalyticsBackend {
  Future<void> setCollectionEnabled(bool enabled);

  /// Every value must be text or a number.
  Future<void> logEvent(String name, Map<String, Object> parameters);
}

class FirebaseAnalyticsBackend implements AnalyticsBackend {
  const FirebaseAnalyticsBackend();

  // Looked up on each use: it throws until Firebase has started.
  FirebaseAnalytics get _analytics => FirebaseAnalytics.instance;

  @override
  Future<void> setCollectionEnabled(bool enabled) async =>
      _analytics.setAnalyticsCollectionEnabled(enabled);

  @override
  Future<void> logEvent(String name, Map<String, Object> parameters) async =>
      _analytics.logEvent(name: name, parameters: parameters);
}

/// Counts basic usage. Every method is fire-and-forget: it never throws, and
/// does nothing unless the gate is open both when it is called and once
/// Firebase is ready.
///
/// Never pass a user id, a name or an email.
class AnalyticsService {
  AnalyticsService({
    required Future<void> ready,
    required AnalyticsBackend backend,
    required bool Function() isAllowed,
    Duration timeout = const Duration(seconds: 15),
  }) : _ready = ready,
       _backend = backend,
       _isAllowed = isAllowed,
       _timeout = timeout;

  final Future<void> _ready;
  final AnalyticsBackend _backend;
  final bool Function() _isAllowed;
  final Duration _timeout;

  bool _collecting = false;

  /// Starts or stops Google Analytics to match the gate. Call it whenever the
  /// gate may have changed.
  void syncCollection() => _guard(() async {
    if (!_isAllowed()) {
      // Never started means nothing to stop, and a call here would start it.
      if (_collecting) await _setCollecting(false);
      return;
    }
    await _whenAllowed(() async {});
  });

  /// [timeMinutes] is null for "I'll decide later".
  void onboardingComplete({int? timeMinutes, required bool sabbathSet}) =>
      _send('onboarding_complete', {
        'time_minutes': ?timeMinutes,
        'sabbath_set': sabbathSet ? 1 : 0,
      });

  /// For a sign-in the reader chose, never the silent guest.
  void signIn({required String method}) => _send('sign_in', {'method': method});

  void storyStarted({required int storyId, required String storyTitle}) =>
      _send('story_started', {'story_id': storyId, 'story_title': storyTitle});

  void storyCompleted({required int storyId, required int quizScore}) =>
      _send('story_completed', {'story_id': storyId, 'quiz_score': quizScore});

  void chapterRead({
    required String book,
    required int chapter,
    required String plan,
  }) => _send('chapter_read', {'book': book, 'chapter': chapter, 'plan': plan});

  void streakExtended({required int streakCount}) =>
      _send('streak_extended', {'streak_count': streakCount});

  /// [streakCount] is the length of the streak that ended.
  void streakBroken({required int streakCount}) =>
      _send('streak_broken', {'streak_count': streakCount});

  void graceResetUsed({required int streakCount}) =>
      _send('grace_reset_used', {'streak_count': streakCount});

  void milestoneReached({required int days}) =>
      _send('milestone_reached', {'days': days});

  void _send(String name, Map<String, Object> parameters) =>
      _guard(() => _whenAllowed(() => _backend.logEvent(name, parameters)));

  /// Runs [action], with analytics started, if the gate is open now and still
  /// open once Firebase is ready.
  Future<void> _whenAllowed(Future<void> Function() action) async {
    if (!_isAllowed()) return;
    await _ready.timeout(_timeout);
    if (!_isAllowed()) return;
    // Not awaited before [action]: the calls reach Google in this order, and
    // the gate can't close between them.
    await (_setCollecting(true), action()).wait;
  }

  Future<void> _setCollecting(bool enabled) async {
    if (_collecting == enabled) return;
    _collecting = enabled;
    await _backend.setCollectionEnabled(enabled);
  }

  void _guard(Future<void> Function() call) {
    Future<void> run() async {
      try {
        await call();
      } on Object {
        // Never the error itself, which can hold request details.
        debugPrint('Analytics call dropped');
      }
    }

    unawaited(run());
  }
}

/// The host of the page's address. Empty outside a browser.
final siteHostProvider = Provider<String>((ref) => Uri.base.host);

/// Whether anything may be counted: this is the production site, the reader
/// finished onboarding, saw the privacy notice there, and has not switched off
/// "Share how you use Kaiomen".
final analyticsAllowedProvider = Provider<bool>((ref) {
  if (ref.watch(siteHostProvider) != _countedSite) return false;
  // The notice is saved when the reader leaves Welcome, on the same queue as
  // the write that turns this true, so reading it here is never too early.
  if (!ref.watch(onboardingProvider)) return false;
  try {
    final settings = ref.watch(localStoreServiceProvider).readSettings();
    if (!settings.privacyNoticeSeen) return false;
  } on Object {
    // The app watches this, so a store that can't be read must not throw here.
    return false;
  }
  // What the switch shows, which is ahead of what is stored while a change
  // saves and goes back if that save fails.
  return ref.watch(settingsProvider.select((s) => s.analyticsEnabled));
});

final analyticsBackendProvider = Provider<AnalyticsBackend>(
  (ref) => const FirebaseAnalyticsBackend(),
);

final analyticsServiceProvider = Provider<AnalyticsService>(
  (ref) => AnalyticsService(
    ready: ref.watch(firebaseReadyProvider),
    backend: ref.watch(analyticsBackendProvider),
    isAllowed: () => ref.read(analyticsAllowedProvider),
  ),
);

/// Starts analytics when the gate first opens, at launch or right after
/// onboarding, and follows the Settings switch from then on. Watched by the
/// app; nothing waits for it.
final analyticsCollectionProvider = Provider<void>((ref) {
  ref.watch(analyticsAllowedProvider);
  ref.watch(analyticsServiceProvider).syncCollection();
});
