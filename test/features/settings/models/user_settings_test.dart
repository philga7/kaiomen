import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/core/models/sabbath_day.dart';
import 'package:kindling/features/settings/models/storage_persist_result.dart';
import 'package:kindling/features/settings/models/user_settings.dart';

void main() {
  const defaultMap = <String, dynamic>{
    'sabbath_day': 0,
    'notification_enabled': true,
    'notification_time': '07:00',
    'theme': 'system',
    'notification_tone': 'gentle',
    'onboarding_complete': false,
    'privacy_notice_seen': false,
    'privacy_change_seen': false,
    'save_progress_offered': false,
    'analytics_enabled': true,
    'storage_persist_result': 'unknown',
    'guest_nudge_home_dismissed_at': null,
    'reading_plan': 'bigStory',
    'rest_message_dismissed_on': null,
  };

  test('defaults encode to the expected map', () {
    expect(const UserSettings().toMap(), defaultMap);
  });

  test('non-default instance round-trips through toMap/fromMap', () {
    const settings = UserSettings(
      sabbathDay: SabbathDay.saturday,
      notificationEnabled: false,
      notificationTime: '21:30',
      theme: ThemePreference.dark,
      notificationTone: NotificationTone.standard,
      onboardingComplete: true,
      readingPlan: ReadingPlan.discipline,
    );
    final map = settings.toMap();

    expect(map['sabbath_day'], 6);
    expect(UserSettings.fromMap(map).toMap(), map);
  });

  test('fromMap({}) yields defaults (missing sabbath_day -> Sunday)', () {
    final settings = UserSettings.fromMap({});

    expect(settings.sabbathDay, SabbathDay.sunday);
    expect(settings.toMap(), defaultMap);
  });

  test('sabbath_day -1 decodes as disabled and re-encodes as -1', () {
    final settings = UserSettings.fromMap({'sabbath_day': -1});

    expect(settings.sabbathDay, isNull);
    expect(settings.toMap()['sabbath_day'], -1);
  });

  test('unknown theme falls back to system', () {
    final settings = UserSettings.fromMap({'theme': 'neon'});

    expect(settings.theme, ThemePreference.system);
  });

  test('unknown notification_tone falls back to gentle', () {
    final settings = UserSettings.fromMap({'notification_tone': 'loud'});

    expect(settings.notificationTone, NotificationTone.gentle);
  });

  test('copyWith(clearSabbathDay: true) disables Sabbath', () {
    final settings = const UserSettings().copyWith(clearSabbathDay: true);

    expect(settings.sabbathDay, isNull);
  });

  test('copyWith keeps sabbathDay when not given', () {
    final settings = const UserSettings(sabbathDay: SabbathDay.friday)
        .copyWith(theme: ThemePreference.light);

    expect(settings.sabbathDay, SabbathDay.friday);
    expect(settings.theme, ThemePreference.light);
  });

  test('onboardingComplete defaults to false', () {
    expect(const UserSettings().onboardingComplete, isFalse);
  });

  test('legacy map without onboarding_complete reads as not complete', () {
    final settings = UserSettings.fromMap({
      'sabbath_day': 6,
      'notification_enabled': false,
      'notification_time': '21:30',
      'theme': 'dark',
      'notification_tone': 'standard',
    });

    expect(settings.onboardingComplete, isFalse);
    expect(settings.sabbathDay, SabbathDay.saturday);
  });

  test('onboarding_complete round-trips through toMap/fromMap', () {
    final map = const UserSettings(onboardingComplete: true).toMap();

    expect(map['onboarding_complete'], isTrue);
    expect(UserSettings.fromMap(map).onboardingComplete, isTrue);
  });

  test('legacy map without the privacy fields reads as not seen and on', () {
    final settings = UserSettings.fromMap({
      'sabbath_day': 6,
      'theme': 'dark',
      'onboarding_complete': true,
      'reading_plan': 'discipline',
    });

    expect(settings.privacyNoticeSeen, isFalse);
    expect(settings.analyticsEnabled, isTrue);
    expect(settings.onboardingComplete, isTrue);
  });

  test('the privacy fields round-trip and survive an unrelated copyWith', () {
    final settings = const UserSettings(
      privacyNoticeSeen: true,
      analyticsEnabled: false,
    ).copyWith(theme: ThemePreference.dark);
    final map = settings.toMap();

    expect(map['privacy_notice_seen'], isTrue);
    expect(map['analytics_enabled'], isFalse);
    expect(UserSettings.fromMap(map).toMap(), map);
  });

  for (final key in ['privacy_change_seen', 'save_progress_offered']) {
    test('$key round-trips and survives an unrelated copyWith', () {
      final settings = UserSettings.fromMap({
        key: true,
      }).copyWith(theme: ThemePreference.dark);

      expect(settings.toMap()[key], isTrue);
    });

    test('a missing or damaged $key reads as not yet', () {
      for (final map in [
        <String, dynamic>{},
        <String, dynamic>{key: 'true'},
        <String, dynamic>{key: 1},
        <String, dynamic>{key: null},
      ]) {
        expect(UserSettings.fromMap(map).toMap()[key], isFalse);
      }
    });
  }

  test('copyWith(onboardingComplete: true) keeps the other fields', () {
    final settings = const UserSettings(
      sabbathDay: SabbathDay.friday,
      theme: ThemePreference.dark,
    ).copyWith(onboardingComplete: true);

    expect(settings.onboardingComplete, isTrue);
    expect(settings.sabbathDay, SabbathDay.friday);
    expect(settings.theme, ThemePreference.dark);
  });

  test('legacy map without storage fields defaults safely', () {
    final settings = UserSettings.fromMap({
      'sabbath_day': 0,
      'notification_enabled': true,
      'notification_time': '07:00',
      'theme': 'system',
      'notification_tone': 'gentle',
      'onboarding_complete': true,
    });

    expect(settings.storagePersistResult, StoragePersistResult.unknown);
    expect(settings.guestNudgeHomeDismissedAt, isNull);
  });

  test('storage_persist_result and dismiss timestamp round-trip', () {
    final dismissed = DateTime.utc(2026, 10, 20, 12);
    final settings = UserSettings(
      storagePersistResult: StoragePersistResult.granted,
      guestNudgeHomeDismissedAt: dismissed,
    );
    final map = settings.toMap();

    expect(map['storage_persist_result'], 'granted');
    expect(map['guest_nudge_home_dismissed_at'], '2026-10-20T12:00:00.000Z');
    expect(UserSettings.fromMap(map).storagePersistResult,
        StoragePersistResult.granted);
    expect(UserSettings.fromMap(map).guestNudgeHomeDismissedAt, dismissed);
  });

  test('unknown storage_persist_result falls back to unknown', () {
    final settings = UserSettings.fromMap({
      'storage_persist_result': 'maybe',
    });

    expect(settings.storagePersistResult, StoragePersistResult.unknown);
  });

  test('copyWith(clearGuestNudgeHomeDismissedAt: true) clears dismiss', () {
    final settings = UserSettings(
      guestNudgeHomeDismissedAt: DateTime.utc(2026, 10, 1),
    ).copyWith(clearGuestNudgeHomeDismissedAt: true);

    expect(settings.guestNudgeHomeDismissedAt, isNull);
  });

  test('reading_plan round-trips and falls back to bigStory', () {
    final map = const UserSettings(readingPlan: ReadingPlan.discipline).toMap();
    expect(map['reading_plan'], 'discipline');
    expect(UserSettings.fromMap(map).readingPlan, ReadingPlan.discipline);
    expect(UserSettings.fromMap({}).readingPlan, ReadingPlan.bigStory);
    expect(
      UserSettings.fromMap({'reading_plan': 'nope'}).readingPlan,
      ReadingPlan.bigStory,
    );
  });

  test('rest_message_dismissed_on survives fromMap, copyWith and toMap', () {
    final settings = UserSettings.fromMap({
      'rest_message_dismissed_on': '2026-12-20',
    }).copyWith(theme: ThemePreference.dark, clearSabbathDay: true);

    expect(settings.toMap()['rest_message_dismissed_on'], '2026-12-20');
  });

  test('a missing or garbage rest_message_dismissed_on reads as none', () {
    for (final raw in [null, '', 'soon', '2026-12-20T09:30:00', 20261220]) {
      final settings = UserSettings.fromMap({
        'theme': 'dark',
        'rest_message_dismissed_on': raw,
      });

      expect(
        settings.toMap()['rest_message_dismissed_on'],
        isNull,
        reason: '$raw',
      );
      expect(settings.theme, ThemePreference.dark);
    }
  });
}
