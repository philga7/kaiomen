import 'package:kindling/core/models/sabbath_day.dart';

import 'storage_persist_result.dart';

enum ThemePreference { system, light, dark }

enum NotificationTone { gentle, standard }

enum ReadingPlan { bigStory, discipline }

/// The one default reminder time, 24-hour `HH:mm`.
const String defaultNotificationTime = '07:00';

class UserSettings {
  const UserSettings({
    this.sabbathDay = SabbathDay.sunday,
    this.notificationEnabled = true,
    this.notificationTime = defaultNotificationTime,
    this.theme = ThemePreference.system,
    this.notificationTone = NotificationTone.gentle,
    this.onboardingComplete = false,
    this.storagePersistResult = StoragePersistResult.unknown,
    this.privacyNoticeSeen = false,
    this.analyticsEnabled = true,
    this.guestNudgeHomeDismissedAt,
    this.readingPlan = ReadingPlan.bigStory,
  });

  factory UserSettings.fromMap(Map<String, dynamic> map) {
    final sabbathValue = (map['sabbath_day'] as num?)?.toInt();
    final dismissedRaw = map['guest_nudge_home_dismissed_at'] as String?;
    return UserSettings(
      sabbathDay: sabbathValue == null
          ? SabbathDay.sunday
          : sabbathDayFromStorage(sabbathValue),
      notificationEnabled: map['notification_enabled'] as bool? ?? true,
      notificationTime: map['notification_time'] as String? ?? defaultNotificationTime,
      theme: ThemePreference.values.asNameMap()[map['theme']] ??
          ThemePreference.system,
      notificationTone:
          NotificationTone.values.asNameMap()[map['notification_tone']] ??
              NotificationTone.gentle,
      onboardingComplete: map['onboarding_complete'] as bool? ?? false,
      storagePersistResult:
          StoragePersistResult.values.asNameMap()[map['storage_persist_result']] ??
              StoragePersistResult.unknown,
      privacyNoticeSeen: map['privacy_notice_seen'] == true,
      analyticsEnabled: map['analytics_enabled'] != false,
      guestNudgeHomeDismissedAt:
          dismissedRaw == null ? null : DateTime.tryParse(dismissedRaw),
      readingPlan: ReadingPlan.values.asNameMap()[map['reading_plan']] ??
          ReadingPlan.bigStory,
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

  /// Whether onboarding was finished with the privacy notice on Welcome.
  /// False for anyone who onboarded before the notice existed.
  final bool privacyNoticeSeen;

  /// The "Share how you use Kaiomen" switch in Settings.
  final bool analyticsEnabled;

  /// When the Home guest-storage banner was last dismissed (UTC recommended).
  final DateTime? guestNudgeHomeDismissedAt;
  final ReadingPlan readingPlan;

  Map<String, dynamic> toMap() {
    return {
      'sabbath_day': sabbathDayToStorage(sabbathDay),
      'notification_enabled': notificationEnabled,
      'notification_time': notificationTime,
      'theme': theme.name,
      'notification_tone': notificationTone.name,
      'onboarding_complete': onboardingComplete,
      'storage_persist_result': storagePersistResult.name,
      'privacy_notice_seen': privacyNoticeSeen,
      'analytics_enabled': analyticsEnabled,
      'guest_nudge_home_dismissed_at':
          guestNudgeHomeDismissedAt?.toUtc().toIso8601String(),
      'reading_plan': readingPlan.name,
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
    bool? privacyNoticeSeen,
    bool? analyticsEnabled,
    DateTime? guestNudgeHomeDismissedAt,
    bool clearGuestNudgeHomeDismissedAt = false,
    ReadingPlan? readingPlan,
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
      privacyNoticeSeen: privacyNoticeSeen ?? this.privacyNoticeSeen,
      analyticsEnabled: analyticsEnabled ?? this.analyticsEnabled,
      guestNudgeHomeDismissedAt: clearGuestNudgeHomeDismissedAt
          ? null
          : guestNudgeHomeDismissedAt ?? this.guestNudgeHomeDismissedAt,
      readingPlan: readingPlan ?? this.readingPlan,
    );
  }
}
