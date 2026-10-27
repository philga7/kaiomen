/// Pure rules for when to show the guest storage-durability nudge.
///
/// Until auth (KIN-24–27) can distinguish signed-in users, callers pass
/// [isGuest] = true for everyone post-onboarding.
const guestHomeNudgeCooldown = Duration(days: 7);
const guestHomeNudgeMinCompletedChapters = 3;

bool showProfileGuestNudge({required bool isGuest}) => isGuest;

bool showHomeGuestNudge({
  required bool isGuest,
  required int completedChapterCount,
  required DateTime? homeDismissedAt,
  required DateTime now,
}) {
  if (!isGuest) return false;
  if (completedChapterCount < guestHomeNudgeMinCompletedChapters) return false;
  if (homeDismissedAt == null) return true;
  return !now.isBefore(homeDismissedAt.add(guestHomeNudgeCooldown));
}
