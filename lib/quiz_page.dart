import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

import 'answer_option_tile.dart';
import 'flashcard.dart';
import 'page_theme.dart';
import 'quiz_logic.dart';

enum _Stage { setup, question, results }

/// Multiple-choice quiz over the user's cards.
///
/// Each answer is recorded on the card with [Flashcard.recordReview], so the
/// review count and accuracy shown on the home screen include quiz results.
/// [onFinished] gets (correct, total) when a quiz ends; retries of missed
/// questions are not reported.
class QuizPage extends StatelessWidget {
  final List<Flashcard> cards;
  final bool isDarkMode;
  final void Function(int correct, int total)? onFinished;

  const QuizPage({
    super.key,
    required this.cards,
    required this.isDarkMode,
    this.onFinished,
  });

  @override
  Widget build(BuildContext context) {
    // The theme is applied above the stateful view so that everything it
    // builds (including helper methods using its context) sees this theme.
    return PageShell(
      dark: isDarkMode,
      seed: Colors.indigo,
      child: _QuizView(
        cards: cards,
        isDarkMode: isDarkMode,
        onFinished: onFinished,
      ),
    );
  }
}

class _QuizView extends StatefulWidget {
  final List<Flashcard> cards;
  final bool isDarkMode;
  final void Function(int correct, int total)? onFinished;

  const _QuizView({
    required this.cards,
    required this.isDarkMode,
    this.onFinished,
  });

  @override
  State<_QuizView> createState() => _QuizPageState();
}

class _QuizPageState extends State<_QuizView> {
  static const _allCategories = 'All';

  _Stage _stage = _Stage.setup;
  String _category = _allCategories;
  int? _questionCount = 10; // null = all cards

  List<QuizQuestion> _questions = [];
  int _index = 0;

  late final ConfettiController _confetti = ConfettiController(
    duration: const Duration(seconds: 2),
  );

  @override
  void dispose() {
    _confetti.dispose();
    super.dispose();
  }

  List<String> get _categories {
    final set = widget.cards.map((c) => c.category).toSet().toList()..sort();
    return [_allCategories, ...set];
  }

  List<Flashcard> get _pool => _category == _allCategories
      ? widget.cards
      : widget.cards.where((c) => c.category == _category).toList();

  bool get _canQuiz =>
      _pool.isNotEmpty && distinctAnswerCount(widget.cards) >= 2;

  QuizQuestion get _current => _questions[_index];
  int get _correctCount => _questions.where((q) => q.isCorrect).length;
  List<QuizQuestion> get _missed =>
      _questions.where((q) => !q.isCorrect).toList();

  /// True while re-asking missed questions (not reported to [onFinished]).
  bool _isRetry = false;

  void _start(List<Flashcard> pool, {bool retry = false}) {
    setState(() {
      _isRetry = retry;
      _questions = buildQuiz(pool, widget.cards, count: _questionCount);
      _index = 0;
      _stage = _Stage.question;
    });
  }

  void _answer(int optionIndex) {
    if (_current.isAnswered) return;
    final q = _current;
    setState(() {
      q.selectedIndex = optionIndex;
      q.card.recordReview(q.isCorrect);
    });
    q.isCorrect ? HapticFeedback.lightImpact() : HapticFeedback.heavyImpact();
  }

  void _next() {
    if (_index + 1 < _questions.length) {
      setState(() => _index++);
      return;
    }
    setState(() => _stage = _Stage.results);
    if (_correctCount / _questions.length >= 0.8) _confetti.play();
    if (!_isRetry) widget.onFinished?.call(_correctCount, _questions.length);
  }

  Future<bool> _confirmQuit() async {
    if (_stage != _Stage.question) return true;
    final quit = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Quit quiz?'),
        content: const Text('Answers so far are kept in your card stats.'),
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
    return quit == true;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _stage != _Stage.question,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        if (await _confirmQuit()) navigator.pop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(switch (_stage) {
            _Stage.setup => 'Quiz',
            _Stage.question => 'Question ${_index + 1} of ${_questions.length}',
            _Stage.results => 'Results',
          }),
        ),
        body: Stack(
          children: [
            SafeArea(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: switch (_stage) {
                  _Stage.setup => _buildSetup(),
                  _Stage.question => _buildQuestion(),
                  _Stage.results => _buildResults(),
                },
              ),
            ),
            Align(
              alignment: Alignment.topCenter,
              child: ConfettiWidget(
                confettiController: _confetti,
                blastDirectionality: BlastDirectionality.explosive,
                numberOfParticles: 25,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- setup

  Widget _buildSetup() {
    final scheme = Theme.of(context).colorScheme;
    final poolSize = _pool.length;
    final String? problem = widget.cards.isEmpty
        ? 'Add some cards first.'
        : distinctAnswerCount(widget.cards) < 2
        ? 'You need at least 2 cards with different answers to make a quiz.'
        : null;

    return ListView(
      key: const ValueKey('setup'),
      padding: const EdgeInsets.all(20),
      children: [
        Icon(Icons.quiz_outlined, size: 56, color: scheme.primary)
            .animate()
            .scaleXY(begin: 0.4, duration: 700.ms, curve: Curves.elasticOut)
            .fadeIn(duration: 250.ms),
        const SizedBox(height: 8),
        Text(
          'Multiple choice',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 4),
        Text(
          'Pick the right answer from up to 4 options.',
          textAlign: TextAlign.center,
          style: TextStyle(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 24),
        Text('Category', style: Theme.of(context).textTheme.titleMedium),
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
        Text('Questions', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        SegmentedButton<int?>(
          segments: const [
            ButtonSegment(value: 5, label: Text('5')),
            ButtonSegment(value: 10, label: Text('10')),
            ButtonSegment(value: null, label: Text('All')),
          ],
          selected: {_questionCount},
          onSelectionChanged: (s) => setState(() => _questionCount = s.first),
        ),
        const SizedBox(height: 8),
        Text(
          '$poolSize card${poolSize == 1 ? '' : 's'} available'
          '${_questionCount != null && poolSize < _questionCount! ? ' — the quiz will use all of them' : ''}',
          style: TextStyle(color: scheme.onSurfaceVariant),
        ),
        if (problem != null) ...[
          const SizedBox(height: 16),
          Text(problem, style: TextStyle(color: scheme.error)),
        ],
        const SizedBox(height: 28),
        FilledButton.icon(
          onPressed: _canQuiz ? () => _start(_pool) : null,
          icon: const Icon(Icons.play_arrow),
          label: const Text('Start quiz'),
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
      ],
    );
  }

  // ------------------------------------------------------------- question

  Widget _buildQuestion() {
    final q = _current;
    final scheme = Theme.of(context).colorScheme;

    return Column(
      key: ValueKey('q$_index'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LinearProgressIndicator(
          value: (_index + (q.isAnswered ? 1 : 0)) / _questions.length,
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(20),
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
                  .fadeIn(duration: 300.ms)
                  .scaleXY(begin: 0.92, curve: Curves.easeOutBack),
              const SizedBox(height: 20),
              for (var i = 0; i < q.options.length; i++) ...[
                AnswerOptionTile(
                      label: String.fromCharCode(65 + i), // A, B, C, D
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
                    .fadeIn(delay: (120 + 70 * i).ms, duration: 300.ms)
                    .slideX(begin: 0.2, curve: Curves.easeOutCubic),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
        if (q.isAnswered)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: FilledButton.icon(
              onPressed: _next,
              icon: Icon(
                _index + 1 < _questions.length
                    ? Icons.arrow_forward
                    : Icons.flag,
              ),
              label: Text(
                _index + 1 < _questions.length ? 'Next' : 'See results',
              ),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
      ],
    );
  }

  // -------------------------------------------------------------- results

  Widget _buildResults() {
    final scheme = Theme.of(context).colorScheme;
    final total = _questions.length;
    final correct = _correctCount;
    final percent = total == 0 ? 0 : (correct * 100 / total).round();
    final missed = _missed;
    final message = percent == 100
        ? 'Perfect score! 🎉'
        : percent >= 80
        ? 'Great job!'
        : percent >= 50
        ? 'Good effort — keep practising.'
        : 'Keep going — review the ones you missed.';

    return ListView(
      key: const ValueKey('results'),
      padding: const EdgeInsets.all(20),
      children: [
        Center(
          child: SizedBox(
            width: 140,
            height: 140,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Ring fills and the percentage counts up.
                TweenAnimationBuilder<double>(
                  tween: Tween(end: total == 0 ? 0 : correct / total),
                  duration: const Duration(milliseconds: 1100),
                  curve: Curves.easeOutCubic,
                  builder: (context, v, _) => CircularProgressIndicator(
                    value: v,
                    strokeWidth: 10,
                    strokeCap: StrokeCap.round,
                    backgroundColor: scheme.surfaceContainerHighest,
                    color: percent >= 50 ? Colors.green : Colors.orange,
                  ),
                ),
                Center(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(end: percent.toDouble()),
                    duration: const Duration(milliseconds: 1100),
                    curve: Curves.easeOutCubic,
                    builder: (context, v, _) => Text(
                      '${v.round()}%',
                      style: GoogleFonts.outfit(
                        fontSize: 34,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          '$correct of $total correct',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 4),
        Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 24),
        if (missed.isNotEmpty) ...[
          Text('Missed', style: Theme.of(context).textTheme.titleMedium),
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
                            text:
                                'Your answer: ${q.options[q.selectedIndex!]}\n',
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
                .fadeIn(delay: (300 + 60 * i).ms, duration: 300.ms)
                .slideY(begin: 0.3),
          const SizedBox(height: 8),
          FilledButton.tonalIcon(
            onPressed: () =>
                _start(missed.map((q) => q.card).toList(), retry: true),
            icon: const Icon(Icons.replay),
            label: Text('Retry missed (${missed.length})'),
          ),
          const SizedBox(height: 8),
        ],
        OutlinedButton.icon(
          onPressed: () => setState(() => _stage = _Stage.setup),
          icon: const Icon(Icons.tune),
          label: const Text('New quiz'),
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
