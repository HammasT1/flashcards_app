import 'dart:ui';

import 'package:flutter/material.dart';

class Flashcard {
  String question;
  String answer;
  String category;
  Color accentColor;
  bool isFavorite;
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
  void recordReview(bool isCorrect) {
    reviewCount++;
    if (isCorrect) {
      correctCount++;
    }
    lastReviewedDate = DateTime.now();
  }
}
