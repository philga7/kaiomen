import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/sabbath_day.dart';
import '../../../core/services/local_store_service.dart';
import '../../../core/services/pending_saves.dart';
import '../../../core/services/settings_write_queue.dart';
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
    this.analyticsEnabled = true,
  });

  /// Null means no rest day.
  final SabbathDay? sabbathDay;
  final TimeOfDay notificationTime;
  final ThemeMode themeMode;
  final ReadingPlan readingPlan;
  final bool analyticsEnabled;

  SettingsState copyWith({
    SabbathDay? sabbathDay,
    bool clearSabbathDay = false,
    TimeOfDay? notificationTime,
    ThemeMode? themeMode,
    ReadingPlan? readingPlan,
    bool? analyticsEnabled,
  }) {
    return SettingsState(
      sabbathDay: clearSabbathDay ? null : sabbathDay ?? this.sabbathDay,
      notificationTime: notificationTime ?? this.notificationTime,
      themeMode: themeMode ?? this.themeMode,
      readingPlan: readingPlan ?? this.readingPlan,
      analyticsEnabled: analyticsEnabled ?? this.analyticsEnabled,
    );
  }
}

/// The settings that have a setter on [SettingsNotifier].
enum _Field {
  sabbathDay,
  notificationTime,
  themeMode,
  readingPlan,
  analyticsEnabled,
}

class SettingsNotifier extends Notifier<SettingsState> {
  /// How many times each field has been set. A failed write rolls its field
  /// back only if the count is still the one it was queued with. Never reset,
  /// so it also holds across a rebuild.
  final Map<_Field, int> _changes = {};

  @override
  SettingsState build() =>
      _stateFrom(ref.watch(localStoreServiceProvider).readSettings());

  /// A null [day] means no rest day.
  void setSabbathDay(SabbathDay? day) {
    state = state.copyWith(sabbathDay: day, clearSabbathDay: day == null);
    _queueWrite(
      {_Field.sabbathDay},
      (latest) => day == null
          ? latest.copyWith(clearSabbathDay: true)
          : latest.copyWith(sabbathDay: day),
    );
  }

  void setNotificationTime(TimeOfDay time) {
    state = state.copyWith(notificationTime: time);
    final formatted = _formatTime(time);
    _queueWrite({
      _Field.notificationTime,
    }, (latest) => latest.copyWith(notificationTime: formatted));
  }

  void setThemeMode(ThemeMode mode) {
    state = state.copyWith(themeMode: mode);
    final preference = _preferenceFrom(mode);
    _queueWrite({
      _Field.themeMode,
    }, (latest) => latest.copyWith(theme: preference));
  }

  void setReadingPlan(ReadingPlan plan) {
    state = state.copyWith(readingPlan: plan);
    _queueWrite({
      _Field.readingPlan,
    }, (latest) => latest.copyWith(readingPlan: plan));
  }

  void setAnalyticsEnabled(bool enabled) {
    state = state.copyWith(analyticsEnabled: enabled);
    _queueWrite({
      _Field.analyticsEnabled,
    }, (latest) => latest.copyWith(analyticsEnabled: enabled));
  }

  /// Shows and saves the settings an account keeps, like the reader's own
  /// changes: a later change wins, and a failed write rolls back. Returns
  /// whether they were saved.
  Future<bool> applySynced(UserSettings synced) {
    final next = _stateFrom(synced);
    final sabbathDay = next.sabbathDay;
    if (state.sabbathDay == sabbathDay &&
        state.notificationTime == next.notificationTime &&
        state.themeMode == next.themeMode &&
        state.readingPlan == next.readingPlan) {
      return Future.value(true);
    }
    state = next.copyWith(analyticsEnabled: state.analyticsEnabled);
    return _queueWrite(
      {
        _Field.sabbathDay,
        _Field.notificationTime,
        _Field.themeMode,
        _Field.readingPlan,
      },
      (latest) => latest.copyWith(
        sabbathDay: sabbathDay,
        clearSabbathDay: sabbathDay == null,
        notificationTime: _formatTime(next.notificationTime),
        theme: synced.theme,
        readingPlan: synced.readingPlan,
      ),
    );
  }

  /// Queues [change] on the app's settings write queue and returns that
  /// write. See [SettingsWriteQueue]. An error reaches the returned future
  /// only; later writes still run.
  Future<void> queueWrite(UserSettings Function(UserSettings latest) change) =>
      ref.read(settingsWriteQueueProvider).write(change);

  /// Setter writes are fire-and-forget. An error is reported, and [fields]
  /// go back to their stored values. Returns whether it was saved.
  Future<bool> _queueWrite(
    Set<_Field> fields,
    UserSettings Function(UserSettings latest) change,
  ) {
    final changeNumbers = {
      for (final field in fields)
        field: _changes[field] = (_changes[field] ?? 0) + 1,
    };
    return ref
        .read(pendingSavesProvider)
        .track(
          () => queueWrite(change).then(
            (_) => true,
            onError: (Object error, StackTrace stackTrace) {
              _report(error, stackTrace);
              for (final MapEntry(key: field, value: changeNumber)
                  in changeNumbers.entries) {
                // A newer change to this field has its own write to settle it.
                if (ref.mounted && _changes[field] == changeNumber) {
                  _rollBack(field);
                }
              }
              return false;
            },
          ),
        );
  }

  /// Reads the store now rather than remembering the old value: an earlier
  /// queued write may have saved since, or this one may have saved before it
  /// threw.
  void _rollBack(_Field field) {
    final SettingsState stored;
    try {
      stored = _stateFrom(ref.read(localStoreServiceProvider).readSettings());
    } on Object catch (error, stackTrace) {
      _report(error, stackTrace);
      return;
    }
    state = switch (field) {
      _Field.sabbathDay => state.copyWith(
        sabbathDay: stored.sabbathDay,
        clearSabbathDay: stored.sabbathDay == null,
      ),
      _Field.notificationTime => state.copyWith(
        notificationTime: stored.notificationTime,
      ),
      _Field.themeMode => state.copyWith(themeMode: stored.themeMode),
      _Field.readingPlan => state.copyWith(readingPlan: stored.readingPlan),
      _Field.analyticsEnabled => state.copyWith(
        analyticsEnabled: stored.analyticsEnabled,
      ),
    };
  }

  void _report(Object error, StackTrace stackTrace) => FlutterError.reportError(
    FlutterErrorDetails(exception: error, stack: stackTrace),
  );
}

final settingsProvider = NotifierProvider<SettingsNotifier, SettingsState>(
  SettingsNotifier.new,
);

SettingsState _stateFrom(UserSettings stored) => SettingsState(
  themeMode: _themeModeFrom(stored.theme),
  sabbathDay: stored.sabbathDay,
  notificationTime: _parseTime(stored.notificationTime),
  readingPlan: stored.readingPlan,
  analyticsEnabled: stored.analyticsEnabled,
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
