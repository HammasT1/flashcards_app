import 'dart:async';

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

import 'answer_option_tile.dart';
import 'flashcard.dart';
import 'page_theme.dart';
import 'quiz_logic.dart';

enum _Stage { setup, playing, results }

/// Timed multiple-choice challenge: each card has a countdown, faster correct
/// answers score more, and running out of time counts as wrong.
///
/// Answers are recorded on the cards with [Flashcard.recordReview].
/// [bestScore] is the best so far; [onNewBest] is called when it's beaten.
/// [onFinished] gets (score, best combo) at the end of every completed run.
class ChallengePage extends StatelessWidget {
  final List<Flashcard> cards;
  final bool isDarkMode;
  final int bestScore;
  final ValueChanged<int> onNewBest;
  final void Function(int score, int bestCombo)? onFinished;

  const ChallengePage({
    super.key,
    required this.cards,
    required this.isDarkMode,
    required this.bestScore,
    required this.onNewBest,
    this.onFinished,
  });

  @override
  Widget build(BuildContext context) {
    // The theme is applied above the stateful view so that everything it
    // builds (including helper methods using its context) sees this theme.
    return PageShell(
      dark: isDarkMode,
      seed: Colors.deepOrange,
      child: _ChallengeView(
        cards: cards,
        isDarkMode: isDarkMode,
        bestScore: bestScore,
        onNewBest: onNewBest,
        onFinished: onFinished,
      ),
    );
  }
}

class _ChallengeView extends StatefulWidget {
  final List<Flashcard> cards;
  final bool isDarkMode;
  final int bestScore;
  final ValueChanged<int> onNewBest;
  final void Function(int score, int bestCombo)? onFinished;

  const _ChallengeView({
    required this.cards,
    required this.isDarkMode,
    required this.bestScore,
    required this.onNewBest,
    this.onFinished,
  });

  @override
  State<_ChallengeView> createState() => _ChallengePageState();
}

class _ChallengePageState extends State<_ChallengeView>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const _allCategories = 'All';

  /// How long the answer feedback stays up before the next card.
  static const _afterAnswer = Duration(milliseconds: 900);
  static const _afterTimeout = Duration(milliseconds: 1600);

  _Stage _stage = _Stage.setup;
  String _category = _allCategories;
  int _seconds = 10;
  int? _questionCount = 10; // null = all cards

  List<QuizQuestion> _questions = [];
  final List<int> _points = [];
  final List<Duration> _answerTimes = [];
  int _index = 0;
  int _combo = 0;
  int _bestCombo = 0;
  bool _paused = false;

  /// Best score so far, kept here so "Play again" sees a new record.
  late int _best = widget.bestScore;

  /// The best score when the current run started, to detect a new record.
  late int _bestBefore = _best;

  late final AnimationController _countdown = AnimationController(vsync: this)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed) _timeOut();
    });
  Timer? _advanceTimer;
  late final ConfettiController _confetti = ConfettiController(
    duration: const Duration(seconds: 2),
  );

  Duration get _limit => Duration(seconds: _seconds);
  QuizQuestion get _current => _questions[_index];
  int get _score => _points.fold(0, (a, b) => a + b);
  int get _correctCount => _questions.where((q) => q.isCorrect).length;

  List<String> get _categories {
    final set = widget.cards.map((c) => c.category).toSet().toList()..sort();
    return [_allCategories, ...set];
  }

  List<Flashcard> get _pool => _category == _allCategories
      ? widget.cards
      : widget.cards.where((c) => c.category == _category).toList();

  bool get _canPlay =>
      _pool.isNotEmpty && distinctAnswerCount(widget.cards) >= 2;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _advanceTimer?.cancel();
    _countdown.dispose();
    _confetti.dispose();
    super.dispose();
  }

  /// Pause automatically when the app is sent to the background.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _pause();
  }

  // ------------------------------------------------------------ game flow

  void _start() {
    setState(() {
      _questions = buildQuiz(_pool, widget.cards, count: _questionCount);
      _points.clear();
      _answerTimes.clear();
      _index = 0;
      _combo = 0;
      _bestCombo = 0;
      _paused = false;
      _bestBefore = _best;
      _stage = _Stage.playing;
    });
    _beginQuestion();
  }

  void _beginQuestion() {
    _countdown.duration = _limit;
    _countdown.forward(from: 0);
  }

  void _answer(int optionIndex) {
    final q = _current;
    if (q.isAnswered || _paused) return;
    _countdown.stop();
    final remaining = _limit * (1 - _countdown.value);
    setState(() {
      q.selectedIndex = optionIndex;
      q.card.recordReview(q.isCorrect);
      _points.add(
        challengePoints(
          correct: q.isCorrect,
          remaining: remaining,
          limit: _limit,
        ),
      );
      _answerTimes.add(_limit - remaining);
      if (q.isCorrect) {
        _combo++;
        if (_combo > _bestCombo) _bestCombo = _combo;
      } else {
        _combo = 0;
      }
    });
    q.isCorrect ? HapticFeedback.lightImpact() : HapticFeedback.heavyImpact();
    _scheduleAdvance(_afterAnswer);
  }

  void _timeOut() {
    if (_stage != _Stage.playing || _current.isAnswered) return;
    setState(() {
      _current.timedOut = true;
      _current.card.recordReview(false);
      _points.add(0);
      _combo = 0;
    });
    HapticFeedback.heavyImpact();
    _scheduleAdvance(_afterTimeout);
  }

  void _scheduleAdvance(Duration delay) {
    _advanceTimer?.cancel();
    _advanceTimer = Timer(delay, _advance);
  }

  void _advance() {
    if (!mounted || _paused || _stage != _Stage.playing) return;
    if (_index + 1 < _questions.length) {
      setState(() => _index++);
      _beginQuestion();
      return;
    }
    setState(() => _stage = _Stage.results);
    widget.onFinished?.call(_score, _bestCombo);
    if (_score > _best) {
      _best = _score;
      widget.onNewBest(_score);
      _confetti.play();
    }
  }

  void _pause() {
    if (_stage != _Stage.playing || _paused) return;
    _countdown.stop();
    _advanceTimer?.cancel();
    setState(() => _paused = true);
  }

  void _resume() {
    if (!_paused) return;
    setState(() => _paused = false);
    if (_current.isAnswered) {
      // Paused while feedback was showing: move on shortly.
      _scheduleAdvance(const Duration(milliseconds: 400));
    } else {
      _countdown.forward();
    }
  }

  Future<void> _confirmQuit() async {
    _pause();
    final navigator = Navigator.of(context);
    final quit = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Quit challenge?'),
        content: const Text(
          'Your score won\'t be saved, but answers so far stay in your card '
          'stats.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep going'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Quit'),
          ),
        ],
      ),
    );
    if (quit == true) navigator.pop();
  }

  // --------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _stage != _Stage.playing,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmQuit();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(switch (_stage) {
            _Stage.setup => 'Challenge',
            _Stage.playing => '${_index + 1} / ${_questions.length}',
            _Stage.results => 'Challenge results',
          }),
          actions: [
            if (_stage == _Stage.playing) ...[
              Center(
                child: Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Text(
                    '$_score pts',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: _paused ? 'Resume' : 'Pause',
                onPressed: _paused ? _resume : _pause,
                icon: Icon(_paused ? Icons.play_arrow : Icons.pause),
              ),
            ],
          ],
        ),
        body: Stack(
          children: [
            SafeArea(
              child: switch (_stage) {
                _Stage.setup => _buildSetup(),
                _Stage.playing => _paused ? _buildPaused() : _buildQuestion(),
                _Stage.results => _buildResults(),
              },
            ),
            Align(
              alignment: Alignment.topCenter,
              child: ConfettiWidget(
                confettiController: _confetti,
                blastDirectionality: BlastDirectionality.explosive,
                numberOfParticles: 30,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- setup

  Widget _buildSetup() {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final poolSize = _pool.length;
    final String? problem = widget.cards.isEmpty
        ? 'Add some cards first.'
        : distinctAnswerCount(widget.cards) < 2
        ? 'You need at least 2 cards with different answers.'
        : null;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Icon(Icons.timer_outlined, size: 56, color: scheme.primary)
            .animate()
            .rotate(begin: -0.15, duration: 700.ms, curve: Curves.elasticOut)
            .scaleXY(begin: 0.4, duration: 700.ms, curve: Curves.elasticOut)
            .fadeIn(duration: 250.ms),
        const SizedBox(height: 8),
        Text(
          'Beat the clock',
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: 4),
        Text(
          'Answer before time runs out. Faster correct answers score more.',
          textAlign: TextAlign.center,
          style: TextStyle(color: scheme.onSurfaceVariant),
        ),
        if (_best > 0) ...[
          const SizedBox(height: 12),
          Center(
            child: Chip(
              avatar: const Icon(Icons.emoji_events, color: Colors.amber),
              label: Text('Best score: $_best'),
            ),
          ),
        ],
        const SizedBox(height: 24),
        Text('Category', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final c in _categories)
              ChoiceChip(
                label: Text(c),
                selected: _category == c,
                onSelected: (_) => setState(() => _category = c),
              ),
          ],
        ),
        const SizedBox(height: 20),
        Text('Time per card', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        SegmentedButton<int>(
          key: const ValueKey('seconds'),
          segments: const [
            ButtonSegment(value: 5, label: Text('5s')),
            ButtonSegment(value: 10, label: Text('10s')),
            ButtonSegment(value: 15, label: Text('15s')),
          ],
          selected: {_seconds},
          onSelectionChanged: (s) => setState(() => _seconds = s.first),
        ),
        const SizedBox(height: 20),
        Text('Questions', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        SegmentedButton<int?>(
          key: const ValueKey('count'),
          segments: const [
            ButtonSegment(value: 10, label: Text('10')),
            ButtonSegment(value: 20, label: Text('20')),
            ButtonSegment(value: null, label: Text('All')),
          ],
          selected: {_questionCount},
          onSelectionChanged: (s) => setState(() => _questionCount = s.first),
        ),
        const SizedBox(height: 8),
        Text(
          '$poolSize card${poolSize == 1 ? '' : 's'} available'
          '${_questionCount != null && poolSize < _questionCount! ? ' — the challenge will use all of them' : ''}',
          style: TextStyle(color: scheme.onSurfaceVariant),
        ),
        if (problem != null) ...[
          const SizedBox(height: 16),
          Text(problem, style: TextStyle(color: scheme.error)),
        ],
        const SizedBox(height: 28),
        FilledButton.icon(
          onPressed: _canPlay ? _start : null,
          icon: const Icon(Icons.bolt),
          label: const Text('Start challenge'),
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
      ],
    );
  }

  // -------------------------------------------------------------- playing

  Widget _buildTimerBar() {
    return AnimatedBuilder(
      animation: _countdown,
      builder: (context, _) {
        final left = 1 - _countdown.value;
        final color = left > 0.5
            ? Color.lerp(Colors.orange, Colors.green, (left - 0.5) * 2)!
            : Color.lerp(Colors.red, Colors.orange, left * 2)!;
        final secondsLeft = (_seconds * left).ceil();
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Row(
            children: [
              Icon(Icons.timer, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: left,
                    minHeight: 12,
                    color: color,
                    backgroundColor: color.withValues(alpha: 0.15),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 34,
                child: Transform.scale(
                  // Pulse once per second in the last 3 seconds.
                  scale: secondsLeft <= 3 && left > 0
                      ? 1 + 0.25 * (1 - ((_seconds * left) % 1))
                      : 1,
                  alignment: Alignment.centerRight,
                  child: Text(
                    '${secondsLeft}s',
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      color: color,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildQuestion() {
    final q = _current;
    final scheme = Theme.of(context).colorScheme;
    final lastPoints = q.isAnswered && _points.length > _index
        ? _points[_index]
        : null;

    return Column(
      key: ValueKey('q$_index'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildTimerBar(),
        SizedBox(
          height: 36,
          child: Center(
            child: q.timedOut
                ? const Text(
                    '⏰ Time\'s up!',
                    style: TextStyle(
                      color: Colors.red,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ).animate().shakeX(hz: 4, amount: 5).fadeIn(duration: 150.ms)
                : lastPoints != null && lastPoints > 0
                ? Text(
                        '+$lastPoints${_combo >= 2 ? '   🔥 x$_combo' : ''}',
                        style: TextStyle(
                          color: Colors.green.shade600,
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      )
                      .animate()
                      .scaleXY(
                        begin: 0.3,
                        duration: 450.ms,
                        curve: Curves.elasticOut,
                      )
                      .slideY(begin: 0.6, end: 0, duration: 250.ms)
                : _combo >= 2
                ? Text(
                    '🔥 x$_combo combo',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  )
                : null,
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            children: [
              Card(
                    elevation: 0,
                    color: q.card.accentColor.withValues(alpha: 0.12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(
                        color: q.card.accentColor.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          Text(
                            q.card.category,
                            style: TextStyle(
                              color: q.card.accentColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            q.card.question,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.outfit(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                  .animate()
                  .fadeIn(duration: 220.ms)
                  .scaleXY(begin: 0.9, curve: Curves.easeOutBack),
              const SizedBox(height: 20),
              for (var i = 0; i < q.options.length; i++) ...[
                AnswerOptionTile(
                      label: String.fromCharCode(65 + i),
                      text: q.options[i],
                      state: !q.isAnswered
                          ? AnswerState.idle
                          : i == q.correctIndex
                          ? AnswerState.correct
                          : i == q.selectedIndex
                          ? AnswerState.wrong
                          : AnswerState.dimmed,
                      onTap: () => _answer(i),
                    )
                    .animate()
                    .fadeIn(delay: (60 * i).ms, duration: 220.ms)
                    .slideX(begin: 0.2, curve: Curves.easeOutCubic),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPaused() {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.pause_circle_outline, size: 72, color: scheme.primary),
            const SizedBox(height: 12),
            Text('Paused', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text(
              'The question is hidden until you resume.',
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _resume,
              icon: const Icon(Icons.play_arrow),
              label: const Text('Resume'),
            ),
            const SizedBox(height: 8),
            TextButton(onPressed: _confirmQuit, child: const Text('Quit')),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------- results

  Widget _buildResults() {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final total = _questions.length;
    final correct = _correctCount;
    final timeouts = _questions.where((q) => q.timedOut).length;
    final avgMs = _answerTimes.isEmpty
        ? null
        : _answerTimes.fold(0, (a, d) => a + d.inMilliseconds) /
              _answerTimes.length;
    final isNewBest = _score > _bestBefore;
    final missed = _questions.where((q) => !q.isCorrect).toList();

    var statCount = 0;
    Widget stat(IconData icon, String value, String label, Color color) {
      final order = statCount++;
      return Expanded(
        child:
            Card(
                  elevation: 0,
                  color: color.withValues(alpha: 0.12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 14,
                      horizontal: 6,
                    ),
                    child: Column(
                      children: [
                        Icon(icon, color: color),
                        const SizedBox(height: 4),
                        Text(
                          value,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: color,
                          ),
                        ),
                        Text(
                          label,
                          textAlign: TextAlign.center,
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
                .fadeIn(delay: (250 + 90 * order).ms, duration: 300.ms)
                .scaleXY(begin: 0.7, curve: Curves.easeOutBack),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (isNewBest)
          const Center(
            child: Chip(
              avatar: Icon(Icons.emoji_events, color: Colors.amber),
              label: Text('New best score!'),
            ),
          ),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: _score.toDouble()),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          builder: (context, v, _) => Text(
            '${v.round()}',
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              fontSize: 64,
              fontWeight: FontWeight.w800,
              color: scheme.primary,
            ),
          ),
        ).animate().scaleXY(
          begin: 0.6,
          duration: 600.ms,
          curve: Curves.easeOutBack,
        ),
        Text(
          'points',
          textAlign: TextAlign.center,
          style: TextStyle(color: scheme.onSurfaceVariant),
        ),
        if (!isNewBest && _bestBefore > 0) ...[
          const SizedBox(height: 4),
          Text(
            'Best: $_bestBefore',
            textAlign: TextAlign.center,
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
        ],
        const SizedBox(height: 20),
        Row(
          children: [
            stat(
              Icons.check_circle,
              '$correct/$total',
              'Correct',
              Colors.green,
            ),
            stat(
              Icons.speed,
              avgMs == null ? '—' : '${(avgMs / 1000).toStringAsFixed(1)}s',
              'Avg time',
              Colors.blue,
            ),
            stat(
              Icons.local_fire_department,
              'x$_bestCombo',
              'Best combo',
              Colors.deepOrange,
            ),
            stat(Icons.timer_off, '$timeouts', 'Timeouts', Colors.red),
          ],
        ),
        const SizedBox(height: 20),
        if (missed.isNotEmpty) ...[
          Text('Missed', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final (i, q) in missed.indexed)
            Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Text(q.card.question),
                    subtitle: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: q.timedOut
                                ? 'Time ran out\n'
                                : 'Your answer: ${q.options[q.selectedIndex!]}\n',
                            style: const TextStyle(color: Colors.red),
                          ),
                          TextSpan(
                            text: 'Correct: ${q.card.answer}',
                            style: TextStyle(color: Colors.green.shade700),
                          ),
                        ],
                      ),
                    ),
                    isThreeLine: true,
                  ),
                )
                .animate()
                .fadeIn(delay: (400 + 60 * i).ms, duration: 300.ms)
                .slideY(begin: 0.3),
          const SizedBox(height: 8),
        ],
        FilledButton.icon(
          onPressed: _start,
          icon: const Icon(Icons.replay),
          label: const Text('Play again'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => setState(() => _stage = _Stage.setup),
          icon: const Icon(Icons.tune),
          label: const Text('Change settings'),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Done'),
        ),
      ],
    );
  }
}
