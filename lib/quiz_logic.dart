import 'dart:math';

import 'flashcard.dart';

/// One multiple-choice question built from a [Flashcard].
class QuizQuestion {
  final Flashcard card;

  /// Shuffled answer options; exactly one equals [card.answer].
  final List<String> options;

  int? selectedIndex;

  QuizQuestion({required this.card, required this.options});

  int get correctIndex => options.indexOf(card.answer);
  bool get isAnswered => selectedIndex != null;
  bool get isCorrect => selectedIndex == correctIndex;
}

String _normalize(String s) => s.trim().toLowerCase();

/// Builds up to [optionCount] options for [card]: its own answer plus wrong
/// answers taken from other cards in [allCards].
///
/// Wrong answers from the same category are preferred, since they make
/// better distractors. Answers that match the correct one (ignoring case and
/// spaces) and duplicates are skipped, so every option is distinct.
List<String> buildOptions(
  Flashcard card,
  List<Flashcard> allCards, {
  int optionCount = 4,
  Random? random,
}) {
  final rng = random ?? Random();
  final seen = {_normalize(card.answer)};

  List<String> pick(Iterable<Flashcard> source) {
    final answers = <String>[];
    for (final other in source) {
      if (identical(other, card)) continue;
      if (seen.add(_normalize(other.answer))) answers.add(other.answer);
    }
    return answers..shuffle(rng);
  }

  final others = allCards.where((c) => !identical(c, card)).toList();
  final sameCategory = pick(others.where((c) => c.category == card.category));
  final otherCategory = pick(others.where((c) => c.category != card.category));

  final options = [
    card.answer,
    ...[...sameCategory, ...otherCategory].take(optionCount - 1),
  ]..shuffle(rng);
  return options;
}

/// Number of distinct answers across [cards]. A quiz needs at least 2 so
/// that every question has a wrong option.
int distinctAnswerCount(List<Flashcard> cards) =>
    cards.map((c) => _normalize(c.answer)).toSet().length;

/// Builds a quiz from [pool] (the cards to be asked), drawing wrong answers
/// from [allCards]. Questions are in random order; [count] limits how many.
List<QuizQuestion> buildQuiz(
  List<Flashcard> pool,
  List<Flashcard> allCards, {
  int? count,
  Random? random,
}) {
  final rng = random ?? Random();
  final cards = List<Flashcard>.from(pool)..shuffle(rng);
  final selected = count == null ? cards : cards.take(count);
  return [
    for (final card in selected)
      QuizQuestion(
        card: card,
        options: buildOptions(card, allCards, random: rng),
      ),
  ];
}
