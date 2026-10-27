import 'package:kindling/core/models/sabbath_day.dart';

import 'storage_persist_result.dart';

enum ThemePreference { system, light, dark }

enum NotificationTone { gentle, standard }

class UserSettings {
  const UserSettings({
    this.sabbathDay = SabbathDay.sunday,
    this.notificationEnabled = true,
    this.notificationTime = '07:00',
    this.theme = ThemePreference.system,
    this.notificationTone = NotificationTone.gentle,
    this.onboardingComplete = false,
    this.storagePersistResult = StoragePersistResult.unknown,
    this.guestNudgeHomeDismissedAt,
  });

  factory UserSettings.fromMap(Map<String, dynamic> map) {
    final sabbathValue = (map['sabbath_day'] as num?)?.toInt();
    final dismissedRaw = map['guest_nudge_home_dismissed_at'] as String?;
    return UserSettings(
      sabbathDay: sabbathValue == null
          ? SabbathDay.sunday
          : sabbathDayFromStorage(sabbathValue),
      notificationEnabled: map['notification_enabled'] as bool? ?? true,
      notificationTime: map['notification_time'] as String? ?? '07:00',
      theme: ThemePreference.values.asNameMap()[map['theme']] ??
          ThemePreference.system,
      notificationTone:
          NotificationTone.values.asNameMap()[map['notification_tone']] ??
              NotificationTone.gentle,
      onboardingComplete: map['onboarding_complete'] as bool? ?? false,
      storagePersistResult:
          StoragePersistResult.values.asNameMap()[map['storage_persist_result']] ??
              StoragePersistResult.unknown,
      guestNudgeHomeDismissedAt:
          dismissedRaw == null ? null : DateTime.tryParse(dismissedRaw),
    );
  }

  /// Null means Sabbath rest is disabled.
  final SabbathDay? sabbathDay;
  final bool notificationEnabled;

  /// 24-hour `HH:mm`.
  final String notificationTime;
  final ThemePreference theme;
  final NotificationTone notificationTone;
  final bool onboardingComplete;
  final StoragePersistResult storagePersistResult;

  /// When the Home guest-storage banner was last dismissed (UTC recommended).
  final DateTime? guestNudgeHomeDismissedAt;

  Map<String, dynamic> toMap() {
    return {
      'sabbath_day': sabbathDayToStorage(sabbathDay),
      'notification_enabled': notificationEnabled,
      'notification_time': notificationTime,
      'theme': theme.name,
      'notification_tone': notificationTone.name,
      'onboarding_complete': onboardingComplete,
      'storage_persist_result': storagePersistResult.name,
      'guest_nudge_home_dismissed_at':
          guestNudgeHomeDismissedAt?.toUtc().toIso8601String(),
    };
  }

  UserSettings copyWith({
    SabbathDay? sabbathDay,
    bool clearSabbathDay = false,
    bool? notificationEnabled,
    String? notificationTime,
    ThemePreference? theme,
    NotificationTone? notificationTone,
    bool? onboardingComplete,
    StoragePersistResult? storagePersistResult,
    DateTime? guestNudgeHomeDismissedAt,
    bool clearGuestNudgeHomeDismissedAt = false,
  }) {
    return UserSettings(
      sabbathDay: clearSabbathDay ? null : sabbathDay ?? this.sabbathDay,
      notificationEnabled: notificationEnabled ?? this.notificationEnabled,
      notificationTime: notificationTime ?? this.notificationTime,
      theme: theme ?? this.theme,
      notificationTone: notificationTone ?? this.notificationTone,
      onboardingComplete: onboardingComplete ?? this.onboardingComplete,
      storagePersistResult:
          storagePersistResult ?? this.storagePersistResult,
      guestNudgeHomeDismissedAt: clearGuestNudgeHomeDismissedAt
          ? null
          : guestNudgeHomeDismissedAt ?? this.guestNudgeHomeDismissedAt,
    );
  }
}
