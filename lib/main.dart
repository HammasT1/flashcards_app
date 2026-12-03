import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:confetti/confetti.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'achievements.dart';
import 'achievements_page.dart';
import 'card_editor_sheet.dart';
import 'challenge_page.dart';
import 'flashcard.dart';
import 'manage_cards_page.dart';
import 'quiz_page.dart';
import 'stats_page.dart';
import 'ui/card_deck.dart';
import 'ui/effects.dart';
import 'dart:math';

void main() => runApp(const FlashcardApp());

class FlashcardApp extends StatelessWidget {
  const FlashcardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
        textTheme: GoogleFonts.outfitTextTheme(),
        // Fade + zoom + slide between all pages.
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {
            TargetPlatform.android: SmoothPageTransitionsBuilder(),
            TargetPlatform.iOS: SmoothPageTransitionsBuilder(),
            TargetPlatform.linux: SmoothPageTransitionsBuilder(),
            TargetPlatform.macOS: SmoothPageTransitionsBuilder(),
            TargetPlatform.windows: SmoothPageTransitionsBuilder(),
            TargetPlatform.fuchsia: SmoothPageTransitionsBuilder(),
          },
        ),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with TickerProviderStateMixin {
  // Sample Data
  final List<Flashcard> _cards = [
    Flashcard(
      question: "What is Flutter?",
      answer: "An open-source UI toolkit by Google.",
      category: "Framework",
      accentColor: Colors.indigo,
    ),
    Flashcard(
      question: "What language does Flutter use?",
      answer: "Dart",
      category: "Language",
      accentColor: Colors.deepOrange,
    ),
    Flashcard(
      question: "What is a Widget?",
      answer: "The basic building block of a Flutter UI.",
      category: "Concept",
      accentColor: Colors.teal,
    ),
  ];

  int _currentIndex = 0;
  bool _showFront = true;
  int _score = 0;
  int _attempts = 0;
  late ConfettiController _confettiController;
  final GlobalKey<CardDeckState> _deckKey = GlobalKey<CardDeckState>();
  final TextEditingController _searchController = TextEditingController();

  /// True while the "correct" throw animation runs, so a double tap can't
  /// record two answers for one card.
  bool _answering = false;

  // New features
  bool _isDarkMode = false;
  int _currentStreak = 0;
  int _bestStreak = 0;

  /// Unlocked achievements and the quiz/challenge/card-added counters.
  final AchievementTracker _achievements = AchievementTracker();
  String _searchQuery = '';
  List<Flashcard> _displayedCards = [];

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 3),
    );
    _displayedCards = List.from(_cards);
  }

  @override
  void dispose() {
    _confettiController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _flipCard() {
    setState(() {
      _showFront = !_showFront;
    });
  }

  /// The card on screen, or null when no card matches (or none exist).
  Flashcard? get _currentCard =>
      _displayedCards.isEmpty ? null : _displayedCards[_currentIndex];

  List<String> get _categories => _cards.map((c) => c.category).toList();

  /// Rebuilds [_displayedCards] from [_cards] using the current search query
  /// and keeps [_currentIndex] in range. Call after any change to [_cards].
  void _applyFilter() {
    final q = _searchQuery.toLowerCase();
    _displayedCards = q.isEmpty
        ? List.from(_cards)
        : _cards
              .where(
                (card) =>
                    card.question.toLowerCase().contains(q) ||
                    card.answer.toLowerCase().contains(q) ||
                    card.category.toLowerCase().contains(q),
              )
              .toList();
    if (_currentIndex >= _displayedCards.length) {
      _currentIndex = max(0, _displayedCards.length - 1);
    }
  }

  void _nextCard() {
    if (_displayedCards.isEmpty) return;
    HapticFeedback.lightImpact();
    setState(() {
      if (_currentIndex + 1 >= _displayedCards.length) {
        _confettiController.play();
      }
      _currentIndex = (_currentIndex + 1 < _displayedCards.length)
          ? _currentIndex + 1
          : 0;
      _showFront = true;
    });
  }

  void _previousCard() {
    if (_displayedCards.isEmpty) return;
    HapticFeedback.lightImpact();
    setState(() {
      _currentIndex = (_currentIndex - 1 >= 0)
          ? _currentIndex - 1
          : _displayedCards.length - 1;
      _showFront = true;
    });
  }

  void _toggleFavorite() {
    HapticFeedback.mediumImpact();
    setState(() {
      final card = _currentCard;
      if (card != null) card.isFavorite = !card.isFavorite;
    });
  }

  void _shuffleCards() {
    HapticFeedback.heavyImpact();
    setState(() {
      _cards.shuffle();
      _currentIndex = 0;
      _showFront = true;
      _applyFilter();
    });
  }

  /// Records a correct answer, throws the card away with a green glow and
  /// moves to the next one.
  Future<void> _markCorrect() async {
    final card = _currentCard;
    if (card == null || _answering) return;
    _answering = true;
    HapticFeedback.mediumImpact();
    setState(() {
      card.recordReview(true);
      _score++;
      _attempts++;
      _currentStreak++;
      if (_currentStreak > _bestStreak) {
        _bestStreak = _currentStreak;
      }
    });
    await _deckKey.currentState?.throwCard(
      toLeft: true,
      glow: Colors.greenAccent,
    );
    _answering = false;
    if (!mounted) return;
    _nextCard();
    _checkAchievements();
  }

  /// Records a wrong answer; the card shakes with a red glow and stays.
  void _markIncorrect() {
    final card = _currentCard;
    if (card == null || _answering) return;
    HapticFeedback.heavyImpact();
    setState(() {
      card.recordReview(false);
      _attempts++;
      _currentStreak = 0;
    });
    _deckKey.currentState?.shake();
    _checkAchievements();
  }

  /// Unlocks any achievements whose targets are now met and celebrates them.
  void _checkAchievements() {
    final newly = _achievements.check(_cards, bestAnswerStreak: _bestStreak);
    if (newly.isEmpty || !mounted) return;
    _confettiController.play();
    HapticFeedback.heavyImpact();
    final text = newly.length == 1
        ? '🏆 Achievement unlocked: ${newly.first.title}'
        : '🏆 ${newly.length} achievements unlocked: '
              '${newly.map((a) => a.title).join(', ')}';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        duration: const Duration(seconds: 4),
        action: SnackBarAction(label: 'View', onPressed: _openAchievements),
      ),
    );
  }

  void _openAchievements() {
    // Don't carry the "unlocked" message (and its View button) onto the page.
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AchievementsPage(
          unlocked: _achievements.unlocked,
          data: _achievements.data(_cards, bestAnswerStreak: _bestStreak),
          isDarkMode: _isDarkMode,
        ),
      ),
    );
  }

  void _filterCards(String query) {
    setState(() {
      _searchQuery = query;
      _currentIndex = 0;
      _showFront = true;
      _applyFilter();
    });
  }

  Future<void> _addCard() async {
    final card = await showCardEditorSheet(
      context,
      existingCategories: _categories,
      isDarkMode: _isDarkMode,
    );
    if (card == null || !mounted) return;
    setState(() {
      _cards.add(card);
      _applyFilter();
      // Jump to the new card if it's visible under the current search.
      final i = _displayedCards.indexOf(card);
      if (i >= 0) _currentIndex = i;
      _showFront = true;
    });
    _achievements.cardsAdded++;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Card added')));
    _checkAchievements();
  }

  Future<void> _editCurrentCard() async {
    final card = _currentCard;
    if (card == null) return;
    final edited = await showCardEditorSheet(
      context,
      card: card,
      existingCategories: _categories,
      isDarkMode: _isDarkMode,
    );
    if (edited == null || !mounted) return;
    setState(() {
      _applyFilter();
      final i = _displayedCards.indexOf(card);
      if (i >= 0) _currentIndex = i;
    });
  }

  Future<void> _deleteCurrentCard() async {
    final card = _currentCard;
    if (card == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete card?'),
        content: Text('"${card.question}" will be removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final index = _cards.indexOf(card);
    setState(() {
      _cards.remove(card);
      _showFront = true;
      _applyFilter();
    });
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: const Text('Card deleted'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            if (!mounted) return;
            setState(() {
              _cards.insert(index.clamp(0, _cards.length), card);
              _applyFilter();
              final i = _displayedCards.indexOf(card);
              if (i >= 0) _currentIndex = i;
            });
          },
        ),
      ),
    );
  }

  Future<void> _openQuiz() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QuizPage(
          cards: _cards,
          isDarkMode: _isDarkMode,
          onFinished: _achievements.recordQuiz,
        ),
      ),
    );
    // Quiz answers update each card's review count and accuracy.
    if (!mounted) return;
    setState(() {});
    _checkAchievements();
  }

  Future<void> _openChallenge() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChallengePage(
          cards: _cards,
          isDarkMode: _isDarkMode,
          bestScore: _achievements.bestChallengeScore,
          onNewBest: (_) {}, // recorded by onFinished
          onFinished: _achievements.recordChallenge,
        ),
      ),
    );
    // Challenge answers update each card's review count and accuracy.
    if (!mounted) return;
    setState(() {});
    _checkAchievements();
  }

  void _openStats() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StatsPage(cards: _cards, isDarkMode: _isDarkMode),
      ),
    );
  }

  Future<void> _openManageCards() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ManageCardsPage(
          cards: _cards,
          isDarkMode: _isDarkMode,
          onChanged: () {
            if (mounted) setState(_applyFilter);
          },
          onCardAdded: () => _achievements.cardsAdded++,
        ),
      ),
    );
    if (!mounted) return;
    setState(() {
      _showFront = true;
      _applyFilter();
    });
    _checkAchievements();
  }

  void _rateCard(double rating) {
    HapticFeedback.lightImpact();
    setState(() {
      _displayedCards[_currentIndex].userRating = rating;
    });
  }

  String _getDifficultyEmoji(String difficulty) {
    switch (difficulty) {
      case 'easy':
        return '🟢';
      case 'hard':
        return '🔴';
      default:
        return '🟡';
    }
  }

  void _resetStats() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _isDarkMode ? Colors.grey[850] : Colors.white,
        title: Text(
          'Reset Statistics?',
          style: TextStyle(color: _isDarkMode ? Colors.white : Colors.black87),
        ),
        content: Text(
          'This will reset all your progress, streaks, and card statistics.',
          style: TextStyle(
            color: _isDarkMode ? Colors.white70 : Colors.black87,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: TextStyle(
                color: _isDarkMode ? Colors.white70 : Colors.black87,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                for (var card in _cards) {
                  card.resetStats();
                }
                _currentStreak = 0;
                _bestStreak = 0;
                _score = 0;
                _attempts = 0;
              });
              Navigator.pop(context);
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(const SnackBar(content: Text('Statistics reset')));
            },
            child: const Text('Reset', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = _isDarkMode;
    final fg = dark ? Colors.white : const Color(0xFF1B1D2A);
    final card = _currentCard;
    final hasCards = _displayedCards.isNotEmpty;

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: dark ? const Color(0xFF070A18) : const Color(0xFFF4F6FF),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: _isDarkMode
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        surfaceTintColor: Colors.transparent,
        foregroundColor: fg,
        titleSpacing: 20,
        title: GradientText(
          'Flashcards',
          style: GoogleFonts.outfit(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
          colors: dark
              ? const [Color(0xFF9FA8FF), Color(0xFFFF8AD8)]
              : const [Color(0xFF3D5AFE), Color(0xFFD500F9)],
        ),
        actions: [
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: "Quiz",
            onPressed: _openQuiz,
            icon: const Icon(Icons.quiz_outlined),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: "Challenge",
            onPressed: _openChallenge,
            icon: const Icon(Icons.timer_outlined),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: "Manage Cards",
            onPressed: _openManageCards,
            icon: const Icon(Icons.library_books_outlined),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: "Stats",
            onPressed: _openStats,
            icon: const Icon(Icons.insights),
          ),
          PopupMenuButton<String>(
            tooltip: "More",
            iconColor: fg,
            onSelected: (value) {
              switch (value) {
                case 'dark':
                  setState(() => _isDarkMode = !_isDarkMode);
                case 'achievements':
                  _openAchievements();
                case 'info':
                  _showDeveloperInfo();
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'dark',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    _isDarkMode ? Icons.light_mode : Icons.dark_mode,
                  ),
                  title: Text(_isDarkMode ? 'Light mode' : 'Dark mode'),
                ),
              ),
              const PopupMenuItem(
                value: 'achievements',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.emoji_events_outlined),
                  title: Text('Achievements'),
                ),
              ),
              const PopupMenuItem(
                value: 'info',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.info_outline),
                  title: Text('Developer info'),
                ),
              ),
            ],
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(child: AuroraBackground(dark: dark)),
          // With extendBodyBehindAppBar, SafeArea already includes the app
          // bar's height.
          SafeArea(
            child: Padding(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  // Stats
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Row(
                      children: [
                        _statChip(
                          icon: Icons.local_fire_department_rounded,
                          label: 'Streak',
                          value: _currentStreak,
                          colors: const [Color(0xFFFF9A44), Color(0xFFFF3D54)],
                        ),
                        const SizedBox(width: 10),
                        _statChip(
                          icon: Icons.star_rounded,
                          label: 'Best',
                          value: _bestStreak,
                          colors: const [Color(0xFFFFD54F), Color(0xFFFF8F00)],
                        ),
                        const SizedBox(width: 10),
                        _statChip(
                          icon: Icons.verified_rounded,
                          label: 'Score',
                          value: _attempts > 0
                              ? (_score * 100 / _attempts).round()
                              : 0,
                          suffix: '%',
                          colors: const [Color(0xFF00E0B0), Color(0xFF00A86B)],
                        ),
                      ],
                    ),
                  ).animate().fadeIn(duration: 400.ms).slideY(begin: -0.4),
                  const SizedBox(height: 12),
                  // Search
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: GlassPanel(
                      dark: dark,
                      radius: 18,
                      padding: EdgeInsets.zero,
                      child: TextField(
                        controller: _searchController,
                        onChanged: _filterCards,
                        style: TextStyle(color: fg),
                        decoration: InputDecoration(
                          hintText: 'Search cards...',
                          hintStyle: TextStyle(
                            color: fg.withValues(alpha: 0.45),
                          ),
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            color: fg.withValues(alpha: 0.6),
                          ),
                          suffixIcon: _searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: Icon(
                                    Icons.close_rounded,
                                    color: fg.withValues(alpha: 0.6),
                                  ),
                                  onPressed: () {
                                    _searchController.clear();
                                    _filterCards('');
                                  },
                                )
                              : null,
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                        ),
                      ),
                    ),
                  ).animate().fadeIn(delay: 80.ms, duration: 400.ms),
                  const SizedBox(height: 12),
                  _buildProgress(fg),
                  // The deck
                  Expanded(
                    child: hasCards
                        ? CardDeck(
                            key: _deckKey,
                            cards: _displayedCards,
                            index: _currentIndex,
                            showFront: _showFront,
                            isDark: dark,
                            onFlip: _flipCard,
                            onSwipeLeft: _nextCard,
                            onSwipeRight: _previousCard,
                          )
                        : _buildEmptyDeck(fg),
                  ),
                  if (card != null) _buildRatingRow(card, fg),
                  const SizedBox(height: 10),
                  _buildToolbar(fg),
                  const SizedBox(height: 12),
                  _buildAnswerRow(),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirectionality: BlastDirectionality.explosive,
              numberOfParticles: 30,
              emissionFrequency: 0.04,
              colors: const [
                Color(0xFF3D5AFE),
                Color(0xFFD500F9),
                Color(0xFF00E0B0),
                Color(0xFFFFD54F),
                Color(0xFFFF3D54),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statChip({
    required IconData icon,
    required String label,
    required int value,
    required List<Color> colors,
    String suffix = '',
  }) {
    final fg = _isDarkMode ? Colors.white : const Color(0xFF1B1D2A);
    return Expanded(
      child: GlassPanel(
        dark: _isDarkMode,
        radius: 18,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: colors),
                boxShadow: [
                  BoxShadow(
                    color: colors.last.withValues(alpha: 0.45),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Icon(icon, size: 19, color: Colors.white),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AnimatedCount(
                    value: value,
                    suffix: suffix,
                    style: GoogleFonts.outfit(
                      fontSize: 18,
                      height: 1.1,
                      fontWeight: FontWeight.w800,
                      color: fg,
                    ),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: fg.withValues(alpha: 0.55),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgress(Color fg) {
    final n = _displayedCards.length;
    final progress = n == 0 ? 0.0 : (_currentIndex + 1) / n;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                n == 0 ? 'No cards' : "Card ${_currentIndex + 1} of $n",
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: fg.withValues(alpha: 0.8),
                ),
              ),
              const Spacer(),
              Icon(
                Icons.swipe_rounded,
                size: 15,
                color: fg.withValues(alpha: 0.45),
              ),
              const SizedBox(width: 4),
              Text(
                _showFront ? 'Swipe or tap to flip' : 'Tap to flip back',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: fg.withValues(alpha: 0.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, c) => Stack(
              children: [
                Container(
                  height: 6,
                  decoration: BoxDecoration(
                    color: fg.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeOutCubic,
                  height: 6,
                  width: c.maxWidth * progress,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF3D5AFE), Color(0xFFD500F9)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(
                          0xFFD500F9,
                        ).withValues(alpha: _isDarkMode ? 0.6 : 0.35),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyDeck(Color fg) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: GlassPanel(
          dark: _isDarkMode,
          radius: 28,
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _cards.isEmpty
                    ? Icons.style_outlined
                    : Icons.search_off_rounded,
                size: 56,
                color: fg.withValues(alpha: 0.6),
              ),
              const SizedBox(height: 12),
              Text(
                _cards.isEmpty
                    ? 'No cards yet — tap + to add one'
                    : 'No cards found',
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: fg.withValues(alpha: 0.8),
                ),
              ),
            ],
          ),
        ),
      ).animate().fadeIn(duration: 400.ms).scaleXY(begin: 0.9),
    );
  }

  String _difficultyLabel(String d) => switch (d) {
    'easy' => 'Easy',
    'hard' => 'Hard',
    _ => 'Medium',
  };

  Widget _buildRatingRow(Flashcard card, Color fg) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: fg.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '${_getDifficultyEmoji(card.difficulty)} '
              '${_difficultyLabel(card.difficulty)}',
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: fg.withValues(alpha: 0.75),
              ),
            ),
          ),
          const SizedBox(width: 10),
          for (var i = 0; i < 5; i++)
            Tooltip(
              message: 'Rate ${i + 1}',
              child: Pressable(
                pressedScale: 0.75,
                onTap: () => _rateCard((i + 1).toDouble()),
                child: Padding(
                  padding: const EdgeInsets.all(3),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 450),
                    switchInCurve: Curves.elasticOut,
                    transitionBuilder: (child, a) =>
                        ScaleTransition(scale: a, child: child),
                    child: Icon(
                      i < card.userRating
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      key: ValueKey(i < card.userRating),
                      size: 26,
                      color: i < card.userRating
                          ? const Color(0xFFFFB300)
                          : fg.withValues(alpha: 0.3),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _toolButton({
    required IconData icon,
    required String label,
    required String tooltip,
    required VoidCallback? onTap,
    Color? color,
    Widget? iconWidget,
  }) {
    final fg = _isDarkMode ? Colors.white : const Color(0xFF1B1D2A);
    return Expanded(
      child: Tooltip(
        message: tooltip,
        child: Pressable(
          onTap: onTap,
          pressedScale: 0.85,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                iconWidget ??
                    Icon(
                      icon,
                      size: 23,
                      color: color ?? fg.withValues(alpha: 0.8),
                    ),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 1,
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: fg.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildToolbar(Color fg) {
    final has = _displayedCards.isNotEmpty;
    final fav = _currentCard?.isFavorite == true;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GlassPanel(
        dark: _isDarkMode,
        radius: 22,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Row(
          children: [
            _toolButton(
              icon: Icons.undo_rounded,
              label: 'Back',
              tooltip: 'Previous card',
              onTap: has ? _previousCard : null,
            ),
            _toolButton(
              icon: Icons.redo_rounded,
              label: 'Next',
              tooltip: 'Next card',
              onTap: has ? _nextCard : null,
            ),
            _toolButton(
              icon: Icons.shuffle_rounded,
              label: 'Shuffle',
              tooltip: 'Shuffle cards',
              onTap: _cards.length > 1 ? _shuffleCards : null,
            ),
            _toolButton(
              icon: Icons.favorite_rounded,
              label: 'Favorite',
              tooltip: fav ? 'Remove from favorites' : 'Add to favorites',
              onTap: has
                  ? () {
                      _toggleFavorite();
                      ScaffoldMessenger.of(context).hideCurrentSnackBar();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            _currentCard?.isFavorite == true
                                ? 'Added to favorites ❤️'
                                : 'Removed from favorites',
                          ),
                          duration: const Duration(seconds: 1),
                        ),
                      );
                    }
                  : null,
              iconWidget: AnimatedSwitcher(
                duration: const Duration(milliseconds: 500),
                switchInCurve: Curves.elasticOut,
                transitionBuilder: (child, a) =>
                    ScaleTransition(scale: a, child: child),
                child: Icon(
                  fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  key: ValueKey(fav),
                  size: 23,
                  color: fav
                      ? const Color(0xFFFF2E63)
                      : fg.withValues(alpha: 0.8),
                ),
              ),
            ),
            _toolButton(
              icon: Icons.edit_rounded,
              label: 'Edit',
              tooltip: 'Edit card',
              onTap: has ? _editCurrentCard : null,
            ),
            _toolButton(
              icon: Icons.delete_outline_rounded,
              label: 'Delete',
              tooltip: 'Delete card',
              color: const Color(0xFFFF5F6D),
              onTap: has ? _deleteCurrentCard : null,
            ),
            _toolButton(
              icon: Icons.restart_alt_rounded,
              label: 'Reset',
              tooltip: 'Reset statistics',
              onTap: _resetStats,
            ),
          ],
        ),
      ),
    ).animate().fadeIn(delay: 150.ms, duration: 400.ms).slideY(begin: 0.4);
  }

  Widget _answerButton({
    required String label,
    required IconData icon,
    required List<Color> colors,
    required VoidCallback? onTap,
  }) {
    return Expanded(
      child: Pressable(
        onTap: onTap,
        child: Container(
          height: 56,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: colors,
            ),
            boxShadow: [
              BoxShadow(
                color: colors.last.withValues(alpha: 0.45),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 22),
              const SizedBox(width: 6),
              Text(
                label,
                style: GoogleFonts.outfit(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAnswerRow() {
    final has = _displayedCards.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          _answerButton(
            label: 'Incorrect',
            icon: Icons.close_rounded,
            colors: const [Color(0xFFFF7A85), Color(0xFFFF2E63)],
            onTap: has ? _markIncorrect : null,
          ),
          const SizedBox(width: 12),
          // Add card: the centre button between the two answers.
          Tooltip(
            message: 'Add card',
            child: Pressable(
              onTap: _addCard,
              pressedScale: 0.85,
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF536DFE), Color(0xFFD500F9)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF7C4DFF).withValues(alpha: 0.5),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.add_rounded,
                  color: Colors.white,
                  size: 30,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          _answerButton(
            label: 'Correct',
            icon: Icons.check_rounded,
            colors: const [Color(0xFF2EE6B5), Color(0xFF00A86B)],
            onTap: has ? _markCorrect : null,
          ),
        ],
      ),
    ).animate().fadeIn(delay: 220.ms, duration: 400.ms).slideY(begin: 0.6);
  }

  void _showDeveloperInfo() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: _isDarkMode
                  ? [Colors.grey[850]!, Colors.grey[900]!]
                  : [Colors.indigo.shade50, Colors.white],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 20,
                offset: const Offset(0, -5),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Drag handle
              Container(
                width: 50,
                height: 5,
                decoration: BoxDecoration(
                  color: _isDarkMode ? Colors.white38 : Colors.black38,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 20),
              // Avatar with gradient border
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [Colors.indigo, Colors.deepPurple, Colors.blue],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.indigo.withOpacity(0.4),
                      blurRadius: 15,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: CircleAvatar(
                  radius: 48,
                  backgroundColor: _isDarkMode
                      ? Colors.grey[800]
                      : Colors.white,
                  child: CircleAvatar(
                    radius: 45,
                    backgroundImage: const AssetImage(
                      'assets/Linkedin new pfp.png',
                    ),
                    backgroundColor: Colors.indigo.withOpacity(0.1),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              // Name
              Text(
                "Muhammad Hammas Rasheed",
                style: GoogleFonts.outfit(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: _isDarkMode ? Colors.white : Colors.black87,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              // Title with icon
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.code,
                    size: 18,
                    color: _isDarkMode
                        ? Colors.indigoAccent
                        : Colors.indigo.shade700,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    "Flutter Developer",
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: _isDarkMode
                          ? Colors.indigoAccent
                          : Colors.indigo.shade700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Bio
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: _isDarkMode ? Colors.grey[800] : Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: _isDarkMode
                        ? Colors.grey[700]!
                        : Colors.indigo.withOpacity(0.2),
                  ),
                ),
                child: Text(
                  "Passionate about creating beautiful and functional mobile applications with Flutter.",
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: _isDarkMode ? Colors.white70 : Colors.black54,
                    height: 1.4,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Skills chips
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  _buildSkillChip("Flutter", Colors.blue),
                  _buildSkillChip("Dart", Colors.teal),
                  _buildSkillChip("UI/UX", Colors.purple),
                  _buildSkillChip("Firebase", Colors.orange),
                ],
              ),
              const SizedBox(height: 20),
              // Divider
              Container(
                height: 1,
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.transparent,
                      Colors.indigo.withOpacity(0.3),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              // Social links
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildSocialButton(
                    imagePath: 'assets/Linkedin logo.png',
                    color: const Color(0xFF0077B5),
                    label: "LinkedIn",
                    onTap: () => _launchURL(
                      'https://www.linkedin.com/in/muhammad-hammas-rasheed-457801373/',
                    ),
                  ),
                  const SizedBox(width: 16),
                  _buildSocialButton(
                    icon: FontAwesomeIcons.globe,
                    color: Colors.deepPurple,
                    label: "Portfolio",
                    onTap: () => _launchURL('https://hammas.unaux.com/'),
                  ),
                  const SizedBox(width: 16),
                  _buildSocialButton(
                    imagePath: 'assets/Github logo.png',
                    color: Colors.black87,
                    label: "GitHub",
                    onTap: () => _launchURL('https://github.com/HammasT1'),
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSkillChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3), width: 1),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: color.withOpacity(0.9),
        ),
      ),
    );
  }

  Widget _buildSocialButton({
    FaIconData? icon,
    String? imagePath,
    required Color color,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.3), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.15),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (imagePath != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Image.asset(
                  imagePath,
                  width: 24,
                  height: 24,
                  fit: BoxFit.contain,
                ),
              )
            else if (icon != null)
              FaIcon(icon, color: color, size: 24),
            const SizedBox(height: 6),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _launchURL(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not launch $url')));
      }
    }
  }
}
