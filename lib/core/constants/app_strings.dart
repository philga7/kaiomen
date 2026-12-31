abstract final class AppStrings {
  static const String appName = 'Kaiomen';
  static const String disciplineLabel = 'THE DISCIPLINE';
  static const String markAsRead = 'Mark as Read';
  static const String markAsReadError =
      "Couldn't save your progress. Try again.";
  static const String chapterProgress = 'CHAPTER PROGRESS';
  static const String storyProgress = 'STORY PROGRESS';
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
  static const String nextStory = 'Next story';

  /// After the last live story, on its completion page and on Home.
  static const String caughtUp =
      "You're all caught up. More stories are on the way.";

  static const List<String> _storyPartNames = [
    'The Protagonist',
    'The Beginning',
    'The Long Wait',
    'The Rescue',
  ];

  /// Such as "Part 1: The Protagonist", for parts 1 to 4.
  static String storyPart(int part) =>
      'Part $part: ${_storyPartNames[part - 1]}';

  static String storyPosition(int number, int total) =>
      'Story $number of $total';

  // List of stories (KIN-200)
  static const String storiesTitle = 'The Big Story';
  static const String storiesLoadError = "Couldn't open the stories.";
  static const String storyFinished = 'finished';
  static const String storyUpNext = 'up next';
  static const String storyLocked = 'locked';

  /// Under a title in the list: "Story 1 · 5 min · Quiz 2 of 2".
  static String storyRowMeta(int number, int minutes, String? quiz) => [
    ledgerStoryFallbackTitle('$number'),
    homeMinutes(minutes),
    ?quiz,
  ].join(' · ');

  /// The same row read aloud: "Story 3, The Storm, locked, 6 min".
  static String storyRowLabel(
    int number,
    String title, {
    required String? status,
    required int minutes,
    required String? quiz,
  }) => [
    ledgerStoryFallbackTitle('$number'),
    title,
    ?status,
    homeMinutes(minutes),
    ?quiz,
  ].join(', ');

  // Readers (KIN-171)
  static const String bigStoryLabel = 'THE BIG STORY';

  /// Translation chip in the reader header: the World English Bible.
  static const String webChip = 'WEB';
  static const String takeQuiz = 'Take the quiz';
  static const String storySummaryHeading = 'What just happened?';

  static String storyMetaPosition(int number, int total, String part) =>
      '${storyPosition(number, total)} · $part';

  static String chapterPosition(String index, String total) =>
      'Chapter $index of $total';

  /// Reader meta line, drawn uppercase: "3 verses · ~1 min · Chapter 1 of
  /// 1,189". [position] is left out while it is unknown.
  static String readerMeta({
    required int verseCount,
    required int minutes,
    String? position,
  }) => [
    verseCount == 1 ? '1 verse' : '$verseCount verses',
    '~$minutes min',
    ?position,
  ].join(' · ');

  /// Mono label in the reader footer.
  static String verseProgress(int verse, int total, int percent) =>
      'verse $verse of $total · $percent%';
  static const String navBigStory = 'Big Story';

  static String streakDays(int count) => count == 1 ? '1 day' : '$count days';

  static String streakDaysTitle(int count) =>
      count == 1 ? '1 Day' : '$count Days';

  static const String noRestDay = 'No rest day';

  static String xpAmount(String grouped) => '$grouped XP';

  static String xpDistance(int amount, String? nextTier) =>
      nextTier == null ? '$amount XP' : '$amount XP to $nextTier';
  static const String navDiscipline = 'Discipline';
  static const String navProfile = 'Profile';

  /// Default inline kicker on a Ledger NowBox (shown uppercase).
  static const String ledgerNow = 'Now';

  /// Read out while a Ledger panel shows its skeleton bars.
  static const String ledgerLoading = 'Loading';

  static const String signInPopupBlocked =
      'Your browser blocked the sign-in window. Allow pop-ups and try again.';
  static const String signInUnavailable =
      "Couldn't reach Google. Check your connection and try again.";
  static const String signInFailed = "Sign-in didn't work. Try again.";
  static const String signInTapAgain =
      'You already have an account. Tap again to open it.';
  static const String signInOneMoment = 'One moment';

  /// Links to the privacy page.
  static const String signInPrivacy = 'Read our Privacy page.';

  // Account section in Settings (KIN-194). The three states and the question
  // are the KIN-27 plan's copy, approved by Phil on 2026-12-26. The dropped
  // line's last sentence was approved on 2026-12-30 (KIN-209).
  static const String accountHeading = 'Account';
  static String accountSignedInAs(String email) => 'Signed in as $email';

  /// When Google gives no email.
  static const String accountSignedIn = 'Signed in with Google';
  static const String accountSaved = 'Saved to your account';
  static const String accountWaiting = 'Waiting to save';
  static const String accountGuest =
      'Your progress lives only in this browser.';
  static const String accountDropped =
      "You've been signed out. Sign in again to keep your progress saved. If "
      'you deleted your account, signing in starts a new one from zero.';
  static const String accountSignIn = 'Sign in with Google';
  static const String signOut = 'Sign out';
  static const String signOutFailed = "Couldn't sign out. Try again.";
  static const String signOutUnsaved =
      "Some reading hasn't been saved to your account yet. Sign out anyway "
      'and lose it?';
  static const String staySignedIn = 'Stay signed in';

  /// Instead of [staySignedIn], for a reader who is already signed out.
  static const String keepUnsaved = 'Keep it';

  // Deleting an account (KIN-195). Also the KIN-27 plan's approved copy.
  static const String deleteAccount = 'Delete my account';
  static const String deleteAccountQuestion =
      'This deletes your Kaiomen account and everything saved in it. It '
      "can't be undone.";
  static const String keepAccount = 'Keep my account';
  static const String deleteAccountConfirm = 'Delete';
  static const String deleteAccountFailed =
      "Couldn't finish deleting. Try again.";

  static const String guestStorageNudgeTitle = 'Keep your progress';
  static const String guestStorageNudgeBody =
      'Right now your streak and reading live only on this device. Some '
      'browsers (especially Safari) can clear that after about a week away.';
  static const String guestStorageNudgeSignInSentence =
      'Sign in with Google and it follows you to any device.';
  static const String guestStorageNudgeCta = 'Go to sign in';
  static const String guestStorageNudgeDismiss = 'Not now';

  static const String nextQuestion = 'Next question';
  static const String finishQuiz = 'Finish quiz';
  static const String quizCorrect = 'Correct';
  static const String quizNotQuite = 'Not quite';
  static const String quizWhy = 'Why';

  static String dailyQuizKicker(String storyTitle) =>
      'Daily quiz · $storyTitle';

  static String quizPosition(int current, int total) => '$current of $total';

  // Quiz footer XP line, such as "Up to +75 XP · first try" (KIN-172).
  static const String quizXpUpTo = 'Up to ';
  static String quizXpAmount(int xp) => '+$xp XP';
  static const String quizXpFirstTry = ' · first try';
  static const String quizXpRetake = ' · retake';
  static const String perfectScoreBonus = '+25 bonus for perfect score';
  static const String retakeAlreadyEarned =
      "Already earned. This retake didn't add XP.";
  static const String quizSaveError = "Couldn't save this score. Try again.";
  static const String quizWrongMessage =
      "Not quite — that's okay! Every answer is a chance to learn.";

  static String questionProgress(int current, int total) =>
      'Question $current of $total';

  /// The verse words behind an answer, and where they are.
  static String quizWhyQuote(String quote, String reference) =>
      '“$quote” ($reference)';

  // Reading history (KIN-170)
  static const String ledgerRestDayTitle = 'Sabbath rest';

  static String ledgerChapterTitle(String bookName, int chapter) =>
      '$bookName $chapter';

  static String ledgerQuizDetail(int correct, int total) =>
      'Quiz $correct of $total';

  static String ledgerStoryFallbackTitle(String storyId) => 'Story $storyId';

  // Grace Reset offer (§5.4)
  static const String graceResetTitle = 'Grace is free.';
  static const String graceResetBody =
      'Keep your streak going, or start a new one. The story continues.';
  static const String graceResetKeep = 'Keep my streak';
  static const String graceResetFresh = 'Start fresh';

  // Home (KIN-173)
  static const String homeToday = 'Today';
  static const String homeStreak = 'Streak';
  static const String homeYourLedger = 'Your ledger';
  static const String homeLedgerAll = 'All ›';
  static const String homeLedgerAllLabel = 'All reading history';
  static const String homeRead = 'Read';

  /// The last story's button on Home once every live story is finished.
  static const String homeReadAgain = 'Read again';

  /// Opens the list of stories (KIN-200). [allStories] is read out for it.
  static const String homeAllStories = '$allStories ›';
  static const String allStories = 'All stories';

  /// Loads Home's Big Story row, or the list of stories, again after it failed.
  static const String tryAgain = 'Try again';
  static const String homeRestCell = 'REST';

  /// Shown on the reader's rest day (tech spec §5.5).
  static const String homeRestMessage =
      'Rest is part of the practice. The story will be here tomorrow.';

  /// Streak milestone card on Home (KIN-159).
  static String milestoneTitle(int days) => '$days days.';
  static String milestoneLine(int days) => switch (days) {
    7 => 'A full week of reading.',
    30 => 'A month in the story.',
    100 => 'One hundred days of reading.',
    365 => 'A whole year.',
    _ => '',
  };

  /// On the 7-day card, for a guest, once (KIN-196).
  static const String milestoneSave = 'Save your progress';

  /// One plain line in YOUR LEDGER before anything is logged (Phil to review).
  static const String homeLedgerEmpty =
      'Your reading history starts with your first chapter.';

  static String homeMinutes(int minutes) => '$minutes min';

  static String homeStoryMeta(int number, int total, int minutes) =>
      '${storyPosition(number, total)} · ${homeMinutes(minutes)}';

  static String homeBest(int days) => 'best $days';

  static String homeDaysInARow(int count) =>
      count == 1 ? 'day in a row' : 'days in a row';

  /// Mono status line under the app bar, drawn as written:
  /// "FRI DEC 18 · DAY 4 · REST DAY SUN". [day] is left out while it is 0.
  static String homeStatusLine({
    required String date,
    required int day,
    String? restDay,
  }) => [
    date,
    if (day > 0) 'DAY $day',
    restDay == null ? 'NO REST DAY' : 'REST DAY $restDay',
  ].join(' · ');

  /// "120 XP · Seeker" over the XP hairline.
  static String homeXpLine(String totalXp, String tier) => '$totalXp · $tier';

  /// "380 to Sojourner" over the XP hairline.
  static String homeXpToNext(int amount, String nextTier) =>
      '$amount to $nextTier';

  /// Screen reader label for a week strip cell, such as "Monday, read".
  static String homeWeekCell(
    String dayName, {
    required bool rest,
    required bool read,
    required bool today,
  }) => [
    dayName,
    if (rest) 'rest day',
    if (read) 'read',
    if (today) 'today',
  ].join(', ');

  static String homeLedgerXp(int xp) => '+$xp XP';

  static String homeLedgerTitle(String title, String? detail) =>
      detail == null ? title : '$title · $detail';

  // Privacy (KIN-183). Approved word for word by Phil: the line on Welcome on
  // 2026-12-22, and the page from 2026-12-26 to 2026-12-30 (KIN-196). Reword
  // only with a new approval, and change web/privacy.html with the page.

  /// Line above CONTINUE on Welcome; [privacyLink] follows it as the link.
  static const String privacyNotice =
      'We count things like chapters finished to make Kaiomen better. No ads. ';
  static const String privacyLink = 'Privacy';
  static const String shareUsage = 'Share how you use Kaiomen';
  static const String privacyTitle = 'Your privacy';

  /// Opens web/privacy.html from the privacy page (Phil to review).
  static const String privacyWebPage = 'Open as a web page';

  /// Once on Home, for a reader who saw the page as it was before KIN-196.
  static const String privacyChanged =
      'Our privacy page has changed: you can now sign in to save your '
      'progress.';

  /// Paragraphs of the privacy page. Each [lead] is drawn bold.
  static const List<({String lead, String body})> privacySections = [
    (
      lead: "If you're a guest.",
      body:
          ' Your streak, XP, settings and reading history are saved only in '
          'this browser. Kaiomen makes an anonymous account for it, with no '
          'name or email.',
    ),
    (
      lead: 'If you sign in with Google.',
      body:
          ' We save your streak, XP, quiz scores, reading history and reading '
          'settings to your account, so they follow you to other devices. '
          'Google shares your name, email and profile picture with us, and '
          'they are kept with your account. We use them only to sign you in.',
    ),
    (
      lead: 'What we count.',
      body:
          ' We use Google Analytics to see how people use Kaiomen: the daily '
          'time you pick, whether you choose a rest day, the chapters and '
          'stories you finish, your quiz scores, when you sign in, and how '
          'long streaks last. It also gives us basic details such as your '
          'browser and rough location. It uses cookies.',
    ),
    (
      lead: "What we don't do.",
      body:
          " We don't show ads, sell your data, or send your name to analytics.",
    ),
    (
      lead: "Where it's kept.",
      body:
          " Accounts and saved progress are stored with Google's Firebase "
          'service.',
    ),
    (
      lead: 'Delete your account.',
      body:
          ' Go to Settings and choose "$deleteAccount". That removes your '
          'account and the progress saved in it. We keep only a random ID and '
          'the date, so nothing can be saved to it again.',
    ),
    (
      lead: 'Turn off counting.',
      body: ' Go to Settings and switch off "$shareUsage".',
    ),
  ];
}
