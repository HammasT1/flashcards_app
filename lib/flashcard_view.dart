import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class FlashcardView extends StatefulWidget {
  final String text;
  final bool isFront;
  final String category;
  final Color accentColor;
  final double reviewCount;
  final double accuracy;

  const FlashcardView({
    super.key,
    required this.text,
    required this.isFront,
    required this.category,
    required this.accentColor,
    this.reviewCount = 0,
    this.accuracy = 0,
  });

  @override
  State<FlashcardView> createState() => _FlashcardViewState();
}

class _FlashcardViewState extends State<FlashcardView>
    with SingleTickerProviderStateMixin {
  late AnimationController _shimmerController;

  @override
  void initState() {
    super.initState();
    _shimmerController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _shimmerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.94, end: 1),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutBack,
      builder: (context, scale, child) {
        return Transform.scale(scale: scale, child: child);
      },
      child: Stack(
        children: [
          Card(
            elevation: 10,
            shadowColor: widget.accentColor.withOpacity(0.35),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
            child: Container(
              width: 340,
              height: 220,
              alignment: Alignment.center,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: widget.isFront
                      ? [
                          widget.accentColor.withOpacity(0.12),
                          widget.accentColor.withOpacity(0.04),
                        ]
                      : [Colors.green.shade50, Colors.green.shade100],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: widget.accentColor.withOpacity(0.35),
                  width: 1.2,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Category badge with animation
                  ScaleTransition(
                    scale: Tween<double>(begin: 0.8, end: 1.0).animate(
                      CurvedAnimation(
                        parent: _shimmerController,
                        curve: const Interval(0, 0.3, curve: Curves.easeOut),
                      ),
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: widget.accentColor.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Text(
                        widget.category,
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          letterSpacing: 0.6,
                          fontWeight: FontWeight.w600,
                          color: widget.accentColor.withOpacity(0.9),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  // Main text with fade animation. Flexible + scroll so long
                  // user-written questions/answers don't overflow the card.
                  Flexible(
                    child: FadeTransition(
                      opacity: Tween<double>(begin: 0.7, end: 1.0).animate(
                        CurvedAnimation(
                          parent: _shimmerController,
                          curve: const Interval(0.2, 0.6, curve: Curves.easeIn),
                        ),
                      ),
                      child: SingleChildScrollView(
                        child: Text(
                          widget.text,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.outfit(
                            fontSize: widget.text.length > 80 ? 18 : 24,
                            height: 1.25,
                            fontWeight: FontWeight.w700,
                            color: widget.isFront
                                ? Colors.black87
                                : Colors.green.shade900,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Review stats at bottom
                  if (widget.reviewCount > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.repeat, size: 14, color: Colors.black54),
                          const SizedBox(width: 4),
                          Text(
                            '${widget.reviewCount.toInt()} reviews',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              color: Colors.black54,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            Icons.trending_up,
                            size: 14,
                            color: Colors.green,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${widget.accuracy.toStringAsFixed(0)}%',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              color: Colors.green,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          // Shimmer effect overlay
          Positioned.fill(
            child: ShaderMask(
              shaderCallback: (bounds) {
                return LinearGradient(
                  begin: Alignment(-1 - _shimmerController.value * 2, 0),
                  end: Alignment(1 - _shimmerController.value * 2, 0),
                  colors: [
                    Colors.white.withOpacity(0),
                    Colors.white.withOpacity(0.3),
                    Colors.white.withOpacity(0),
                  ],
                  stops: const [0.0, 0.5, 1.0],
                ).createShader(bounds);
              },
              blendMode: BlendMode.overlay,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
