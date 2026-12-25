/// Pure rules for when to show the guest storage-durability nudge.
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
