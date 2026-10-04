# KIN-23 — Bundle WEB Bible text as local JSON

**Jira:** KIN-23 (parent epic KIN-2 Content Pipeline, Phase 1 foundation)
**Spec:** `docs/technical_spec.md` — binding authority. Relevant parts:
- §2 stack table: "Content | Bundled local assets (JSON) | WEB Bible text … no network needed to read"
- §3 project tree: `assets/content/discipline/web_bible.json ← Full WEB text, structured by book/chapter`;
  `lib/shared/widgets/passage_text.dart ← WEB scripture renderer`
- Discipline UX: "Chapter reader: Full WEB chapter text. Simple scrollable view. A floating 'Mark as Read'
  button appears after the user has scrolled past 80% of the passage."
- Content rule: "Do not generate or modify Bible passage text — it is pre-loaded."
**Branch:** `feat/kin-23-web-bible-json`

## Goal

Ship the full World English Bible (66 books, 1,189 chapters) as one bundled JSON asset, a service that
loads it offline, and a chapter reader at `/chapter/:book/:chapter` that renders real WEB text instead of
the hard-coded Mark 5 placeholder.

## Out of scope

- `DisciplineProvider`, reading-plan progress, mark-as-read persistence, XP/streak (KIN-16, KIN-13/14)
- Changing `DisciplineProgress` / Hive / `ChapterReaderNotifier.markAsRead`
- Paragraph / poetry formatting, footnotes, section headings (source is verse-only text)
- Big Story content or its reader
- Home/Profile links (they already point at `/chapter/mark/5`, which stays valid)

## Source text

- eBible.org "engwebp" VPL package: `https://ebible.org/Scriptures/engwebp_vpl.zip`
  (zip sha256 `f02f675fcd002e6a4a65c4d79a1906b73754a5f366980bbb01fbc60fb39edc84`). Unzipped file
  `engwebp_vpl.txt` (sha256 `bd5f4ac05c5742338b3b17086d5731cb2ca005f3ba5025f71494643eb7799833`) is already
  extracted at `/tmp/webbible/vpl/engwebp_vpl.txt`; re-download with
  `curl -LO https://ebible.org/Scriptures/engwebp_vpl.zip && unzip engwebp_vpl.zip` if missing.
- Public domain ("World English Bible" is a trademark of eBible.org; text must not be altered).
- Format: UTF-8, one verse per line: `<CODE> <chapter>:<verse> <text>`, e.g.
  `GEN 1:1 In the beginning, God created the heavens and the earth.` 31,103 lines, canonical book order.
  Uses "LORD" (not "Yahweh"). Five lines have a reference and no text (verses the WEB omits):
  `LUK 17:36`, `ACT 8:37`, `ACT 15:34`, `ACT 24:7`, `ROM 16:25` → 31,098 non-empty verses.
  Book codes are BibleWorks-style (`SOL`, `EZE`, `JOE`, `MAR`, `JOH`, `PHI`, `JAM`, `1JO` …), see table.

## Global Constraints

- Asset path, exactly: `assets/content/discipline/web_bible.json`, declared in `pubspec.yaml` `flutter.assets`
  (add `- assets/content/discipline/` beside the existing entries).
- JSON schema, exactly (compact encoding, no pretty-print; keys verbatim):
  ```json
  {
    "translation": "WEB",
    "source": "eBible.org engwebp_vpl",
    "books": [
      {
        "slug": "genesis",
        "name": "Genesis",
        "testament": "old",
        "chapters": [
          { "number": 1, "verses": [ { "number": 1, "text": "In the beginning, God created the heavens and the earth." } ] }
        ]
      }
    ]
  }
  ```
  `testament` is `"old"` or `"new"`. Books in canonical order; chapters ascending from 1 with no gaps;
  verses ascending. Verse text is copied verbatim from the source (only the leading reference and the
  separating space removed; trailing whitespace trimmed). Verses with empty text are omitted — so verse
  numbers can skip (Luke 17 goes 35 → 37).
- Book table (VPL code → slug, display name, testament, chapter count). Slugs are the route `:book` segment.

  | Code | slug | name | t | ch |
  |---|---|---|---|---|
  | GEN | genesis | Genesis | old | 50 |
  | EXO | exodus | Exodus | old | 40 |
  | LEV | leviticus | Leviticus | old | 27 |
  | NUM | numbers | Numbers | old | 36 |
  | DEU | deuteronomy | Deuteronomy | old | 34 |
  | JOS | joshua | Joshua | old | 24 |
  | JDG | judges | Judges | old | 21 |
  | RUT | ruth | Ruth | old | 4 |
  | 1SA | 1-samuel | 1 Samuel | old | 31 |
  | 2SA | 2-samuel | 2 Samuel | old | 24 |
  | 1KI | 1-kings | 1 Kings | old | 22 |
  | 2KI | 2-kings | 2 Kings | old | 25 |
  | 1CH | 1-chronicles | 1 Chronicles | old | 29 |
  | 2CH | 2-chronicles | 2 Chronicles | old | 36 |
  | EZR | ezra | Ezra | old | 10 |
  | NEH | nehemiah | Nehemiah | old | 13 |
  | EST | esther | Esther | old | 10 |
  | JOB | job | Job | old | 42 |
  | PSA | psalms | Psalms | old | 150 |
  | PRO | proverbs | Proverbs | old | 31 |
  | ECC | ecclesiastes | Ecclesiastes | old | 12 |
  | SOL | song-of-solomon | Song of Solomon | old | 8 |
  | ISA | isaiah | Isaiah | old | 66 |
  | JER | jeremiah | Jeremiah | old | 52 |
  | LAM | lamentations | Lamentations | old | 5 |
  | EZE | ezekiel | Ezekiel | old | 48 |
  | DAN | daniel | Daniel | old | 12 |
  | HOS | hosea | Hosea | old | 14 |
  | JOE | joel | Joel | old | 3 |
  | AMO | amos | Amos | old | 9 |
  | OBA | obadiah | Obadiah | old | 1 |
  | JON | jonah | Jonah | old | 4 |
  | MIC | micah | Micah | old | 7 |
  | NAH | nahum | Nahum | old | 3 |
  | HAB | habakkuk | Habakkuk | old | 3 |
  | ZEP | zephaniah | Zephaniah | old | 3 |
  | HAG | haggai | Haggai | old | 2 |
  | ZEC | zechariah | Zechariah | old | 14 |
  | MAL | malachi | Malachi | old | 4 |
  | MAT | matthew | Matthew | new | 28 |
  | MAR | mark | Mark | new | 16 |
  | LUK | luke | Luke | new | 24 |
  | JOH | john | John | new | 21 |
  | ACT | acts | Acts | new | 28 |
  | ROM | romans | Romans | new | 16 |
  | 1CO | 1-corinthians | 1 Corinthians | new | 16 |
  | 2CO | 2-corinthians | 2 Corinthians | new | 13 |
  | GAL | galatians | Galatians | new | 6 |
  | EPH | ephesians | Ephesians | new | 6 |
  | PHI | philippians | Philippians | new | 4 |
  | COL | colossians | Colossians | new | 4 |
  | 1TH | 1-thessalonians | 1 Thessalonians | new | 5 |
  | 2TH | 2-thessalonians | 2 Thessalonians | new | 3 |
  | 1TI | 1-timothy | 1 Timothy | new | 6 |
  | 2TI | 2-timothy | 2 Timothy | new | 4 |
  | TIT | titus | Titus | new | 3 |
  | PHM | philemon | Philemon | new | 1 |
  | HEB | hebrews | Hebrews | new | 13 |
  | JAM | james | James | new | 5 |
  | 1PE | 1-peter | 1 Peter | new | 5 |
  | 2PE | 2-peter | 2 Peter | new | 3 |
  | 1JO | 1-john | 1 John | new | 5 |
  | 2JO | 2-john | 2 John | new | 1 |
  | 3JO | 3-john | 3 John | new | 1 |
  | JUD | jude | Jude | new | 1 |
  | REV | revelation | Revelation | new | 22 |

- Runtime never touches the network for scripture; the app reads the asset via `AssetBundle` only.
- The ~5 MB asset is decoded off the UI isolate (`compute` from `package:flutter/foundation.dart`, which
  also works on web) and decoded once per service instance.
- Asset access only through `lib/core/services/bible_content_service.dart`; widgets go through providers.
- Riverpod 3 (`flutter_riverpod ^3.3.2`), hand-written providers (no codegen) — match existing
  `lib/features/settings/providers/settings_provider.dart` style.
- Colors only from `AppColors`; new or touched user-facing strings in `lib/core/constants/app_strings.dart`.
- `setState` only for the existing ephemeral scroll/button state in the reader.
- No new pubspec dependencies.
- Verification gates: `flutter analyze` → "No issues found!"; `flutter test` → all pass (baseline on
  `main`: 78 tests, all passing).

## Task 1: WEB conversion tool + bundled asset

**Files**

- Create `tool/web_bible_builder.dart` — pure Dart (only `dart:convert`; no Flutter, no `dart:io`):
  - `const List<WebBookSpec> webBooks` — the 66-row book table above, in order. `class WebBookSpec`
    with `const` constructor and fields `code`, `slug`, `name`, `testament`, `chapterCount`.
  - `Map<String, Object> buildWebBible(String vplText)` — parses the VPL text and returns the JSON
    object in the Global Constraints schema. Skip blank lines. Throw `FormatException` (with the
    offending line in the message) when: a line doesn't match `^(\S+) (\d+):(\d+)(?: (.*))?$`; a code is
    not in `webBooks`; books appear out of table order; a chapter or verse number goes backwards or a
    chapter number skips; a book's final chapter count differs from the table; any table book is missing.
  - `String encodeWebBible(Map<String, Object> bible)` → `jsonEncode(bible)`.
- Create `tool/build_web_bible.dart` — CLI wrapper (`dart:io`):
  `dart run tool/build_web_bible.dart <path/to/engwebp_vpl.txt>` reads the file, calls the builder, writes
  `assets/content/discipline/web_bible.json` (create dirs), prints books / chapters / verses counts.
  Usage error → exit code 64 with a usage line. A library doc comment at the top gives the source URL,
  the zip sha256 from "Source text", the download/unzip commands, and the regenerate command.
- Create `assets/content/discipline/web_bible.json` — generated by running the tool on the source file.
  Do not hand-edit.
- Create `.gitattributes` with exactly one line:
  `assets/content/discipline/web_bible.json -diff linguist-generated=true`
  (keeps the 5 MB single-line JSON out of diffs and review packages). Commit it before or with the asset.
- Modify `pubspec.yaml` — add `- assets/content/discipline/` under `flutter.assets`.

**Tests**

- `test/tool/web_bible_builder_test.dart` (import `../../tool/web_bible_builder.dart`), small inline
  VPL fixtures:
  - `webBooks` has 66 entries, unique codes and slugs, chapter counts summing to 1189.
  - happy path: a test helper generates a minimal valid VPL from `webBooks` (one verse per chapter for
    every table book, plain-word text); assert book order, slugs, names, testaments, chapter numbers.
  - an empty-text line (`LUK 17:36`) is omitted and the next verse keeps its number.
  - verse text keeps interior punctuation/curly quotes verbatim and trims trailing spaces.
  - each `FormatException` case above (malformed line, unknown code, out-of-order book, chapter skip,
    verse going backwards, wrong final chapter count, missing book).
- `test/assets/web_bible_asset_test.dart` — reads the committed asset with `dart:io`
  `File('assets/content/discipline/web_bible.json')` and asserts:
  - `translation == "WEB"`; 66 books whose slugs/names/testaments/chapter counts equal `webBooks`;
    1,189 chapters total; 31,098 verses total; every chapter non-empty with strictly ascending verse numbers.
  - Genesis 1:1 == `In the beginning, God created the heavens and the earth.`
  - John 3:16 == `For God so loved the world, that he gave his only born Son, that whoever believes in him should not perish, but have eternal life.`
  - Psalms 119 has 176 verses, last is number 176.
  - Luke 17 contains verse 35 and 37 and no verse 36.
  - Mark 5:1 == `They came to the other side of the sea, into the country of the Gadarenes.`

**Commit:** `feat(kin-23): bundle WEB Bible JSON asset and builder tool`

## Task 2: Bible models, content service, providers

**Files**

- Create `lib/features/discipline/models/bible_text.dart` — plain Dart, immutable, `const` constructors:
  - `class BibleVerse { final int number; final String text; }` + `factory BibleVerse.fromJson(Map<String, dynamic>)`
  - `class BibleChapter { final String bookSlug; final String bookName; final int number; final List<BibleVerse> verses; }`
  - `class BibleBook { final String slug; final String name; final String testament; final List<BibleChapter> chapters; }`
    — `testament` is the asset's `"old"`/`"new"` string — plus getter `int get chapterCount`.
  - `class BibleText { final String translation; final List<BibleBook> books; }` with
    `factory BibleText.fromJson(Map<String, dynamic>)`, and lookups
    `BibleBook? book(String slug)` (case-insensitive, trims) and
    `BibleChapter? chapter(String slug, int number)`.
  - Lists from `fromJson` are unmodifiable. `BibleChapter.fromJson` takes the parent book's slug/name.
- Create `lib/core/services/bible_content_service.dart`:
  ```dart
  class BibleContentNotFoundException implements Exception {
    const BibleContentNotFoundException(this.bookSlug, this.chapter);
    final String bookSlug;
    final int chapter;
    @override
    String toString() => 'BibleContentNotFoundException: $bookSlug $chapter';
  }

  class BibleContentService {
    BibleContentService({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;
    static const String webBibleAssetPath = 'assets/content/discipline/web_bible.json';
    Future<List<BibleBook>> loadBooks();
    Future<BibleChapter> loadChapter(String bookSlug, int chapter); // throws BibleContentNotFoundException
  }
  ```
  - Load with `_bundle.loadString(webBibleAssetPath, cache: false)`, decode with
    `compute(_decodeBibleText, raw)` where `_decodeBibleText` is a top-level function returning `BibleText`.
  - Memoize the in-flight/complete `Future<BibleText>` so concurrent and repeated calls load the asset
    once; if loading or decoding fails, clear the memo so the next call retries, and let the error propagate.
- Create `lib/features/discipline/providers/bible_content_provider.dart`:
  ```dart
  typedef ChapterRef = ({String book, int chapter});
  final bibleContentServiceProvider = Provider<BibleContentService>((ref) => BibleContentService());
  final bibleChapterProvider =
      FutureProvider.autoDispose.family<BibleChapter, ChapterRef>(
        (ref, chapterRef) => ref
            .watch(bibleContentServiceProvider)
            .loadChapter(chapterRef.book, chapterRef.chapter),
      );
  ```

**Tests**

- `test/features/discipline/models/bible_text_test.dart` — `fromJson` on a two-book fixture map: fields,
  ordering, `chapterCount`, case-insensitive `book('MARK')`, `chapter` hit/miss (unknown slug, chapter 0,
  chapter past the end), unmodifiable lists.
- `test/core/services/bible_content_service_test.dart` — `TestWidgetsFlutterBinding.ensureInitialized()`,
  plain `test()`s (not `testWidgets`, so `compute` runs on real async):
  - with a fake `AssetBundle` (subclass `CachingAssetBundle` or `AssetBundle`, serving a small fixture
    JSON and counting `loadString` calls): `loadChapter` returns the right verses/bookName;
    case-insensitive slug; unknown book and out-of-range chapter throw `BibleContentNotFoundException`;
    two concurrent calls + one later call → asset loaded once; a bundle that throws once then succeeds →
    first call errors, second call succeeds (memo cleared).
  - with the real `rootBundle`: `loadChapter('mark', 5)` verse 1 equals the Mark 5:1 text above, and
    `loadBooks()` has 66 books.
- `test/features/discipline/providers/bible_content_provider_test.dart` — `ProviderContainer` with
  `bibleContentServiceProvider` overridden by a fake service (implements `BibleContentService`) →
  `container.read(bibleChapterProvider((book: 'mark', chapter: 5)).future)` returns the fake's chapter.

**Commit:** `feat(kin-23): Bible content service and chapter provider`

## Task 3: Chapter reader renders bundled WEB text

**Files**

- Create `lib/core/constants/app_strings.dart` — `abstract final class AppStrings` with `static const`
  strings used by the reader: `disciplineLabel = 'THE DISCIPLINE'`, `markAsRead = 'Mark as Read'`,
  `chapterProgress = 'CHAPTER PROGRESS'`, `chapterLoadError = "Couldn't open this chapter."`,
  `backToHome = 'Back to home'`.
- Fill `lib/shared/widgets/passage_text.dart` (currently empty) — `class PassageText extends StatelessWidget`
  with `const PassageText({super.key, required this.verseNumber, required this.text})`, rendering exactly
  what the reader's `_PassageVerse` renders today (same `Text.rich`, styles, colors). Move, don't redesign.
- Modify `lib/features/discipline/screens/chapter_reader_screen.dart`:
  - Delete `_ChapterReaderPlaceholder`, `_Verse`, `_PassageVerse`.
  - `ChapterReaderScreen` becomes a `ConsumerWidget`: read `book` / `chapter` path params (keep the
    `'mark'` / `'5'` fallbacks), `int.tryParse` the chapter. Non-integer or < 1 → error state without
    touching the provider. Otherwise watch `bibleChapterProvider((book: book, chapter: n))` and render:
    - loading → `Scaffold(backgroundColor: AppColors.parchment)` with `_ChapterReaderAppBar` (route-derived
      title, today's capitalisation logic) and a centered `CircularProgressIndicator(color: AppColors.amber)`.
    - error (any error) → same scaffold + app bar, centered `AppStrings.chapterLoadError` text and a
      `TextButton` labelled `AppStrings.backToHome` that calls `context.go('/home')`.
    - data → `_ChapterReaderBody` given the `BibleChapter`; title is `'${chapter.bookName} ${chapter.number}'`;
      verses rendered with `PassageText` (keep existing padding/spacing).
  - The three existing literals (`'THE DISCIPLINE'`, `'Mark as Read'`, `'CHAPTER PROGRESS'`) use `AppStrings`.
  - Short-chapter fix: in `_ChapterReaderBodyState.initState`, schedule `_onScroll` with
    `WidgetsBinding.instance.addPostFrameCallback` so a chapter that fits on screen (maxScrollExtent 0,
    e.g. Psalm 117) shows the Mark as Read button and 100% progress without the user scrolling.
  - Leave `chapterReaderProvider` / `markAsRead` untouched.

**Tests**

- `test/features/discipline/screens/chapter_reader_screen_test.dart` — `testWidgets`, app built as
  `ProviderScope(overrides: [bibleContentServiceProvider.overrideWithValue(fake)], child:
  MaterialApp.router(routerConfig: GoRouter(initialLocation: …, routes: [GoRoute('/chapter/:book/:chapter'
  → ChapterReaderScreen), GoRoute('/home' → Text('home'))])))`. No `AppTheme` (its GoogleFonts text theme
  would try to fetch fonts over the network in tests).
  The fake implements `BibleContentService` and returns in-memory fixtures (no asset IO in widget tests).
  - `/chapter/mark/5` → title `Mark 5`, verse numbers and fixture text visible; placeholder text gone.
  - fake that throws `BibleContentNotFoundException` → `AppStrings.chapterLoadError` shown; tapping
    `AppStrings.backToHome` navigates to `/home`.
  - `/chapter/mark/abc` → error state, and the fake's `loadChapter` was never called.
  - one-verse fixture chapter (fits on screen) → after `pumpAndSettle`, `AppStrings.markAsRead` button is
    visible (opacity 1) and `100%` is shown without scrolling.
- `test/shared/widgets/passage_text_test.dart` — renders `PassageText(verseNumber: 3, text: 'x')` and finds
  the rich text containing `3 ` and `x`.

**Commit:** `feat(kin-23): chapter reader renders bundled WEB text`
