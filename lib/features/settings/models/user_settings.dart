import 'package:kindling/core/models/sabbath_day.dart';
import 'package:kindling/core/utils/saved_values.dart';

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
    this.privacyChangeSeen = false,
    this.saveProgressOffered = false,
    this.analyticsEnabled = true,
    this.guestNudgeHomeDismissedAt,
    this.readingPlan = ReadingPlan.bigStory,
    this.restMessageDismissedOn,
  });

  factory UserSettings.fromMap(Map<String, dynamic> map) {
    final sabbathValue = savedInt(map['sabbath_day']);
    final dismissedRaw = savedString(map['guest_nudge_home_dismissed_at']);
    return UserSettings(
      sabbathDay: sabbathValue == null
          ? SabbathDay.sunday
          : sabbathDayFromStorage(sabbathValue),
      notificationEnabled: savedBool(map['notification_enabled']) ?? true,
      notificationTime: savedString(map['notification_time']) ?? defaultNotificationTime,
      theme: ThemePreference.values.asNameMap()[map['theme']] ??
          ThemePreference.system,
      notificationTone:
          NotificationTone.values.asNameMap()[map['notification_tone']] ??
              NotificationTone.gentle,
      onboardingComplete: savedBool(map['onboarding_complete']) ?? false,
      storagePersistResult:
          StoragePersistResult.values.asNameMap()[map['storage_persist_result']] ??
              StoragePersistResult.unknown,
      privacyNoticeSeen: map['privacy_notice_seen'] == true,
      privacyChangeSeen: map['privacy_change_seen'] == true,
      saveProgressOffered: map['save_progress_offered'] == true,
      analyticsEnabled: map['analytics_enabled'] != false,
      guestNudgeHomeDismissedAt:
          dismissedRaw == null ? null : DateTime.tryParse(dismissedRaw),
      readingPlan: ReadingPlan.values.asNameMap()[map['reading_plan']] ??
          ReadingPlan.bigStory,
      restMessageDismissedOn: _isoDayOrNull(map['rest_message_dismissed_on']),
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

  /// Whether the reader went on from Welcome with the privacy notice on it.
  /// False for anyone who onboarded before the notice existed, or who opened a
  /// later onboarding step directly.
  final bool privacyNoticeSeen;

  /// Whether the reader knows the privacy page as KIN-196 changed it: they
  /// started after that, or closed or followed the line on Home about it.
  final bool privacyChangeSeen;

  /// Whether the 7-day card has offered this guest to save their progress.
  final bool saveProgressOffered;

  /// The "Share how you use Kaiomen" switch in Settings.
  final bool analyticsEnabled;

  /// When the Home guest-storage banner was last dismissed (UTC recommended).
  final DateTime? guestNudgeHomeDismissedAt;
  final ReadingPlan readingPlan;

  /// Local calendar day (`YYYY-MM-DD`) the Home rest message was last
  /// dismissed on.
  final String? restMessageDismissedOn;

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
      'privacy_change_seen': privacyChangeSeen,
      'save_progress_offered': saveProgressOffered,
      'analytics_enabled': analyticsEnabled,
      'guest_nudge_home_dismissed_at':
          guestNudgeHomeDismissedAt?.toUtc().toIso8601String(),
      'reading_plan': readingPlan.name,
      'rest_message_dismissed_on': restMessageDismissedOn,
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
    bool? privacyChangeSeen,
    bool? saveProgressOffered,
    bool? analyticsEnabled,
    DateTime? guestNudgeHomeDismissedAt,
    bool clearGuestNudgeHomeDismissedAt = false,
    ReadingPlan? readingPlan,
    String? restMessageDismissedOn,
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
      privacyChangeSeen: privacyChangeSeen ?? this.privacyChangeSeen,
      saveProgressOffered: saveProgressOffered ?? this.saveProgressOffered,
      analyticsEnabled: analyticsEnabled ?? this.analyticsEnabled,
      guestNudgeHomeDismissedAt: clearGuestNudgeHomeDismissedAt
          ? null
          : guestNudgeHomeDismissedAt ?? this.guestNudgeHomeDismissedAt,
      readingPlan: readingPlan ?? this.readingPlan,
      restMessageDismissedOn:
          restMessageDismissedOn ?? this.restMessageDismissedOn,
    );
  }

  static final _isoDay = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  /// [raw] when it looks like `YYYY-MM-DD`; anything else reads as null.
  static String? _isoDayOrNull(Object? raw) =>
      raw is String && _isoDay.hasMatch(raw) ? raw : null;
}
