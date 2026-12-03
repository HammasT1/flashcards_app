import 'flashcard.dart';

/// Reviews on one calendar day.
class DayStat {
  final DateTime day;
  final int total;
  final int correct;

  const DayStat(this.day, this.total, this.correct);
}

/// Review totals for one category.
class CategoryStat {
  final String category;
  final int total;
  final int correct;

  const CategoryStat(this.category, this.total, this.correct);

  double get accuracy => total == 0 ? 0 : correct / total;
}

/// A card counts as mastered after at least this many reviews...
const kMasteredMinReviews = 3;

/// ...with at least this accuracy.
const kMasteredMinAccuracy = 0.8;

DateTime dateOnly(DateTime t) => DateTime(t.year, t.month, t.day);

/// Everything the stats dashboard shows, computed from the cards' histories.
class StudyStats {
  final List<Flashcard> cards;
  final DateTime today;

  /// Reviews per calendar day, only for days with reviews.
  late final Map<DateTime, DayStat> byDay = _byDay();

  StudyStats(this.cards, {DateTime? now})
    : today = dateOnly(now ?? DateTime.now());

  int get totalReviews => cards.fold(0, (a, c) => a + c.reviewCount);
  int get totalCorrect => cards.fold(0, (a, c) => a + c.correctCount);
  double get accuracy => totalReviews == 0 ? 0 : totalCorrect / totalReviews;

  int get reviewsToday => byDay[today]?.total ?? 0;

  bool isMastered(Flashcard c) =>
      c.reviewCount >= kMasteredMinReviews &&
      c.correctCount / c.reviewCount >= kMasteredMinAccuracy;

  int get masteredCount => cards.where(isMastered).length;

  Map<DateTime, DayStat> _byDay() {
    final totals = <DateTime, (int, int)>{};
    for (final card in cards) {
      for (final r in card.history) {
        final d = dateOnly(r.time);
        final (t, c) = totals[d] ?? (0, 0);
        totals[d] = (t + 1, c + (r.correct ? 1 : 0));
      }
    }
    return {
      for (final e in totals.entries)
        e.key: DayStat(e.key, e.value.$1, e.value.$2),
    };
  }

  /// The last [count] days ending today, oldest first, including empty days.
  List<DayStat> lastDays(int count) => [
    for (var i = count - 1; i >= 0; i--)
      () {
        final d = DateTime(today.year, today.month, today.day - i);
        return byDay[d] ?? DayStat(d, 0, 0);
      }(),
  ];

  /// Consecutive days with at least one review, ending today. If nothing has
  /// been studied today yet, the streak still counts up to yesterday.
  int get studyStreak {
    var day = byDay.containsKey(today)
        ? today
        : DateTime(today.year, today.month, today.day - 1);
    var streak = 0;
    while (byDay.containsKey(day)) {
      streak++;
      day = DateTime(day.year, day.month, day.day - 1);
    }
    return streak;
  }

  /// Categories that have been reviewed, highest accuracy first.
  List<CategoryStat> get categories {
    final totals = <String, (int, int)>{};
    for (final card in cards) {
      if (card.reviewCount == 0) continue;
      final (t, c) = totals[card.category] ?? (0, 0);
      totals[card.category] = (t + card.reviewCount, c + card.correctCount);
    }
    final list = [
      for (final e in totals.entries)
        CategoryStat(e.key, e.value.$1, e.value.$2),
    ];
    list.sort((a, b) {
      final byAccuracy = b.accuracy.compareTo(a.accuracy);
      return byAccuracy != 0 ? byAccuracy : a.category.compareTo(b.category);
    });
    return list;
  }

  /// Cards reviewed at least twice and not always right, lowest accuracy
  /// first (ties: more reviews first). At most [limit].
  List<Flashcard> hardestCards({int limit = 5}) {
    final list = cards
        .where((c) => c.reviewCount >= 2 && c.correctCount < c.reviewCount)
        .toList();
    list.sort((a, b) {
      final byAccuracy = a.getAccuracy().compareTo(b.getAccuracy());
      return byAccuracy != 0
          ? byAccuracy
          : b.reviewCount.compareTo(a.reviewCount);
    });
    return list.take(limit).toList();
  }
}
