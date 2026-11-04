abstract final class AppStrings {
  static const String disciplineLabel = 'THE DISCIPLINE';
  static const String markAsRead = 'Mark as Read';
  static const String markAsReadError =
      "Couldn't save your progress. Try again.";
  static const String chapterProgress = 'CHAPTER PROGRESS';
  static const String chapterLoadError = "Couldn't open this chapter.";
  static const String storyLoadError = "Couldn't open this story.";
  static const String backToHome = 'Back to home';
  static const String backTooltip = 'Back';
  static const String settingsTooltip = 'Settings';
  static const String closeTooltip = 'Close';
  static const String guestName = 'Guest';
  static const String continueLabel = 'Continue';
  static const String startLabel = 'Start';
  static const String returnHome = 'Return Home';
  static const String sampleStoryTitle = 'The Arrival';
  static const String sampleStoryPart = 'Part 1: The Protagonist';

  static String storyPosition(int number, int total) =>
      'Story $number of $total';
  static const String activePill = 'Active';
  static const String disciplineDuration = '6 min';
  static const String navBigStory = 'Big Story';

  static String streakDays(int count) => count == 1 ? '1 day' : '$count days';

  static String streakDaysTitle(int count) =>
      count == 1 ? '1 Day' : '$count Days';

  static String sabbathLine(String dayName) => 'Sabbath: $dayName';

  static String xpAmount(String grouped) => '$grouped XP';

  static String xpDistance(int amount, String? nextTier) =>
      nextTier == null ? '$amount XP' : '$amount XP to $nextTier';
  static const String navDiscipline = 'Discipline';
  static const String navProfile = 'Profile';

  static const String guestStorageNudgeTitle = 'Keep your progress';
  static const String guestStorageNudgeBody =
      'Right now your streak and reading live only on this device. Some '
      'browsers (especially Safari) can clear that after about a week away. '
      'Sign in when you are ready — accounts are not hooked up yet, so this '
      'is a reminder, not a promise that anything is saved forever.';
  static const String guestStorageNudgeCta = 'Go to sign in';
  static const String guestStorageNudgeDismiss = 'Not now';
}
