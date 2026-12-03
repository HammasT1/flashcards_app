import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

import 'achievements.dart';
import 'page_theme.dart';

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

/// Grid of every achievement: unlocked ones in colour with their date,
/// locked ones greyed out with progress towards the target.
class AchievementsPage extends StatelessWidget {
  final Map<String, DateTime> unlocked;
  final AchievementData data;
  final bool isDarkMode;

  const AchievementsPage({
    super.key,
    required this.unlocked,
    required this.data,
    required this.isDarkMode,
  });

  @override
  Widget build(BuildContext context) {
    return PageShell(
      dark: isDarkMode,
      seed: Colors.amber,
      child: Builder(builder: _build),
    );
  }

  Widget _build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final total = kAchievements.length;
    final done = kAchievements.where((a) => unlocked.containsKey(a.id)).length;

    // Unlocked first (newest first), then locked by how close they are.
    final sorted = [...kAchievements]
      ..sort((a, b) {
        final ua = unlocked[a.id], ub = unlocked[b.id];
        if (ua != null && ub != null) return ub.compareTo(ua);
        if (ua != null) return -1;
        if (ub != null) return 1;
        final pa = a.progress(data) / a.target,
            pb = b.progress(data) / b.target;
        return pb.compareTo(pa);
      });

    return Scaffold(
      appBar: AppBar(title: const Text('Achievements')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Card(
                elevation: 0,
                color: scheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(
                        Icons.emoji_events,
                        size: 40,
                        color: scheme.onPrimaryContainer,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$done of $total unlocked',
                              style: GoogleFonts.outfit(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: scheme.onPrimaryContainer,
                              ),
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: TweenAnimationBuilder<double>(
                                tween: Tween(begin: 0, end: done / total),
                                duration: const Duration(milliseconds: 1000),
                                curve: Curves.easeOutCubic,
                                builder: (context, v, _) =>
                                    LinearProgressIndicator(
                                      value: v,
                                      minHeight: 8,
                                      color: scheme.primary,
                                      backgroundColor: scheme.surface
                                          .withValues(alpha: 0.6),
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              )
              .animate()
              .fadeIn(duration: 350.ms)
              .slideY(begin: -0.2, curve: Curves.easeOutCubic),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth > 600 ? 3 : 2;
              const spacing = 10.0;
              // Rows of equal-height tiles.
              Widget tile(Achievement a) => _BadgeTile(
                achievement: a,
                unlockedAt: unlocked[a.id],
                progress: a.progress(data),
              );
              return Column(
                children: [
                  for (var i = 0; i < sorted.length; i += columns)
                    Padding(
                      padding: const EdgeInsets.only(bottom: spacing),
                      child: IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var j = i; j < i + columns; j++) ...[
                              if (j > i) const SizedBox(width: spacing),
                              Expanded(
                                child: j < sorted.length
                                    ? tile(sorted[j])
                                          .animate()
                                          .fadeIn(
                                            delay: (150 + 50 * j).ms,
                                            duration: 300.ms,
                                          )
                                          .scaleXY(
                                            begin: 0.6,
                                            curve: Curves.easeOutBack,
                                          )
                                    : const SizedBox(),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _BadgeTile extends StatelessWidget {
  final Achievement achievement;
  final DateTime? unlockedAt;
  final int progress;

  const _BadgeTile({
    required this.achievement,
    required this.unlockedAt,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final a = achievement;
    final isUnlocked = unlockedAt != null;
    const gold = Color(0xFFF2A600);

    return Semantics(
      label:
          '${a.title}, ${isUnlocked ? 'unlocked' : 'locked, $progress of ${a.target}'}',
      child: Card(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: isUnlocked
            ? scheme.secondaryContainer
            : scheme.surfaceContainerHighest.withValues(alpha: 0.5),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: isUnlocked
                        ? gold.withValues(alpha: 0.2)
                        : scheme.outlineVariant.withValues(alpha: 0.4),
                    child: isUnlocked
                        // Unlocked badges catch the light every few seconds.
                        ? Icon(a.icon, color: gold)
                              .animate(onPlay: (c) => c.repeat())
                              .shimmer(
                                delay: 2200.ms,
                                duration: 1200.ms,
                                color: Colors.white,
                              )
                        : Icon(Icons.lock_outline, color: scheme.outline),
                  ),
                  const Spacer(),
                  if (isUnlocked)
                    const Icon(Icons.check_circle, color: gold, size: 20),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                a.title,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: isUnlocked
                      ? scheme.onSecondaryContainer
                      : scheme.onSurface.withValues(alpha: 0.75),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                a.description,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 10),
              if (isUnlocked)
                Text(
                  'Unlocked ${unlockedAt!.day} ${_months[unlockedAt!.month - 1]}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSecondaryContainer,
                  ),
                )
              else ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress / a.target,
                    minHeight: 6,
                    color: scheme.primary,
                    backgroundColor: scheme.outlineVariant.withValues(
                      alpha: 0.5,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$progress / ${a.target}',
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
