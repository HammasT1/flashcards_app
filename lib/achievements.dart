import 'package:flutter/material.dart';

import 'flashcard.dart';
import 'stats_logic.dart';

/// The numbers achievements are measured against.
class AchievementData {
  final int totalReviews;
  final int studyStreak;
  final int masteredCount;
  final int cardCount;
  final int categoriesStudied;
  final int cardsAdded;
  final int perfectQuizzes;
  final int bestChallengeScore;
  final int bestChallengeCombo;
  final int bestAnswerStreak;

  const AchievementData({
    this.totalReviews = 0,
    this.studyStreak = 0,
    this.masteredCount = 0,
    this.cardCount = 0,
    this.categoriesStudied = 0,
    this.cardsAdded = 0,
    this.perfectQuizzes = 0,
    this.bestChallengeScore = 0,
    this.bestChallengeCombo = 0,
    this.bestAnswerStreak = 0,
  });
}

class Achievement {
  final String id;
  final String title;
  final String description;
  final IconData icon;
  final int target;
  final int Function(AchievementData d) measure;

  const Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.target,
    required this.measure,
  });

  /// Progress towards [target], capped at [target].
  int progress(AchievementData d) => measure(d).clamp(0, target);
}

/// Every achievement, in the order they're shown.
final List<Achievement> kAchievements = [
  // Reviews
  Achievement(
    id: 'reviews_1',
    title: 'First steps',
    description: 'Review your first card',
    icon: Icons.school_outlined,
    target: 1,
    measure: (d) => d.totalReviews,
  ),
  Achievement(
    id: 'reviews_50',
    title: 'Getting serious',
    description: 'Review 50 cards',
    icon: Icons.menu_book_outlined,
    target: 50,
    measure: (d) => d.totalReviews,
  ),
  Achievement(
    id: 'reviews_100',
    title: 'Century',
    description: 'Review 100 cards',
    icon: Icons.military_tech_outlined,
    target: 100,
    measure: (d) => d.totalReviews,
  ),
  Achievement(
    id: 'reviews_500',
    title: 'Review machine',
    description: 'Review 500 cards',
    icon: Icons.precision_manufacturing_outlined,
    target: 500,
    measure: (d) => d.totalReviews,
  ),
  // Daily streak
  Achievement(
    id: 'streak_3',
    title: 'On a roll',
    description: 'Study 3 days in a row',
    icon: Icons.local_fire_department_outlined,
    target: 3,
    measure: (d) => d.studyStreak,
  ),
  Achievement(
    id: 'streak_7',
    title: 'Week warrior',
    description: 'Study 7 days in a row',
    icon: Icons.calendar_month_outlined,
    target: 7,
    measure: (d) => d.studyStreak,
  ),
  Achievement(
    id: 'streak_30',
    title: 'Unstoppable',
    description: 'Study 30 days in a row',
    icon: Icons.whatshot,
    target: 30,
    measure: (d) => d.studyStreak,
  ),
  // Mastery
  Achievement(
    id: 'mastered_1',
    title: 'First mastery',
    description:
        'Master a card ($kMasteredMinReviews+ reviews, '
        '${(kMasteredMinAccuracy * 100).round()}%+ right)',
    icon: Icons.workspace_premium_outlined,
    target: 1,
    measure: (d) => d.masteredCount,
  ),
  Achievement(
    id: 'mastered_10',
    title: 'Master of ten',
    description: 'Master 10 cards',
    icon: Icons.emoji_events_outlined,
    target: 10,
    measure: (d) => d.masteredCount,
  ),
  Achievement(
    id: 'explorer',
    title: 'Explorer',
    description: 'Review cards in 3 different categories',
    icon: Icons.explore_outlined,
    target: 3,
    measure: (d) => d.categoriesStudied,
  ),
  // Deck
  Achievement(
    id: 'creator',
    title: 'Card creator',
    description: 'Add your first card',
    icon: Icons.add_card_outlined,
    target: 1,
    measure: (d) => d.cardsAdded,
  ),
  Achievement(
    id: 'deck_25',
    title: 'Deck builder',
    description: 'Have 25 cards in your deck',
    icon: Icons.style_outlined,
    target: 25,
    measure: (d) => d.cardCount,
  ),
  // Modes
  Achievement(
    id: 'answer_streak_10',
    title: 'Sharpshooter',
    description: 'Get 10 answers right in a row on the home screen',
    icon: Icons.gps_fixed,
    target: 10,
    measure: (d) => d.bestAnswerStreak,
  ),
  Achievement(
    id: 'perfect_quiz',
    title: 'Perfect quiz',
    description: 'Score 100% in a quiz of 3+ questions',
    icon: Icons.quiz_outlined,
    target: 1,
    measure: (d) => d.perfectQuizzes,
  ),
  Achievement(
    id: 'combo_5',
    title: 'Combo x5',
    description: 'Get 5 right in a row in a challenge',
    icon: Icons.bolt,
    target: 5,
    measure: (d) => d.bestChallengeCombo,
  ),
  Achievement(
    id: 'challenge_1000',
    title: 'Speed demon',
    description: 'Score 1000+ points in one challenge',
    icon: Icons.speed,
    target: 1000,
    measure: (d) => d.bestChallengeScore,
  ),
];

/// Quizzes need at least this many questions to count as "perfect".
const kPerfectQuizMinQuestions = 3;

/// Unlocked achievements plus the event counters that can't be worked out
/// from the cards (quiz and challenge results, cards added).
///
/// Once unlocked, an achievement stays unlocked, even after a stats reset.
class AchievementTracker {
  final Map<String, DateTime> unlocked = {};
  int cardsAdded = 0;
  int perfectQuizzes = 0;
  int bestChallengeScore = 0;
  int bestChallengeCombo = 0;

  void recordQuiz(int correct, int total) {
    if (total >= kPerfectQuizMinQuestions && correct == total) {
      perfectQuizzes++;
    }
  }

  void recordChallenge(int score, int bestCombo) {
    if (score > bestChallengeScore) bestChallengeScore = score;
    if (bestCombo > bestChallengeCombo) bestChallengeCombo = bestCombo;
  }

  AchievementData data(
    List<Flashcard> cards, {
    int bestAnswerStreak = 0,
    DateTime? now,
  }) {
    final stats = StudyStats(cards, now: now);
    return AchievementData(
      totalReviews: stats.totalReviews,
      studyStreak: stats.studyStreak,
      masteredCount: stats.masteredCount,
      cardCount: cards.length,
      categoriesStudied: stats.categories.length,
      cardsAdded: cardsAdded,
      perfectQuizzes: perfectQuizzes,
      bestChallengeScore: bestChallengeScore,
      bestChallengeCombo: bestChallengeCombo,
      bestAnswerStreak: bestAnswerStreak,
    );
  }

  /// Unlocks every achievement whose target is now reached and returns the
  /// ones unlocked by this call.
  List<Achievement> check(
    List<Flashcard> cards, {
    int bestAnswerStreak = 0,
    DateTime? now,
  }) {
    final d = data(cards, bestAnswerStreak: bestAnswerStreak, now: now);
    final newly = <Achievement>[];
    for (final a in kAchievements) {
      if (unlocked.containsKey(a.id)) continue;
      if (a.measure(d) >= a.target) {
        unlocked[a.id] = now ?? DateTime.now();
        newly.add(a);
      }
    }
    return newly;
  }
}
