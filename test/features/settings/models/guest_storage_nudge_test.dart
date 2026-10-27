import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/features/settings/models/guest_storage_nudge.dart';

void main() {
  group('showProfileGuestNudge', () {
    test('shown for guests', () {
      expect(showProfileGuestNudge(isGuest: true), isTrue);
    });

    test('hidden when signed in', () {
      expect(showProfileGuestNudge(isGuest: false), isFalse);
    });
  });

  group('showHomeGuestNudge', () {
    final now = DateTime.utc(2026, 10, 27, 18);

    test('hidden when not a guest', () {
      expect(
        showHomeGuestNudge(
          isGuest: false,
          completedChapterCount: 10,
          homeDismissedAt: null,
          now: now,
        ),
        isFalse,
      );
    });

    test('hidden before 3 completed chapters', () {
      expect(
        showHomeGuestNudge(
          isGuest: true,
          completedChapterCount: 2,
          homeDismissedAt: null,
          now: now,
        ),
        isFalse,
      );
    });

    test('shown at 3 completed chapters with no dismiss', () {
      expect(
        showHomeGuestNudge(
          isGuest: true,
          completedChapterCount: 3,
          homeDismissedAt: null,
          now: now,
        ),
        isTrue,
      );
    });

    test('hidden within 7 days of dismiss', () {
      expect(
        showHomeGuestNudge(
          isGuest: true,
          completedChapterCount: 5,
          homeDismissedAt: now.subtract(const Duration(days: 6, hours: 23)),
          now: now,
        ),
        isFalse,
      );
    });

    test('shown again at exactly 7 days after dismiss', () {
      expect(
        showHomeGuestNudge(
          isGuest: true,
          completedChapterCount: 5,
          homeDismissedAt: now.subtract(const Duration(days: 7)),
          now: now,
        ),
        isTrue,
      );
    });
  });
}
