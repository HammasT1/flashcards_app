import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

import 'flashcard.dart';
import 'page_theme.dart';
import 'stats_logic.dart';

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String _formatDay(DateTime d) =>
    '${_weekdays[d.weekday - 1]} ${d.day} ${_months[d.month - 1]}';

String _reviews(int n) => '$n review${n == 1 ? '' : 's'}';

/// Chart colours. One sequential blue for magnitude, stepped separately for
/// light and dark so the lightest step still shows against the card surface
/// (checked with the palette validator: ordinal ramp, both modes pass).
class _Viz {
  final List<Color> heat; // low -> high activity
  final Color empty; // day with no reviews
  final Color bar;
  final Color track;

  const _Viz._(this.heat, this.empty, this.bar, this.track);

  static const light = _Viz._(
    [
      Color(0xFF6AABF1),
      Color(0xFF338CED),
      Color(0xFF1B64BE),
      Color(0xFF0E3D7E),
    ],
    Color(0xFFE4E2EC),
    Color(0xFF257DE0),
    Color(0xFFCCE3FD),
  );

  static const dark = _Viz._(
    [
      Color(0xFF1757AC),
      Color(0xFF257DE0),
      Color(0xFF519CED),
      Color(0xFF9DC8F7),
    ],
    Color(0xFF2E2E36),
    Color(0xFF338CED),
    Color(0xFF0E3D7E),
  );

  static _Viz of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

/// Dashboard of study progress across all cards: totals, a daily activity
/// heatmap, reviews per day, accuracy per category and the hardest cards.
class StatsPage extends StatelessWidget {
  final List<Flashcard> cards;
  final bool isDarkMode;

  /// Overrides "now" (for tests).
  final DateTime? now;

  const StatsPage({
    super.key,
    required this.cards,
    required this.isDarkMode,
    this.now,
  });

  @override
  Widget build(BuildContext context) {
    return PageShell(
      dark: isDarkMode,
      seed: Colors.indigo,
      child: _StatsView(stats: StudyStats(cards, now: now)),
    );
  }
}

class _StatsView extends StatelessWidget {
  final StudyStats stats;

  const _StatsView({required this.stats});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final s = stats;
    final mastered = s.masteredCount;

    return Scaffold(
      appBar: AppBar(title: const Text('Your progress')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          if (s.totalReviews == 0)
            Card(
              elevation: 0,
              color: scheme.secondaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(Icons.insights, color: scheme.onSecondaryContainer),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'No reviews yet. Study cards, take a quiz or a '
                        'challenge, and your progress will show up here.',
                        style: TextStyle(color: scheme.onSecondaryContainer),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          // KPI row
          Row(
            children: [
              _StatTile(
                order: 0,
                icon: Icons.repeat,
                value: '${s.totalReviews}',
                label: 'Total reviews',
                caption: '${s.reviewsToday} today',
              ),
              _StatTile(
                order: 1,
                icon: Icons.track_changes,
                value: s.totalReviews == 0
                    ? '—'
                    : '${(s.accuracy * 100).round()}%',
                label: 'Accuracy',
                caption: '${s.totalCorrect} of ${s.totalReviews} correct',
              ),
            ],
          ),
          Row(
            children: [
              _StatTile(
                order: 2,
                icon: Icons.local_fire_department_outlined,
                value: '${s.studyStreak}',
                label: 'Day streak',
                caption: s.studyStreak == 1 ? 'day in a row' : 'days in a row',
              ),
              _StatTile(
                order: 3,
                icon: Icons.workspace_premium_outlined,
                value: '$mastered/${s.cards.length}',
                label: 'Mastered',
                caption:
                    '$kMasteredMinReviews+ reviews, '
                    '${(kMasteredMinAccuracy * 100).round()}%+ right',
              ),
            ],
          ),
          const SizedBox(height: 8),
          _Section(
            order: 0,
            title: 'Activity',
            subtitle:
                'Reviews per day, last 12 weeks. Tap a square for details.',
            child: _Heatmap(stats: s),
          ),
          _Section(
            order: 1,
            title: 'Reviews per day',
            subtitle: 'Last 14 days. Tap a bar for details.',
            child: _DailyColumns(days: s.lastDays(14)),
          ),
          _Section(
            order: 2,
            title: 'Accuracy by category',
            child: _CategoryMeters(categories: s.categories),
          ),
          _Section(
            order: 3,
            title: 'Needs practice',
            subtitle: 'Lowest accuracy, reviewed at least twice.',
            child: _HardestList(cards: s.hardestCards()),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ pieces

class _StatTile extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final String caption;

  /// Position in the entrance stagger.
  final int order;

  const _StatTile({
    required this.icon,
    required this.value,
    required this.label,
    required this.caption,
    this.order = 0,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child:
          Card(
                elevation: 0,
                color: scheme.surfaceContainerHigh,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(icon, size: 18, color: scheme.primary),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              label,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: scheme.onSurfaceVariant),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        value,
                        style: GoogleFonts.outfit(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                      Text(
                        caption,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              )
              .animate()
              .fadeIn(delay: (70 * order).ms, duration: 350.ms)
              .scaleXY(begin: 0.85, curve: Curves.easeOutBack),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;
  final int order;

  const _Section({
    required this.title,
    this.subtitle,
    required this.child,
    this.order = 0,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
          elevation: 0,
          color: theme.colorScheme.surfaceContainerLow,
          margin: const EdgeInsets.only(top: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleMedium),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                child,
              ],
            ),
          ),
        )
        .animate()
        .fadeIn(delay: (250 + 90 * order).ms, duration: 400.ms)
        .slideY(begin: 0.15, curve: Curves.easeOutCubic);
  }
}

/// 12 weeks x 7 days grid, Monday at the top, current week on the right.
class _Heatmap extends StatelessWidget {
  static const _weeks = 12;
  static const _gap = 2.0; // surface gap between cells

  final StudyStats stats;

  const _Heatmap({required this.stats});

  @override
  Widget build(BuildContext context) {
    final viz = _Viz.of(context);
    final scheme = Theme.of(context).colorScheme;
    final today = stats.today;
    final thisMonday = DateTime(
      today.year,
      today.month,
      today.day - (today.weekday - 1),
    );
    final start = DateTime(
      thisMonday.year,
      thisMonday.month,
      thisMonday.day - 7 * (_weeks - 1),
    );
    final maxCount = stats.byDay.values.fold(
      0,
      (m, d) => d.total > m ? d.total : m,
    );

    Color colorFor(int count) {
      if (count == 0) return viz.empty;
      final level = (count / maxCount * viz.heat.length).ceil().clamp(
        1,
        viz.heat.length,
      );
      return viz.heat[level - 1];
    }

    final labelStyle = TextStyle(fontSize: 10, color: scheme.onSurfaceVariant);

    return LayoutBuilder(
      builder: (context, constraints) {
        const labelWidth = 30.0;
        final cell =
            ((constraints.maxWidth - labelWidth - _gap * _weeks) / _weeks)
                .clamp(8.0, 24.0);

        Widget dayCell(DateTime day) {
          if (day.isAfter(today)) return SizedBox(width: cell, height: cell);
          final stat = stats.byDay[day];
          final count = stat?.total ?? 0;
          return Tooltip(
            triggerMode: TooltipTriggerMode.tap,
            message: count == 0
                ? '${_formatDay(day)}: no reviews'
                : '${_formatDay(day)}: ${_reviews(count)}, '
                      '${stat!.correct} correct',
            child: Container(
              width: cell,
              height: cell,
              decoration: BoxDecoration(
                color: colorFor(count),
                borderRadius: BorderRadius.circular(3),
                border: day == today
                    ? Border.all(color: scheme.onSurface, width: 1.5)
                    : null,
              ),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var row = 0; row < 7; row++)
              Padding(
                padding: const EdgeInsets.only(bottom: _gap),
                child: Row(
                  children: [
                    SizedBox(
                      width: labelWidth,
                      child: row.isEven && row < 6
                          ? Text(_weekdays[row], style: labelStyle)
                          : null,
                    ),
                    for (var week = 0; week < _weeks; week++)
                      Padding(
                        padding: const EdgeInsets.only(right: _gap),
                        child:
                            dayCell(
                                  DateTime(
                                    start.year,
                                    start.month,
                                    start.day + week * 7 + row,
                                  ),
                                )
                                .animate()
                                .fadeIn(
                                  delay: (350 + 30 * week + 15 * row).ms,
                                  duration: 250.ms,
                                )
                                .scaleXY(begin: 0.4, curve: Curves.easeOutBack),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            // Legend
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text('Less', style: labelStyle),
                const SizedBox(width: 4),
                for (final c in [viz.empty, ...viz.heat])
                  Container(
                    width: 12,
                    height: 12,
                    margin: const EdgeInsets.only(right: _gap),
                    decoration: BoxDecoration(
                      color: c,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                const SizedBox(width: 2),
                Text('More', style: labelStyle),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// One column per day; tap for the exact numbers, or open the table view.
class _DailyColumns extends StatelessWidget {
  static const _height = 120.0;

  final List<DayStat> days;

  const _DailyColumns({required this.days});

  @override
  Widget build(BuildContext context) {
    final viz = _Viz.of(context);
    final scheme = Theme.of(context).colorScheme;
    final maxTotal = days.fold(0, (m, d) => d.total > m ? d.total : m);
    final axisStyle = TextStyle(fontSize: 10, color: scheme.onSurfaceVariant);
    final gridColor = scheme.outlineVariant.withValues(alpha: 0.6);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          maxTotal == 0 ? '' : 'max ${_reviews(maxTotal)}',
          textAlign: TextAlign.end,
          style: axisStyle,
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: _height,
          child: Stack(
            children: [
              // Recessive gridline at the max value.
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Container(height: 1, color: gridColor),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final (i, d) in days.indexed)
                    Expanded(
                      child: Tooltip(
                        triggerMode: TooltipTriggerMode.tap,
                        message: d.total == 0
                            ? '${_formatDay(d.day)}: no reviews'
                            : '${_formatDay(d.day)}: ${_reviews(d.total)}, '
                                  '${d.correct} correct',
                        // Full-height hit area, bigger than the bar.
                        child: Container(
                          color: Colors.transparent,
                          alignment: Alignment.bottomCenter,
                          padding: const EdgeInsets.symmetric(horizontal: 1),
                          child: d.total == 0
                              ? null
                              : TweenAnimationBuilder<double>(
                                  // Bars grow up from the baseline.
                                  tween: Tween(
                                    begin: 0,
                                    end: d.total / maxTotal * _height,
                                  ),
                                  duration: Duration(
                                    milliseconds: 600 + 30 * i,
                                  ),
                                  curve: Curves.easeOutBack,
                                  builder: (context, h, _) => Container(
                                    height: h.clamp(0, _height),
                                    decoration: BoxDecoration(
                                      color: viz.bar,
                                      borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(4),
                                      ),
                                    ),
                                  ),
                                ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        // Baseline
        Container(height: 1, color: scheme.outline),
        const SizedBox(height: 4),
        Row(
          children: [
            for (var i = 0; i < days.length; i++)
              Expanded(
                child: Text(
                  i == days.length - 1
                      ? 'Today'
                      : (days.length - 1 - i).isEven
                      ? '${days[i].day.day}'
                      : '',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.visible,
                  softWrap: false,
                  style: axisStyle,
                ),
              ),
          ],
        ),
        Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text(
              'Show as table',
              style: TextStyle(fontSize: 14, color: scheme.primary),
            ),
            children: [
              Table(
                columnWidths: const {
                  0: FlexColumnWidth(2),
                  1: FlexColumnWidth(),
                  2: FlexColumnWidth(),
                },
                children: [
                  TableRow(
                    children: [
                      for (final h in ['Day', 'Reviews', 'Correct'])
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Text(
                            h,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                    ],
                  ),
                  for (final d in days.reversed)
                    TableRow(
                      children: [
                        for (final v in [
                          _formatDay(d.day),
                          '${d.total}',
                          '${d.correct}',
                        ])
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            child: Text(v),
                          ),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Meter list: name and figure on one line, the accuracy bar below.
class _CategoryMeters extends StatelessWidget {
  final List<CategoryStat> categories;

  const _CategoryMeters({required this.categories});

  @override
  Widget build(BuildContext context) {
    final viz = _Viz.of(context);
    final scheme = Theme.of(context).colorScheme;
    if (categories.isEmpty) {
      return Text(
        'No categories studied yet.',
        style: TextStyle(color: scheme.onSurfaceVariant),
      );
    }
    return Column(
      children: [
        for (final c in categories)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        c.category,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    Text(
                      '${(c.accuracy * 100).round()}%',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      '  ${c.correct}/${c.total}',
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: Container(
                    height: 8,
                    color: viz.track,
                    alignment: Alignment.centerLeft,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: c.accuracy),
                      duration: const Duration(milliseconds: 900),
                      curve: Curves.easeOutCubic,
                      builder: (context, f, _) => FractionallySizedBox(
                        widthFactor: f,
                        child: Container(
                          decoration: BoxDecoration(
                            color: viz.bar,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _HardestList extends StatelessWidget {
  final List<Flashcard> cards;

  const _HardestList({required this.cards});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (cards.isEmpty) {
      return Text(
        'Nothing yet — cards you get wrong will show up here.',
        style: TextStyle(color: scheme.onSurfaceVariant),
      );
    }
    return Column(
      children: [
        for (final card in cards)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              backgroundColor: card.accentColor.withValues(alpha: 0.18),
              child: Text(
                '${card.getAccuracy().round()}%',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ),
            title: Text(
              card.question,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              '${card.category} · ${card.correctCount}/${card.reviewCount} '
              'correct',
            ),
          ),
      ],
    );
  }
}
