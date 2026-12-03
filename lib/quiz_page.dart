import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'flashcard.dart';
import 'quiz_logic.dart';

enum _Stage { setup, question, results }

/// Multiple-choice quiz over the user's cards.
///
/// Each answer is recorded on the card with [Flashcard.recordReview], so the
/// review count and accuracy shown on the home screen include quiz results.
class QuizPage extends StatefulWidget {
  final List<Flashcard> cards;
  final bool isDarkMode;

  const QuizPage({super.key, required this.cards, required this.isDarkMode});

  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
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

  void _start(List<Flashcard> pool) {
    setState(() {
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
    final dark = widget.isDarkMode;
    return Theme(
      data: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
        brightness: dark ? Brightness.dark : Brightness.light,
        textTheme: GoogleFonts.outfitTextTheme(
          dark ? ThemeData.dark().textTheme : null,
        ),
      ),
      child: PopScope(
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
              _Stage.question =>
                'Question ${_index + 1} of ${_questions.length}',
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
        Icon(Icons.quiz_outlined, size: 56, color: scheme.primary),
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
              ),
              const SizedBox(height: 20),
              for (var i = 0; i < q.options.length; i++) ...[
                _OptionTile(
                  label: String.fromCharCode(65 + i), // A, B, C, D
                  text: q.options[i],
                  state: !q.isAnswered
                      ? _OptionState.idle
                      : i == q.correctIndex
                      ? _OptionState.correct
                      : i == q.selectedIndex
                      ? _OptionState.wrong
                      : _OptionState.dimmed,
                  onTap: () => _answer(i),
                ),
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
                CircularProgressIndicator(
                  value: total == 0 ? 0 : correct / total,
                  strokeWidth: 10,
                  backgroundColor: scheme.surfaceContainerHighest,
                  color: percent >= 50 ? Colors.green : Colors.orange,
                ),
                Center(
                  child: Text(
                    '$percent%',
                    style: GoogleFonts.outfit(
                      fontSize: 34,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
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
          for (final q in missed)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text(q.card.question),
                subtitle: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'Your answer: ${q.options[q.selectedIndex!]}\n',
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
            ),
          const SizedBox(height: 8),
          FilledButton.tonalIcon(
            onPressed: () => _start(missed.map((q) => q.card).toList()),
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

enum _OptionState { idle, correct, wrong, dimmed }

class _OptionTile extends StatelessWidget {
  final String label;
  final String text;
  final _OptionState state;
  final VoidCallback onTap;

  const _OptionTile({
    required this.label,
    required this.text,
    required this.state,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (Color border, Color fill, IconData? icon) = switch (state) {
      _OptionState.correct => (
        Colors.green,
        Colors.green.withValues(alpha: 0.15),
        Icons.check_circle,
      ),
      _OptionState.wrong => (
        Colors.red,
        Colors.red.withValues(alpha: 0.12),
        Icons.cancel,
      ),
      _OptionState.dimmed => (scheme.outlineVariant, Colors.transparent, null),
      _OptionState.idle => (scheme.outline, Colors.transparent, null),
    };

    return Opacity(
      opacity: state == _OptionState.dimmed ? 0.55 : 1,
      child: Material(
        color: fill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: border, width: 1.5),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: state == _OptionState.idle ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: border.withValues(alpha: 0.15),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(text, style: const TextStyle(fontSize: 16)),
                ),
                if (icon != null) Icon(icon, color: border),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
