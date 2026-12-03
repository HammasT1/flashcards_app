import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

/// One face of a flashcard. The front is a rich gradient in the card's
/// colour with a sweeping sheen; the back is a light "answer" face.
/// Fills the size it's given.
class FlashcardView extends StatelessWidget {
  final String text;
  final bool isFront;
  final String category;
  final Color accentColor;
  final double reviewCount;
  final double accuracy;
  final bool isDark;

  /// Whether the sheen sweep runs (off for the cards stacked behind).
  final bool animated;

  const FlashcardView({
    super.key,
    required this.text,
    required this.isFront,
    required this.category,
    required this.accentColor,
    this.reviewCount = 0,
    this.accuracy = 0,
    this.isDark = false,
    this.animated = true,
  });

  double get _fontSize {
    final n = text.length;
    if (n > 140) return 17;
    if (n > 80) return 20;
    if (n > 40) return 24;
    return 28;
  }

  @override
  Widget build(BuildContext context) {
    final hsl = HSLColor.fromColor(accentColor);
    final deep = hsl
        .withLightness((hsl.lightness - 0.18).clamp(0.08, 1.0))
        .toColor();
    final bright = hsl
        .withLightness((hsl.lightness + 0.08).clamp(0.0, 0.75))
        .withSaturation((hsl.saturation + 0.1).clamp(0.0, 1.0))
        .toColor();
    final radius = BorderRadius.circular(28);
    final shadow = [
      BoxShadow(
        color: accentColor.withValues(alpha: isDark ? 0.45 : 0.35),
        blurRadius: 30,
        offset: const Offset(0, 14),
      ),
    ];
    return isFront
        ? _front(radius, shadow, bright, deep)
        : _back(radius, shadow, deep);
  }

  Widget _front(
    BorderRadius radius,
    List<BoxShadow> shadow,
    Color bright,
    Color deep,
  ) {
    final card = Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: shadow,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [bright, accentColor, deep],
        ),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            // Decorative rings.
            Positioned(
              right: -50,
              top: -50,
              child: _ring(170, Colors.white.withValues(alpha: 0.12)),
            ),
            Positioned(
              left: -40,
              bottom: -60,
              child: _ring(150, Colors.white.withValues(alpha: 0.08)),
            ),
            // Glossy top highlight.
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.center,
                    colors: [
                      Colors.white.withValues(alpha: 0.22),
                      Colors.white.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 16),
              child: Column(
                children: [
                  Row(
                    children: [
                      _chip(
                        category,
                        Colors.white.withValues(alpha: 0.22),
                        Colors.white,
                      ),
                      const Spacer(),
                      Icon(
                        Icons.help_outline_rounded,
                        color: Colors.white.withValues(alpha: 0.8),
                        size: 22,
                      ),
                    ],
                  ),
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        child: Text(
                          text,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.outfit(
                            fontSize: _fontSize,
                            height: 1.2,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            shadows: [
                              Shadow(
                                color: Colors.black.withValues(alpha: 0.25),
                                blurRadius: 12,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.touch_app_rounded,
                        size: 16,
                        color: Colors.white.withValues(alpha: 0.75),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Tap to reveal',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.4,
                          color: Colors.white.withValues(alpha: 0.75),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (!animated) return card;
    return card
        .animate(onPlay: (c) => c.repeat())
        .shimmer(
          delay: 2500.ms,
          duration: 1600.ms,
          angle: 0.6,
          color: Colors.white.withValues(alpha: 0.35),
        );
  }

  Widget _back(BorderRadius radius, List<BoxShadow> shadow, Color deep) {
    final surface = isDark ? const Color(0xFF161A2E) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF1B1D2A);
    final accentText = isDark
        ? HSLColor.fromColor(accentColor).withLightness(0.72).toColor()
        : deep;

    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: shadow,
        border: Border.all(
          color: accentColor.withValues(alpha: 0.55),
          width: 2,
        ),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(accentColor.withValues(alpha: 0.12), surface),
            surface,
          ],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 16),
      child: Column(
        children: [
          Row(
            children: [
              _chip(
                'Answer',
                accentColor.withValues(alpha: 0.15),
                accentText,
                icon: Icons.lightbulb_rounded,
              ),
              const Spacer(),
              Flexible(
                child: Text(
                  category,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: accentText.withValues(alpha: 0.8),
                  ),
                ),
              ),
            ],
          ),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: Text(
                  text,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(
                    fontSize: _fontSize,
                    height: 1.25,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
              ),
            ),
          ),
          if (reviewCount > 0)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _stat(
                  Icons.repeat_rounded,
                  '${reviewCount.toInt()} reviews',
                  textColor.withValues(alpha: 0.6),
                ),
                const SizedBox(width: 14),
                _stat(
                  Icons.trending_up_rounded,
                  '${accuracy.toStringAsFixed(0)}% right',
                  accentText,
                ),
              ],
            )
          else
            Text(
              'Did you get it? Mark it below',
              style: GoogleFonts.inter(
                fontSize: 12,
                color: textColor.withValues(alpha: 0.55),
              ),
            ),
        ],
      ),
    );
  }

  Widget _ring(double size, Color color) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: color, width: 18),
    ),
  );

  Widget _chip(String label, Color bg, Color fg, {IconData? icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 12,
              letterSpacing: 0.5,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(IconData icon, String label, Color color) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 15, color: color),
      const SizedBox(width: 4),
      Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    ],
  );
}
