import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:confetti/confetti.dart';
import 'achievements.dart';
import 'achievements_page.dart';
import 'card_editor_sheet.dart';
import 'challenge_page.dart';
import 'flashcard.dart';
import 'flashcard_view.dart';
import 'manage_cards_page.dart';
import 'quiz_page.dart';
import 'stats_page.dart';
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
  double _swipeOffset = 0.0;
  bool _isSwipingRight = false;

  // New features
  bool _isDarkMode = false;
  int _currentStreak = 0;
  int _bestStreak = 0;

  /// Unlocked achievements and the quiz/challenge/card-added counters.
  final AchievementTracker _achievements = AchievementTracker();
  String _searchQuery = '';
  List<Flashcard> _displayedCards = [];
  late AnimationController _swipeAnimationController;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 3),
    );
    _swipeAnimationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _displayedCards = List.from(_cards);
  }

  @override
  void dispose() {
    _confettiController.dispose();
    _swipeAnimationController.dispose();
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
      _swipeOffset = 0.0;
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
      _swipeOffset = 0.0;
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

  void _markCorrect() {
    HapticFeedback.mediumImpact();
    setState(() {
      _displayedCards[_currentIndex].recordReview(true);
      _score++;
      _attempts++;
      _currentStreak++;
      if (_currentStreak > _bestStreak) {
        _bestStreak = _currentStreak;
      }
      _nextCard();
    });
    _checkAchievements();
  }

  void _markIncorrect() {
    HapticFeedback.heavyImpact();
    setState(() {
      _displayedCards[_currentIndex].recordReview(false);
      _attempts++;
      _currentStreak = 0;
    });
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
    return Scaffold(
      extendBody: true,
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add card',
        onPressed: _addCard,
        child: const Icon(Icons.add),
      ),
      backgroundColor: _isDarkMode ? Colors.grey[900] : Colors.grey[50],
      appBar: AppBar(
        title: Text(
          "Flashcards",
          style: TextStyle(color: _isDarkMode ? Colors.white : Colors.black87),
        ),
        elevation: 0,
        backgroundColor: _isDarkMode ? Colors.grey[900] : Colors.white,
        surfaceTintColor: Colors.transparent,
        iconTheme: IconThemeData(
          color: _isDarkMode ? Colors.white : Colors.black87,
        ),
        actions: [
          IconButton(
            tooltip: "Quiz",
            onPressed: _openQuiz,
            icon: const Icon(Icons.quiz_outlined),
          ),
          IconButton(
            tooltip: "Challenge",
            onPressed: _openChallenge,
            icon: const Icon(Icons.timer_outlined),
          ),
          IconButton(
            tooltip: "Manage Cards",
            onPressed: _openManageCards,
            icon: const Icon(Icons.library_books_outlined),
          ),
          IconButton(
            tooltip: "Stats",
            onPressed: _openStats,
            icon: const Icon(Icons.insights),
          ),
          PopupMenuButton<String>(
            tooltip: "More",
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
        ],
      ),
      body: Stack(
        children: [
          // Background gradients and shapes
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: _isDarkMode
                      ? const LinearGradient(
                          colors: [Color(0xFF0C0F1A), Color(0xFF131A2C)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        )
                      : const LinearGradient(
                          colors: [Color(0xFFF7F9FF), Color(0xFFFFFFFF)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                ),
              ),
            ),
          ),
          if (!_isDarkMode) ...[
            Positioned(
              top: -120,
              left: -80,
              child: _buildBlob(220, Colors.indigo.withOpacity(0.18)),
            ),
            Positioned(
              bottom: -130,
              right: -60,
              child: _buildBlob(260, Colors.deepOrange.withOpacity(0.16)),
            ),
          ] else ...[
            Positioned(
              top: -110,
              left: -60,
              child: _buildBlob(200, Colors.blueAccent.withOpacity(0.22)),
            ),
            Positioned(
              bottom: -140,
              right: -80,
              child: _buildBlob(240, Colors.purpleAccent.withOpacity(0.18)),
            ),
          ],
          // Main content
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Streak and Stats - make responsive
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildStatCard(
                          icon: Icons.local_fire_department,
                          label: 'Streak',
                          value: '$_currentStreak',
                          color: Colors.orange,
                        ),
                        const SizedBox(width: 12),
                        _buildStatCard(
                          icon: Icons.star,
                          label: 'Best Streak',
                          value: '$_bestStreak',
                          color: Colors.amber,
                        ),
                        const SizedBox(width: 12),
                        _buildStatCard(
                          icon: Icons.check_circle,
                          label: 'Score',
                          value: _attempts > 0
                              ? '${((_score / _attempts) * 100).toStringAsFixed(0)}%'
                              : '0%',
                          color: Colors.green,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                // Search Bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    onChanged: _filterCards,
                    style: TextStyle(
                      color: _isDarkMode ? Colors.white : Colors.black87,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search cards...',
                      hintStyle: TextStyle(
                        color: _isDarkMode ? Colors.white54 : Colors.black54,
                      ),
                      prefixIcon: Icon(
                        Icons.search,
                        color: _isDarkMode ? Colors.white70 : Colors.black54,
                      ),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: Icon(
                                Icons.clear,
                                color: _isDarkMode
                                    ? Colors.white70
                                    : Colors.black54,
                              ),
                              onPressed: () => _filterCards(''),
                            )
                          : null,
                      filled: true,
                      fillColor: _isDarkMode ? Colors.grey[800] : Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: _isDarkMode
                              ? Colors.grey[700]!
                              : Colors.grey[300]!,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: _isDarkMode
                              ? Colors.grey[700]!
                              : Colors.grey[300]!,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: _isDarkMode ? Colors.indigo : Colors.indigo,
                          width: 2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // Progress indicator
                _buildProgress(),
                const SizedBox(height: 16),
                // The Card Display with swipe animation
                GestureDetector(
                  onHorizontalDragUpdate: (details) {
                    setState(() {
                      _swipeOffset = details.delta.dx;
                      _isSwipingRight = _swipeOffset > 0;
                    });
                  },
                  onHorizontalDragEnd: (details) {
                    if (_swipeOffset.abs() > 100) {
                      if (_isSwipingRight) {
                        _previousCard();
                      } else {
                        _nextCard();
                      }
                    }
                    setState(() => _swipeOffset = 0);
                  },
                  onTap: _flipCard,
                  child: Transform.translate(
                    offset: Offset(_swipeOffset * 0.3, 0),
                    child: Opacity(
                      opacity: 1 - (_swipeOffset.abs() / 500),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 500),
                        transitionBuilder:
                            (Widget child, Animation<double> animation) {
                              final rotate = Tween(
                                begin: 3.14159265,
                                end: 0.0,
                              ).animate(animation);
                              return AnimatedBuilder(
                                animation: rotate,
                                child: child,
                                builder: (context, child) {
                                  final isUnder =
                                      (ValueKey(_showFront) != child?.key);
                                  final tilt =
                                      (animation.value - 0.5).abs() * 0.003;
                                  final value = isUnder
                                      ? min(rotate.value, 1.5707963)
                                      : rotate.value;
                                  return Transform(
                                    transform: Matrix4.rotationY(value)
                                      ..setEntry(3, 0, tilt),
                                    alignment: Alignment.center,
                                    child: child,
                                  );
                                },
                              );
                            },
                        child: _displayedCards.isEmpty
                            ? SizedBox(
                                height: 220,
                                child: Center(
                                  child: Text(
                                    _cards.isEmpty
                                        ? 'No cards yet — tap + to add one'
                                        : 'No cards found',
                                    style: GoogleFonts.outfit(
                                      fontSize: 18,
                                      color: _isDarkMode
                                          ? Colors.white70
                                          : Colors.black54,
                                    ),
                                  ),
                                ),
                              )
                            : FlashcardView(
                                key: ValueKey(_showFront),
                                text: _showFront
                                    ? _displayedCards[_currentIndex].question
                                    : _displayedCards[_currentIndex].answer,
                                isFront: _showFront,
                                category:
                                    _displayedCards[_currentIndex].category,
                                accentColor:
                                    _displayedCards[_currentIndex].accentColor,
                                reviewCount: _displayedCards[_currentIndex]
                                    .reviewCount
                                    .toDouble(),
                                accuracy: _displayedCards[_currentIndex]
                                    .getAccuracy(),
                              ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                // Difficulty and Rating
                if (_displayedCards.isNotEmpty)
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          Text(
                            'Difficulty: ${_getDifficultyEmoji(_displayedCards[_currentIndex].difficulty)}',
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Rating stars
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: List.generate(
                              5,
                              (index) => SizedBox(
                                width: 32,
                                height: 32,
                                child: IconButton(
                                  padding: EdgeInsets.zero,
                                  onPressed: () =>
                                      _rateCard((index + 1).toDouble()),
                                  icon: Icon(
                                    index <
                                            _displayedCards[_currentIndex]
                                                .userRating
                                        ? Icons.star
                                        : Icons.star_outline,
                                    color: Colors.amber,
                                  ),
                                  iconSize: 18,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                // Action Buttons - responsive
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: _displayedCards.isEmpty ? null : _nextCard,
                          icon: const Icon(Icons.skip_next_rounded, size: 16),
                          label: const Text(
                            "Next",
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.tonalIcon(
                          onPressed: _shuffleCards,
                          icon: const Icon(Icons.shuffle, size: 16),
                          label: const Text(
                            "Shuffle",
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _displayedCards.isEmpty
                              ? null
                              : () {
                                  _toggleFavorite();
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
                                },
                          icon: Icon(
                            _currentCard?.isFavorite == true
                                ? Icons.favorite
                                : Icons.favorite_outline,
                            color: Colors.red,
                            size: 16,
                          ),
                          label: const Text(
                            "Favorite",
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: _resetStats,
                          icon: const Icon(Icons.refresh, size: 16),
                          label: const Text(
                            "Reset",
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: _displayedCards.isEmpty
                              ? null
                              : _editCurrentCard,
                          icon: const Icon(Icons.edit_outlined, size: 16),
                          label: const Text(
                            "Edit",
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: _displayedCards.isEmpty
                              ? null
                              : _deleteCurrentCard,
                          icon: const Icon(
                            Icons.delete_outline,
                            size: 16,
                            color: Colors.red,
                          ),
                          label: const Text(
                            "Delete",
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                // Correct/Incorrect buttons
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green.shade400,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: _displayedCards.isEmpty
                              ? null
                              : _markCorrect,
                          icon: const Icon(Icons.check, size: 16),
                          label: const Text(
                            "Correct",
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red.shade400,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: _displayedCards.isEmpty
                              ? null
                              : _markIncorrect,
                          icon: const Icon(Icons.close, size: 16),
                          label: const Text(
                            "Incorrect",
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                if (_displayedCards.isNotEmpty)
                  Text(
                    "Card ${_currentIndex + 1} of ${_displayedCards.length}",
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: _isDarkMode ? color.withOpacity(0.2) : color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _isDarkMode ? color.withOpacity(0.5) : color.withOpacity(0.3),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.outfit(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 11,
              color: _isDarkMode ? Colors.white70 : Colors.black54,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBlob(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.35),
            blurRadius: 40,
            spreadRadius: 10,
          ),
        ],
      ),
    );
  }

  Widget _buildProgress() {
    final progress = _displayedCards.isEmpty
        ? 0
        : (_currentIndex + 1) / _displayedCards.length;
    return Column(
      children: [
        Text(
          _showFront ? "Tap to reveal" : "Tap to flip back",
          style: GoogleFonts.inter(
            fontSize: 14,
            color: _isDarkMode ? Colors.white70 : Colors.black54,
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          width: 220,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress.toDouble(),
              minHeight: 8,
              backgroundColor: _isDarkMode ? Colors.grey[700] : Colors.black12,
              valueColor: AlwaysStoppedAnimation<Color>(
                _isDarkMode ? Colors.indigoAccent : Colors.indigo,
              ),
            ),
          ),
        ),
      ],
    );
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
