# KIN-121 / KIN-122 — saved quiz result drives completion XP

## Data shape

`StoryQuizResult`: `correctCount` (best), `questionCount` from the attempt that set that best, `xpAwarded` (what this story has already paid).

`QuizResultRecord`: map of route story id (`"1"`) to `StoryQuizResult`, stored as `by_story`.

## Where it is stored

Hive type id **4**, box **`quiz_results`**, record key **`current`**. Types 0–3 and `BigStoryProgress.quizScores` stay untouched.

## Who reads it

- The quiz, on the last question, calls `QuizResultsNotifier.recordFinish`. That writes the best result and calls `xpProvider.awardXp` with only the positive difference (50 to finish, 25 more when every answer is correct).
- Completion reads the record for the route id and paints +50, plus the bonus line when the saved result is perfect. No saved result means no XP lines. `?perfect=` is ignored.
- Home and Profile keep reading `xpProvider`, which reads `totalXp` on the stats box.

## Out of scope

Big Story progress (the bar and Start vs Continue), the first-story-of-day +10, a story catalog, and new quiz content.
