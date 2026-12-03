import 'dart:math';

import 'package:flashcard_app/flashcard.dart';
import 'package:flashcard_app/quiz_logic.dart';
import 'package:flashcard_app/quiz_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

Flashcard card(String q, String a, [String cat = 'General']) =>
    Flashcard(question: q, answer: a, category: cat);

void main() {
  group('buildOptions', () {
    test('includes the correct answer and up to 3 distinct wrong ones', () {
      final cards = [for (var i = 0; i < 6; i++) card('Q$i', 'A$i')];
      for (var seed = 0; seed < 20; seed++) {
        final options = buildOptions(cards[0], cards, random: Random(seed));
        expect(options, hasLength(4));
        expect(options, contains('A0'));
        expect(options.toSet(), hasLength(4));
      }
    });

    test('skips answers equal to the correct one, ignoring case', () {
      final cards = [
        card('Q1', 'Dart'),
        card('Q2', ' dart '),
        card('Q3', 'Go'),
      ];
      final options = buildOptions(cards[0], cards);
      expect(options..sort(), ['Dart', 'Go']);
    });

    test('prefers distractors from the same category', () {
      final cards = [
        card('Q', 'A', 'Lang'),
        card('Q', 'B', 'Lang'),
        card('Q', 'C', 'Lang'),
        card('Q', 'D', 'Lang'),
        card('Q', 'X', 'Other'),
        card('Q', 'Y', 'Other'),
      ];
      for (var seed = 0; seed < 20; seed++) {
        final options = buildOptions(cards[0], cards, random: Random(seed));
        expect(options.toSet(), {'A', 'B', 'C', 'D'});
      }
    });

    test('returns fewer options when there are few cards', () {
      final cards = [card('Q1', 'A'), card('Q2', 'B')];
      expect(buildOptions(cards[0], cards), hasLength(2));
    });
  });

  test('buildQuiz limits the count and asks each card once', () {
    final cards = [for (var i = 0; i < 8; i++) card('Q$i', 'A$i')];
    final quiz = buildQuiz(cards, cards, count: 5);
    expect(quiz, hasLength(5));
    expect(quiz.map((q) => q.card).toSet(), hasLength(5));
    expect(buildQuiz(cards, cards), hasLength(8));
  });

  group('QuizPage', () {
    setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<void> pumpQuiz(WidgetTester tester, List<Flashcard> cards) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(home: QuizPage(cards: cards, isDarkMode: false)),
      );
      await settle(tester);
    }

    testWidgets('runs a full quiz and records results on the cards', (
      tester,
    ) async {
      final cards = [
        card('What is Flutter?', 'UI toolkit'),
        card('Flutter language?', 'Dart'),
        card('Building block?', 'Widget'),
      ];
      await pumpQuiz(tester, cards);

      await tester.tap(
        find.descendant(
          of: find.byType(SegmentedButton<int?>),
          matching: find.text('All'),
        ),
      );
      await tester.tap(find.text('Start quiz'));
      await settle(tester);

      // Answer the first question right and the rest wrong.
      for (var i = 0; i < 3; i++) {
        expect(find.text('Question ${i + 1} of 3'), findsOneWidget);
        final asked = cards.firstWhere(
          (c) => find.text(c.question).evaluate().isNotEmpty,
        );
        final wrong = cards
            .map((c) => c.answer)
            .firstWhere((a) => a != asked.answer);
        await tester.tap(find.text(i == 0 ? asked.answer : wrong));
        await settle(tester);
        await tester.tap(find.text(i == 2 ? 'See results' : 'Next'));
        await settle(tester);
      }

      expect(find.text('1 of 3 correct'), findsOneWidget);
      expect(find.text('Retry missed (2)'), findsOneWidget);
      expect(cards.map((c) => c.reviewCount).reduce((a, b) => a + b), 3);
      expect(cards.map((c) => c.correctCount).reduce((a, b) => a + b), 1);

      await tester.tap(find.text('Retry missed (2)'));
      await settle(tester);
      expect(find.text('Question 1 of 2'), findsOneWidget);
    });

    testWidgets('cannot start without enough distinct answers', (tester) async {
      await pumpQuiz(tester, [card('Q', 'Same')]);
      final start = tester.widget<FilledButton>(
        find.ancestor(
          of: find.text('Start quiz'),
          matching: find.byWidgetPredicate((w) => w is FilledButton),
        ),
      );
      expect(start.onPressed, isNull);
      expect(find.textContaining('at least 2 cards'), findsOneWidget);
    });
  });
}
