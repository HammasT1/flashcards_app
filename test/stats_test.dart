import 'package:flashcard_app/flashcard.dart';
import 'package:flashcard_app/stats_logic.dart';
import 'package:flashcard_app/stats_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

// Thursday 3 Dec 2026, mid-afternoon.
final now = DateTime(2026, 12, 3, 15);
DateTime daysAgo(int n, [int hour = 10]) =>
    DateTime(now.year, now.month, now.day - n, hour);

Flashcard card(String q, {String cat = 'General'}) =>
    Flashcard(question: q, answer: 'A $q', category: cat);

void review(Flashcard c, int daysBack, bool correct, [int hour = 10]) =>
    c.recordReview(correct, at: daysAgo(daysBack, hour));

void main() {
  group('StudyStats', () {
    test('empty cards give zeros', () {
      final s = StudyStats([card('Q')], now: now);
      expect(s.totalReviews, 0);
      expect(s.accuracy, 0);
      expect(s.studyStreak, 0);
      expect(s.categories, isEmpty);
      expect(s.hardestCards(), isEmpty);
      expect(s.lastDays(14), hasLength(14));
      expect(s.lastDays(14).last.day, DateTime(2026, 12, 3));
    });

    test('groups reviews by calendar day across cards', () {
      final a = card('A'), b = card('B');
      review(a, 0, true, 9);
      review(a, 0, false, 23);
      review(b, 0, true);
      review(b, 2, true);
      final s = StudyStats([a, b], now: now);
      expect(s.reviewsToday, 3);
      expect(s.byDay[DateTime(2026, 12, 3)]!.correct, 2);
      expect(s.byDay[DateTime(2026, 12, 1)]!.total, 1);
      expect(s.totalReviews, 4);
      expect(s.accuracy, 0.75);
    });

    test('streak counts back from today, or from yesterday if none today', () {
      final a = card('A');
      for (final d in [1, 2, 3, 5]) {
        review(a, d, true);
      }
      expect(StudyStats([a], now: now).studyStreak, 3);
      review(a, 0, true);
      expect(StudyStats([a], now: now).studyStreak, 4);
    });

    test('streak works across a month boundary', () {
      final a = card('A');
      // 3 Dec back to 28 Nov = 6 days.
      for (var d = 0; d < 6; d++) {
        review(a, d, true);
      }
      expect(StudyStats([a], now: now).studyStreak, 6);
    });

    test('mastered needs 3+ reviews at 80%+', () {
      final m = card('M'), few = card('F'), weak = card('W');
      for (var i = 0; i < 5; i++) {
        review(m, 0, i != 0); // 4/5 = 80%
      }
      review(few, 0, true);
      review(few, 0, true); // only 2 reviews
      for (var i = 0; i < 4; i++) {
        review(weak, 0, i < 2); // 50%
      }
      final s = StudyStats([m, few, weak], now: now);
      expect(s.masteredCount, 1);
      expect(s.isMastered(m), isTrue);
    });

    test('categories sorted by accuracy, unreviewed ones left out', () {
      final lang = card('L', cat: 'Language'),
          fw = card('F', cat: 'Framework'),
          none = card('N', cat: 'Unused');
      review(lang, 0, true);
      review(lang, 0, false);
      review(fw, 0, true);
      final cats = StudyStats([lang, fw, none], now: now).categories;
      expect(cats.map((c) => c.category), ['Framework', 'Language']);
      expect(cats.last.accuracy, 0.5);
    });

    test('hardest cards: lowest accuracy first, 2+ reviews, not perfect', () {
      final bad = card('bad'), ok = card('ok'), perfect = card('perfect');
      final once = card('once');
      for (final r in [false, false, true]) {
        review(bad, 0, r);
      }
      for (final r in [true, true, false]) {
        review(ok, 0, r);
      }
      review(perfect, 0, true);
      review(perfect, 0, true);
      review(once, 0, false);
      final hardest = StudyStats([
        ok,
        perfect,
        once,
        bad,
      ], now: now).hardestCards();
      expect(hardest, [bad, ok]);
    });
  });

  test('resetStats clears counts and history', () {
    final a = card('A');
    review(a, 0, true);
    a.resetStats();
    expect(a.reviewCount, 0);
    expect(a.history, isEmpty);
    expect(a.lastReviewedDate, isNull);
  });

  group('StatsPage', () {
    setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

    Future<void> pumpStats(WidgetTester tester, List<Flashcard> cards) async {
      tester.view.physicalSize = const Size(1080, 4000);
      tester.view.devicePixelRatio = 2.6;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: StatsPage(cards: cards, isDarkMode: false, now: now),
        ),
      );
      // Let the entrance animations finish.
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    testWidgets('empty state', (tester) async {
      await pumpStats(tester, [card('Q')]);
      expect(find.textContaining('No reviews yet'), findsOneWidget);
      expect(find.text('No categories studied yet.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows totals, categories, hardest cards and tooltips', (
      tester,
    ) async {
      final lang = card('What language?', cat: 'Language');
      final fw = card('What is Flutter?', cat: 'Framework');
      review(lang, 0, false);
      review(lang, 0, false);
      review(lang, 1, true);
      review(fw, 1, true);
      await pumpStats(tester, [lang, fw]);

      expect(find.text('4'), findsOneWidget); // total reviews
      expect(find.text('50%'), findsWidgets); // accuracy (and Language)
      expect(find.text('2 today'), findsOneWidget);
      expect(find.text('Language'), findsOneWidget);
      expect(find.text('Framework'), findsOneWidget);
      expect(find.text('What language?'), findsOneWidget); // needs practice
      expect(find.text('What is Flutter?'), findsNothing); // 1 review only

      // Today's bar tooltip carries the exact numbers.
      expect(
        find.byTooltip('Thu 3 Dec: 2 reviews, 0 correct'),
        findsNWidgets(2), // heatmap cell + column
      );
      expect(tester.takeException(), isNull);
    });
  });
}
