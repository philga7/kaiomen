class BibleBookSummary {
  const BibleBookSummary({
    required this.slug,
    required this.name,
    required this.testament,
    required this.chapterCount,
  });

  factory BibleBookSummary.fromJson(Map<String, dynamic> json) {
    return BibleBookSummary(
      slug: json['slug'] as String,
      name: json['name'] as String,
      testament: json['testament'] as String,
      chapterCount: (json['chapterCount'] as num).toInt(),
    );
  }

  final String slug;
  final String name;

  /// `old` or `new`, as stored in the asset.
  final String testament;
  final int chapterCount;
}

class BibleVerse {
  const BibleVerse({required this.number, required this.text});

  factory BibleVerse.fromJson(Map<String, dynamic> json) {
    return BibleVerse(
      number: (json['number'] as num).toInt(),
      text: json['text'] as String,
    );
  }

  final int number;
  final String text;
}

class BibleChapter {
  const BibleChapter({
    required this.bookSlug,
    required this.bookName,
    required this.number,
    required this.verses,
  });

  factory BibleChapter.fromJson(
    Map<String, dynamic> json, {
    required String bookSlug,
    required String bookName,
  }) {
    final rawVerses = json['verses'] as List;
    return BibleChapter(
      bookSlug: bookSlug,
      bookName: bookName,
      number: (json['number'] as num).toInt(),
      verses: List<BibleVerse>.unmodifiable(
        rawVerses.map(
          (verse) => BibleVerse.fromJson(verse as Map<String, dynamic>),
        ),
      ),
    );
  }

  final String bookSlug;
  final String bookName;
  final int number;
  final List<BibleVerse> verses;
}

class BibleBook {
  const BibleBook({
    required this.slug,
    required this.name,
    required this.testament,
    required this.chapters,
  });

  factory BibleBook.fromJson(Map<String, dynamic> json) {
    final slug = json['slug'] as String;
    final name = json['name'] as String;
    final rawChapters = json['chapters'] as List;
    return BibleBook(
      slug: slug,
      name: name,
      testament: json['testament'] as String,
      chapters: List<BibleChapter>.unmodifiable(
        rawChapters.map(
          (chapter) => BibleChapter.fromJson(
            chapter as Map<String, dynamic>,
            bookSlug: slug,
            bookName: name,
          ),
        ),
      ),
    );
  }

  final String slug;
  final String name;

  /// `old` or `new`, as stored in the asset.
  final String testament;
  final List<BibleChapter> chapters;

  int get chapterCount => chapters.length;
}

class BibleText {
  const BibleText({required this.translation, required this.books});

  factory BibleText.fromJson(Map<String, dynamic> json) {
    final rawBooks = json['books'] as List;
    return BibleText(
      translation: json['translation'] as String,
      books: List<BibleBook>.unmodifiable(
        rawBooks.map(
          (book) => BibleBook.fromJson(book as Map<String, dynamic>),
        ),
      ),
    );
  }

  final String translation;
  final List<BibleBook> books;

  BibleBook? book(String slug) {
    final normalized = slug.trim().toLowerCase();
    for (final book in books) {
      if (book.slug == normalized) return book;
    }
    return null;
  }

  /// Chapters are stored ascending from 1 with no gaps.
  BibleChapter? chapter(String slug, int number) {
    final match = book(slug);
    if (match == null || number < 1 || number > match.chapterCount) {
      return null;
    }
    return match.chapters[number - 1];
  }
}
