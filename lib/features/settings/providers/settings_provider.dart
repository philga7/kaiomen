import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/sabbath_day.dart';
import '../../../core/services/local_store_service.dart';
import '../models/user_settings.dart';

enum ReadingPlan { bigStory, discipline }

class SettingsState {
  const SettingsState({
    this.sabbathDay = SabbathDay.sunday,
    this.notificationTime = const TimeOfDay(hour: 8, minute: 0),
    this.themeMode = ThemeMode.system,
    this.readingPlan = ReadingPlan.bigStory,
  });

  final SabbathDay sabbathDay;
  final TimeOfDay notificationTime;
  final ThemeMode themeMode;
  final ReadingPlan readingPlan;

  SettingsState copyWith({
    SabbathDay? sabbathDay,
    TimeOfDay? notificationTime,
    ThemeMode? themeMode,
    ReadingPlan? readingPlan,
  }) {
    return SettingsState(
      sabbathDay: sabbathDay ?? this.sabbathDay,
      notificationTime: notificationTime ?? this.notificationTime,
      themeMode: themeMode ?? this.themeMode,
      readingPlan: readingPlan ?? this.readingPlan,
    );
  }
}

class SettingsNotifier extends Notifier<SettingsState> {
  Future<void> _themeWrites = Future<void>.value();

  @override
  SettingsState build() {
    final stored = ref.watch(localStoreServiceProvider).readSettings();
    return SettingsState(themeMode: _themeModeFrom(stored.theme));
  }

  void setSabbathDay(SabbathDay day) {
    state = state.copyWith(sabbathDay: day);
    // TODO: persist to Hive settings.sabbath_day
  }

  void setNotificationTime(TimeOfDay time) {
    state = state.copyWith(notificationTime: time);
    // TODO: persist to Hive settings.notification_time
  }

  void setThemeMode(ThemeMode mode) {
    state = state.copyWith(themeMode: mode);
    final preference = _preferenceFrom(mode);
    _themeWrites = _themeWrites.then((_) => _persistTheme(preference));
  }

  Future<void> _persistTheme(ThemePreference preference) async {
    final store = ref.read(localStoreServiceProvider);
    final latest = store.readSettings();
    try {
      await store.writeSettings(latest.copyWith(theme: preference));
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stackTrace),
      );
    }
  }

  void setReadingPlan(ReadingPlan plan) {
    state = state.copyWith(readingPlan: plan);
    // TODO: persist to Hive settings.reading_plan
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, SettingsState>(
  SettingsNotifier.new,
);

ThemeMode _themeModeFrom(ThemePreference preference) {
  return switch (preference) {
    ThemePreference.system => ThemeMode.system,
    ThemePreference.light => ThemeMode.light,
    ThemePreference.dark => ThemeMode.dark,
  };
}

ThemePreference _preferenceFrom(ThemeMode mode) {
  return switch (mode) {
    ThemeMode.system => ThemePreference.system,
    ThemeMode.light => ThemePreference.light,
    ThemeMode.dark => ThemePreference.dark,
  };
}
