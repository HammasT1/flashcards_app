import 'package:flashcard_app/challenge_page.dart';
import 'package:flashcard_app/flashcard.dart';
import 'package:flashcard_app/quiz_logic.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

Flashcard card(String q, String a) => Flashcard(question: q, answer: a);

void main() {
  group('challengePoints', () {
    const limit = Duration(seconds: 10);

    test('wrong or timed out scores nothing', () {
      expect(
        challengePoints(correct: false, remaining: limit, limit: limit),
        0,
      );
    });

    test('instant correct answer gets the full speed bonus', () {
      expect(
        challengePoints(correct: true, remaining: limit, limit: limit),
        200,
      );
    });

    test('bonus shrinks with time used', () {
      expect(
        challengePoints(
          correct: true,
          remaining: const Duration(seconds: 5),
          limit: limit,
        ),
        150,
      );
      expect(
        challengePoints(correct: true, remaining: Duration.zero, limit: limit),
        100,
      );
    });
  });

  test('a timed-out question is answered but not correct', () {
    final q = QuizQuestion(card: card('Q', 'A'), options: ['A', 'B']);
    expect(q.isAnswered, isFalse);
    q.timedOut = true;
    expect(q.isAnswered, isTrue);
    expect(q.isCorrect, isFalse);
  });

  group('ChallengePage', () {
    setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

    late List<Flashcard> cards;
    late List<int> newBests;

    Future<void> pump(WidgetTester tester, Duration d, {int steps = 10}) async {
      for (var i = 0; i < steps; i++) {
        await tester.pump(d ~/ steps);
      }
    }

    Future<void> startChallenge(WidgetTester tester, {int best = 0}) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      cards = [card('Q1', 'Alpha'), card('Q2', 'Beta'), card('Q3', 'Gamma')];
      newBests = [];
      await tester.pumpWidget(
        MaterialApp(
          home: ChallengePage(
            cards: cards,
            isDarkMode: false,
            bestScore: best,
            onNewBest: newBests.add,
          ),
        ),
      );
      await pump(tester, const Duration(milliseconds: 500));
      // 5 seconds per card.
      await tester.tap(find.text('5s'));
      await tester.tap(find.text('Start challenge'));
      await pump(tester, const Duration(milliseconds: 300));
    }

    Flashcard asked() =>
        cards.firstWhere((c) => find.text(c.question).evaluate().isNotEmpty);

    testWidgets('fast correct answers score, timeouts do not', (tester) async {
      await startChallenge(tester);
      expect(find.text('1 / 3'), findsOneWidget);

      // Q1: answer correctly straight away -> close to 200 points.
      await tester.tap(find.text(asked().answer));
      await pump(tester, const Duration(milliseconds: 100));
      expect(find.textContaining('+'), findsOneWidget);
      await pump(tester, const Duration(seconds: 1));
      expect(find.text('2 / 3'), findsOneWidget);

      // Q2: let the timer run out.
      await pump(tester, const Duration(seconds: 5), steps: 50);
      expect(find.text("⏰ Time's up!"), findsOneWidget);
      await pump(tester, const Duration(seconds: 2));
      expect(find.text('3 / 3'), findsOneWidget);

      // Q3: answer correctly.
      await tester.tap(find.text(asked().answer));
      await pump(tester, const Duration(seconds: 1));

      expect(find.text('Challenge results'), findsOneWidget);
      expect(find.text('2/3'), findsOneWidget); // correct
      expect(find.text('1'), findsOneWidget); // timeouts
      expect(find.text('x1'), findsOneWidget); // best combo
      expect(find.textContaining('Time ran out', findRichText: true), findsOne);
      expect(find.text('New best score!'), findsOneWidget);
      expect(newBests, hasLength(1));
      expect(newBests.single, greaterThan(300));

      expect(cards.fold(0, (a, c) => a + c.reviewCount), 3);
      expect(cards.fold(0, (a, c) => a + c.correctCount), 2);
    });

    testWidgets('pause hides the question and stops the clock', (tester) async {
      await startChallenge(tester);
      final question = asked().question;

      await tester.tap(find.byTooltip('Pause'));
      await pump(tester, const Duration(milliseconds: 100));
      expect(find.text('Paused'), findsOneWidget);
      expect(find.text(question), findsNothing);

      // Much longer than the 5s limit: no timeout while paused.
      await pump(tester, const Duration(seconds: 10), steps: 20);
      await tester.tap(find.text('Resume'));
      await pump(tester, const Duration(milliseconds: 100));
      expect(find.text(question), findsOneWidget);
      expect(find.text("⏰ Time's up!"), findsNothing);
      expect(find.text('1 / 3'), findsOneWidget);
    });

    testWidgets('no new best when the score is lower', (tester) async {
      await startChallenge(tester, best: 10000);
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.text(asked().answer));
        await pump(tester, const Duration(seconds: 1));
      }
      expect(find.text('Challenge results'), findsOneWidget);
      expect(find.text('New best score!'), findsNothing);
      expect(find.text('Best: 10000'), findsOneWidget);
      expect(newBests, isEmpty);
    });
  });
}
