import 'dart:math';

import 'package:flutter/material.dart';

import '../flashcard.dart';
import '../flashcard_view.dart';

/// The home screen's card stack.
///
/// * The current card sits on top with the next two peeking out behind.
/// * Drag it: it follows the finger and tilts. Let go past the threshold and
///   it's thrown off screen ([onSwipeLeft] = next, [onSwipeRight] = previous);
///   otherwise it springs back.
/// * Tap: a 3D flip (with perspective) between question and answer.
/// * [CardDeckState.throwCard] and [CardDeckState.shake] let the parent play
///   the "correct" and "incorrect" animations.
class CardDeck extends StatefulWidget {
  final List<Flashcard> cards;
  final int index;
  final bool showFront;
  final bool isDark;
  final VoidCallback onFlip;
  final VoidCallback onSwipeLeft;
  final VoidCallback onSwipeRight;

  const CardDeck({
    super.key,
    required this.cards,
    required this.index,
    required this.showFront,
    required this.isDark,
    required this.onFlip,
    required this.onSwipeLeft,
    required this.onSwipeRight,
  });

  @override
  State<CardDeck> createState() => CardDeckState();
}

class CardDeckState extends State<CardDeck> with TickerProviderStateMixin {
  late final AnimationController _flip = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 550),
    value: widget.showFront ? 0 : 1,
  );
  late final AnimationController _drag = AnimationController.unbounded(
    vsync: this,
  );
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
    value: 1,
  );
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );
  late final AnimationController _glow = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );

  /// Horizontal drag in pixels (driven by [_drag]); vertical is a small extra.
  double _dy = 0;
  Color _glowColor = Colors.green;
  double _width = 300;
  bool _throwing = false;

  @override
  void didUpdateWidget(CardDeck oldWidget) {
    super.didUpdateWidget(oldWidget);
    final old = oldWidget;
    final changedCard =
        old.index != widget.index ||
        old.cards.length != widget.cards.length ||
        (widget.cards.isNotEmpty &&
            old.cards.isNotEmpty &&
            old.index < old.cards.length &&
            widget.index < widget.cards.length &&
            !identical(old.cards[old.index], widget.cards[widget.index]));
    if (changedCard) {
      // New card on top: snap to its front and rise from the stack.
      _flip.value = widget.showFront ? 0 : 1;
      _drag.value = 0;
      _dy = 0;
      _enter.forward(from: 0);
    } else if (old.showFront != widget.showFront) {
      widget.showFront
          ? _flip.animateTo(0, curve: Curves.easeInOutCubic)
          : _flip.animateTo(1, curve: Curves.easeInOutCubic);
    }
  }

  @override
  void dispose() {
    _flip.dispose();
    _drag.dispose();
    _enter.dispose();
    _shake.dispose();
    _glow.dispose();
    super.dispose();
  }

  /// Throws the top card off to one side (with an optional coloured glow),
  /// completing when it's gone. The parent then moves to the next card.
  Future<void> throwCard({required bool toLeft, Color? glow}) async {
    if (_throwing) return;
    _throwing = true;
    if (glow != null) {
      _glowColor = glow;
      _glow.forward(from: 0);
    }
    await _drag.animateTo(
      (toLeft ? -1 : 1) * _width * 1.6,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeInCubic,
    );
    _throwing = false;
    // The parent normally shows a new card right after this, which resets
    // the deck. If the same card stays on top (a deck of one), bring it back.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _drag.value.abs() < 1) return;
      _drag.value = 0;
      setState(() => _dy = 0);
      _enter.forward(from: 0);
    });
  }

  /// Head-shake for a wrong answer, with a red glow.
  void shake() {
    _glowColor = Colors.redAccent;
    _glow.forward(from: 0);
    _shake.forward(from: 0);
  }

  void _onPanUpdate(DragUpdateDetails d) {
    if (_throwing) return;
    _drag.stop();
    setState(() => _dy = (_dy + d.delta.dy * 0.25).clamp(-40.0, 40.0));
    _drag.value += d.delta.dx;
  }

  Future<void> _onPanEnd(DragEndDetails d) async {
    if (_throwing) return;
    final dx = _drag.value;
    final vx = d.velocity.pixelsPerSecond.dx;
    final threshold = _width * 0.3;
    if (dx.abs() > threshold || (vx.abs() > 900 && dx.abs() > 30)) {
      final toLeft = (dx.abs() > threshold ? dx : vx) < 0;
      await throwCard(toLeft: toLeft);
      toLeft ? widget.onSwipeLeft() : widget.onSwipeRight();
    } else {
      setState(() => _dy = 0);
      _drag.animateTo(
        0,
        duration: const Duration(milliseconds: 650),
        curve: Curves.elasticOut,
      );
    }
  }

  Widget _face(Flashcard card, {required bool front, bool animated = true}) {
    return FlashcardView(
      key: ValueKey('${identityHashCode(card)}-$front'),
      text: front ? card.question : card.answer,
      isFront: front,
      category: card.category,
      accentColor: card.accentColor,
      reviewCount: card.reviewCount.toDouble(),
      accuracy: card.getAccuracy(),
      isDark: widget.isDark,
      animated: animated,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cards = widget.cards;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = min(constraints.maxWidth - 48, 420.0);
        final height = (constraints.maxHeight - 40).clamp(200.0, 360.0);
        _width = width;
        if (cards.isEmpty) return const SizedBox.shrink();

        // Up to two cards peeking out behind the top one.
        final behind = [
          for (var i = 1; i <= min(2, cards.length - 1); i++)
            cards[(widget.index + i) % cards.length],
        ];
        final top = cards[widget.index];

        return AnimatedBuilder(
          animation: Listenable.merge([_flip, _drag, _enter, _shake, _glow]),
          builder: (context, _) {
            final dx = _drag.value;
            final dragProgress = (dx.abs() / (width * 0.6)).clamp(0.0, 1.0);
            final enter = Curves.easeOutBack.transform(_enter.value);

            // Slot k (0 = top) is scaled down and raised; dragging or
            // entering moves every card one slot forward.
            Matrix4 slot(double k) {
              final s = 1 - 0.07 * k;
              return Matrix4.identity()
                ..translateByDouble(0, -22 * k, 0, 1)
                ..scaleByDouble(s, s, 1, 1);
            }

            final stack = <Widget>[];
            for (var i = behind.length - 1; i >= 0; i--) {
              final k = (i + 1) - dragProgress + (1 - enter);
              stack.add(
                Transform(
                  alignment: Alignment.topCenter,
                  transform: slot(k.clamp(0.0, 3.0)),
                  child: Opacity(
                    opacity: (1 - 0.25 * k).clamp(0.0, 1.0),
                    child: SizedBox(
                      width: width,
                      height: height,
                      child: _face(behind[i], front: true, animated: false),
                    ),
                  ),
                ),
              );
            }

            // Top card: drag, tilt, entrance, shake and 3D flip.
            final angle = _flip.value * pi;
            final showBack = angle > pi / 2;
            final shakeX = sin(_shake.value * pi * 6) * 14 * (1 - _shake.value);
            final tilt = dx / width * 0.35;
            final topTransform = slot(1 - enter)
              ..translateByDouble(dx + shakeX, _dy, 0, 1)
              ..rotateZ(tilt);
            final glow = sin(_glow.value * pi);

            final flipped = Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0012)
                ..rotateY(angle)
                ..rotateY(showBack ? pi : 0),
              child: _face(top, front: !showBack),
            );

            stack.add(
              Transform(
                alignment: Alignment.topCenter,
                transform: topTransform,
                child: Container(
                  width: width,
                  height: height,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      if (glow > 0)
                        BoxShadow(
                          color: _glowColor.withValues(alpha: 0.7 * glow),
                          blurRadius: 40 * glow,
                          spreadRadius: 6 * glow,
                        ),
                    ],
                  ),
                  child: flipped,
                ),
              ),
            );

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.onFlip,
              onPanUpdate: _onPanUpdate,
              onPanEnd: _onPanEnd,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.only(top: 40),
                  child: SizedBox(
                    width: width,
                    height: height,
                    child: Stack(clipBehavior: Clip.none, children: stack),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
