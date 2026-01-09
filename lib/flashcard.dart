import 'dart:ui';

import 'package:flutter/material.dart';

class Flashcard {
  final String question;
  final String answer;
  final String category;
  final Color accentColor;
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
  });

  /// Calculate accuracy percentage
  double getAccuracy() {
    if (reviewCount == 0) return 0;
    return (correctCount / reviewCount) * 100;
  }

  /// Update card statistics
  void recordReview(bool isCorrect) {
    reviewCount++;
    if (isCorrect) {
      correctCount++;
    }
    lastReviewedDate = DateTime.now();
  }
}
