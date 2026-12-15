import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/sabbath_day.dart';
import '../../../core/services/local_store_service.dart';
import '../models/user_settings.dart';

class SettingsState {
  const SettingsState({
    this.sabbathDay = SabbathDay.sunday,
    this.notificationTime = const TimeOfDay(
      hour: 7,
      minute: 0,
    ), // = defaultNotificationTime
    this.themeMode = ThemeMode.system,
    this.readingPlan = ReadingPlan.bigStory,
  });

  /// Null means no rest day.
  final SabbathDay? sabbathDay;
  final TimeOfDay notificationTime;
  final ThemeMode themeMode;
  final ReadingPlan readingPlan;

  SettingsState copyWith({
    SabbathDay? sabbathDay,
    bool clearSabbathDay = false,
    TimeOfDay? notificationTime,
    ThemeMode? themeMode,
    ReadingPlan? readingPlan,
  }) {
    return SettingsState(
      sabbathDay: clearSabbathDay ? null : sabbathDay ?? this.sabbathDay,
      notificationTime: notificationTime ?? this.notificationTime,
      themeMode: themeMode ?? this.themeMode,
      readingPlan: readingPlan ?? this.readingPlan,
    );
  }
}

class SettingsNotifier extends Notifier<SettingsState> {
  Future<void> _writes = Future<void>.value();

  @override
  SettingsState build() {
    final stored = ref.watch(localStoreServiceProvider).readSettings();
    return SettingsState(
      themeMode: _themeModeFrom(stored.theme),
      sabbathDay: stored.sabbathDay,
      notificationTime: _parseTime(stored.notificationTime),
      readingPlan: stored.readingPlan,
    );
  }

  /// A null [day] means no rest day.
  void setSabbathDay(SabbathDay? day) {
    state = state.copyWith(sabbathDay: day, clearSabbathDay: day == null);
    _queueWrite(
      (latest) => day == null
          ? latest.copyWith(clearSabbathDay: true)
          : latest.copyWith(sabbathDay: day),
    );
  }

  void setNotificationTime(TimeOfDay time) {
    state = state.copyWith(notificationTime: time);
    final formatted = _formatTime(time);
    _queueWrite((latest) => latest.copyWith(notificationTime: formatted));
  }

  void setThemeMode(ThemeMode mode) {
    state = state.copyWith(themeMode: mode);
    final preference = _preferenceFrom(mode);
    _queueWrite((latest) => latest.copyWith(theme: preference));
  }

  void setReadingPlan(ReadingPlan plan) {
    state = state.copyWith(readingPlan: plan);
    _queueWrite((latest) => latest.copyWith(readingPlan: plan));
  }

  /// Queues [change] behind every earlier settings write and returns that
  /// write. Each queued write reads the latest settings when it runs, so
  /// writers that share this queue never save a stale field over a newer
  /// one. An error reaches the returned future only; later writes still run.
  Future<void> queueWrite(UserSettings Function(UserSettings latest) change) {
    final write = _writes.then((_) async {
      final store = ref.read(localStoreServiceProvider);
      await store.writeSettings(change(store.readSettings()));
    });
    _writes = write.then<void>((_) {}, onError: (Object _) {});
    return write;
  }

  /// Setter writes are fire-and-forget; their errors are only reported.
  void _queueWrite(UserSettings Function(UserSettings latest) change) {
    unawaited(
      queueWrite(change).then<void>(
        (_) {},
        onError: (Object error, StackTrace stackTrace) {
          FlutterError.reportError(
            FlutterErrorDetails(exception: error, stack: stackTrace),
          );
        },
      ),
    );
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

String _formatTime(TimeOfDay time) =>
    '${time.hour.toString().padLeft(2, '0')}:'
    '${time.minute.toString().padLeft(2, '0')}';

TimeOfDay _parseTime(String raw) {
  final match = RegExp(r'^(\d{2}):(\d{2})$').firstMatch(raw);
  if (match != null) {
    final hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    if (hour < 24 && minute < 60) return TimeOfDay(hour: hour, minute: minute);
  }
  return _parseTime(defaultNotificationTime);
}
