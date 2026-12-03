import 'package:flashcard_app/challenge_page.dart';
import 'package:flashcard_app/flashcard.dart';
import 'package:flashcard_app/quiz_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  final cards = [
    Flashcard(question: 'Q1', answer: 'A1'),
    Flashcard(question: 'Q2', answer: 'A2'),
  ];

  Future<void> expectThemed(
    WidgetTester tester,
    Widget page,
    String text,
    Brightness brightness,
  ) async {
    await tester.pumpWidget(MaterialApp(home: page));
    // Let the entrance animations finish.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final context = tester.element(find.text(text));
    expect(Theme.of(context).brightness, brightness);
  }

  for (final dark in [true, false]) {
    final brightness = dark ? Brightness.dark : Brightness.light;

    testWidgets('quiz setup uses $brightness theme', (tester) async {
      await expectThemed(
        tester,
        QuizPage(cards: cards, isDarkMode: dark),
        'Category',
        brightness,
      );
    });

    testWidgets('challenge setup uses $brightness theme', (tester) async {
      await expectThemed(
        tester,
        ChallengePage(
          cards: cards,
          isDarkMode: dark,
          bestScore: 0,
          onNewBest: (_) {},
        ),
        'Time per card',
        brightness,
      );
    });
  }
}
