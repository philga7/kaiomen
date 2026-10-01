import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/core/models/sabbath_day.dart';
import 'package:kindling/features/settings/models/user_settings.dart';

void main() {
  const defaultMap = <String, dynamic>{
    'sabbath_day': 0,
    'notification_enabled': true,
    'notification_time': '07:00',
    'theme': 'system',
    'notification_tone': 'gentle',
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
}
