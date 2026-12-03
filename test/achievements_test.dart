import 'package:flashcard_app/achievements.dart';
import 'package:flashcard_app/achievements_page.dart';
import 'package:flashcard_app/flashcard.dart';
import 'package:flashcard_app/main.dart';
import 'package:flashcard_app/quiz_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

final now = DateTime(2026, 12, 3, 15);

Flashcard card(String q, {String cat = 'General'}) =>
    Flashcard(question: q, answer: 'A $q', category: cat);

Set<String> ids(List<Achievement> list) => list.map((a) => a.id).toSet();

void main() {
  test('achievement ids are unique', () {
    expect(
      kAchievements.map((a) => a.id).toSet(),
      hasLength(kAchievements.length),
    );
  });

  group('AchievementTracker', () {
    test('nothing unlocks with no activity', () {
      expect(AchievementTracker().check([card('Q')], now: now), isEmpty);
    });

    test('first review unlocks First steps, only once', () {
      final t = AchievementTracker();
      final c = card('Q');
      c.recordReview(true, at: now);
      expect(ids(t.check([c], now: now)), {'reviews_1'});
      expect(t.check([c], now: now), isEmpty);
      expect(t.unlocked['reviews_1'], now);
    });

    test('unlocked achievements survive a stats reset', () {
      final t = AchievementTracker();
      final c = card('Q')..recordReview(true, at: now);
      t.check([c], now: now);
      c.resetStats();
      t.check([c], now: now);
      expect(t.unlocked, contains('reviews_1'));
    });

    test('daily streak and categories', () {
      final t = AchievementTracker();
      final cards = [
        card('a', cat: 'A'),
        card('b', cat: 'B'),
        card('c', cat: 'C'),
      ];
      for (var d = 0; d < 3; d++) {
        cards[d].recordReview(true, at: DateTime(2026, 12, 3 - d, 9));
      }
      final unlocked = ids(t.check(cards, now: now));
      expect(unlocked, containsAll(['streak_3', 'explorer', 'reviews_1']));
      expect(unlocked, isNot(contains('streak_7')));
    });

    test('perfect quiz needs 3+ questions, all right', () {
      final t = AchievementTracker()
        ..recordQuiz(2, 2)
        ..recordQuiz(4, 5);
      expect(t.perfectQuizzes, 0);
      t.recordQuiz(3, 3);
      expect(ids(t.check([], now: now)), contains('perfect_quiz'));
    });

    test('challenge keeps the best score and combo', () {
      final t = AchievementTracker()
        ..recordChallenge(1200, 2)
        ..recordChallenge(300, 5);
      expect(t.bestChallengeScore, 1200);
      expect(t.bestChallengeCombo, 5);
      expect(
        ids(t.check([], now: now)),
        containsAll(['challenge_1000', 'combo_5']),
      );
    });

    test('progress is capped at the target', () {
      final a = kAchievements.firstWhere((a) => a.id == 'reviews_50');
      expect(a.progress(const AchievementData(totalReviews: 80)), 50);
      expect(a.progress(const AchievementData(totalReviews: 7)), 7);
    });
  });

  group('UI', () {
    setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    void bigScreen(WidgetTester tester) {
      tester.view.physicalSize = const Size(1200, 2600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
    }

    testWidgets('page shows unlocked count, dates and progress', (
      tester,
    ) async {
      bigScreen(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: AchievementsPage(
            unlocked: {'reviews_1': now},
            data: const AchievementData(totalReviews: 7),
            isDarkMode: false,
          ),
        ),
      );
      await settle(tester);
      expect(
        find.text('1 of ${kAchievements.length} unlocked'),
        findsOneWidget,
      );
      expect(find.text('Unlocked 3 Dec'), findsOneWidget);
      expect(find.text('7 / 50'), findsOneWidget); // Getting serious
      expect(tester.takeException(), isNull);
    });

    testWidgets('first correct answer on home unlocks First steps', (
      tester,
    ) async {
      bigScreen(tester);
      await tester.pumpWidget(const FlashcardApp());
      await settle(tester);

      await tester.tap(find.text('Correct'));
      await settle(tester);
      expect(find.text('🏆 Achievement unlocked: First steps'), findsOneWidget);

      await tester.tap(find.text('View'));
      await settle(tester);
      expect(find.text('Achievements'), findsOneWidget);
      // The unlock message doesn't follow onto the achievements page.
      expect(find.text('View'), findsNothing);
      expect(
        find.textContaining('of ${kAchievements.length} unlocked'),
        findsOneWidget,
      );
    });

    testWidgets('quiz reports results, but not "Retry missed" rounds', (
      tester,
    ) async {
      bigScreen(tester);
      final cards = [card('Q1'), card('Q2'), card('Q3')];
      final reported = <(int, int)>[];
      await tester.pumpWidget(
        MaterialApp(
          home: QuizPage(
            cards: cards,
            isDarkMode: false,
            onFinished: (c, t) => reported.add((c, t)),
          ),
        ),
      );
      await settle(tester);

      Future<void> playAll({required bool right}) async {
        while (find.text('See results').evaluate().isEmpty) {
          final asked = cards.firstWhere(
            (c) => find.text(c.question).evaluate().isNotEmpty,
          );
          final pick = right
              ? asked.answer
              : cards.map((c) => c.answer).firstWhere((a) => a != asked.answer);
          await tester.tap(find.text(pick));
          await settle(tester);
          if (find.text('Next').evaluate().isNotEmpty) {
            await tester.tap(find.text('Next'));
            await settle(tester);
          }
        }
        await tester.tap(find.text('See results'));
        await settle(tester);
      }

      await tester.tap(find.text('Start quiz'));
      await settle(tester);
      await playAll(right: false);
      expect(reported, [(0, 3)]);

      await tester.tap(find.text('Retry missed (3)'));
      await settle(tester);
      await playAll(right: true);
      expect(reported, [(0, 3)]); // retry not reported
    });

    testWidgets('achievements open from the menu', (tester) async {
      bigScreen(tester);
      await tester.pumpWidget(const FlashcardApp());
      await settle(tester);
      await tester.tap(find.byTooltip('More'));
      await settle(tester);
      await tester.tap(find.text('Achievements'));
      await settle(tester);
      expect(
        find.text('0 of ${kAchievements.length} unlocked'),
        findsOneWidget,
      );
    });
  });
}
