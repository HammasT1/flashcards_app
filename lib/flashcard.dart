import 'package:flutter/material.dart';

/// One answer given for a card: when, and whether it was right.
class ReviewRecord {
  final DateTime time;
  final bool correct;

  const ReviewRecord(this.time, this.correct);
}

class Flashcard {
  String question;
  String answer;
  String category;
  Color accentColor;
  bool isFavorite;

  /// Every review of this card, oldest first. Feeds the stats dashboard.
  final List<ReviewRecord> history = [];
  int reviewCount;
  int correctCount;
  DateTime? lastReviewedDate;
  String difficulty; // easy, medium, hard
  double userRating; // 0-5 stars

  Flashcard({
    required this.question,
    required this.answer,
    this.category = "General",
    this.accentColor = Colors.indigo,
    this.reviewCount = 0,
    this.correctCount = 0,
    this.lastReviewedDate,
    this.difficulty = "medium",
    this.userRating = 0.0,
    this.isFavorite = false,
  });

  Flashcard.withCategory(
    this.category,
    this.accentColor, {
    required this.question,
    required this.answer,
    this.reviewCount = 0,
    this.correctCount = 0,
    this.lastReviewedDate,
    this.difficulty = "medium",
    this.userRating = 0.0,
    this.isFavorite = false,
  });

  /// Calculate accuracy percentage
  double getAccuracy() {
    if (reviewCount == 0) return 0;
    return (correctCount / reviewCount) * 100;
  }

  /// Update card statistics
  void recordReview(bool isCorrect, {DateTime? at}) {
    final time = at ?? DateTime.now();
    reviewCount++;
    if (isCorrect) {
      correctCount++;
    }
    lastReviewedDate = time;
    history.add(ReviewRecord(time, isCorrect));
  }

  /// Clear review stats and history (used by "Reset statistics").
  void resetStats() {
    reviewCount = 0;
    correctCount = 0;
    lastReviewedDate = null;
    history.clear();
  }
}
