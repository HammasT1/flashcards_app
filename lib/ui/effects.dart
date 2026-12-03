import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';

/// Slowly drifting, glowing colour orbs behind the home screen.
///
/// Drawn with radial gradients (cheap compared to blur filters) inside a
/// [RepaintBoundary] so the rest of the screen doesn't repaint with it.
class AuroraBackground extends StatefulWidget {
  final bool dark;

  const AuroraBackground({super.key, required this.dark});

  @override
  State<AuroraBackground> createState() => _AuroraBackgroundState();
}

class _AuroraBackgroundState extends State<AuroraBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = widget.dark;
    return RepaintBoundary(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 600),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: dark
                ? const [
                    Color(0xFF070A18),
                    Color(0xFF0E1230),
                    Color(0xFF160B2E),
                  ]
                : const [
                    Color(0xFFF4F6FF),
                    Color(0xFFFDF7FF),
                    Color(0xFFF2FBFF),
                  ],
          ),
        ),
        child: CustomPaint(
          painter: _AuroraPainter(_controller, dark: dark),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _AuroraPainter extends CustomPainter {
  final Animation<double> t;
  final bool dark;

  _AuroraPainter(this.t, {required this.dark}) : super(repaint: t);

  @override
  void paint(Canvas canvas, Size size) {
    final orbs = dark
        ? const [
            (Color(0xFF5B5BFF), 0.55, 0.0),
            (Color(0xFFB04CFF), 0.50, 2.1),
            (Color(0xFF00D1C1), 0.42, 4.2),
            (Color(0xFFFF4D9D), 0.35, 1.0),
          ]
        : const [
            (Color(0xFF8C9EFF), 0.55, 0.0),
            (Color(0xFFFFAB91), 0.50, 2.1),
            (Color(0xFF80DEEA), 0.45, 4.2),
            (Color(0xFFE1BEE7), 0.40, 1.0),
          ];
    final phase = t.value * 2 * pi;
    final shortest = size.shortestSide;
    for (var i = 0; i < orbs.length; i++) {
      final (color, radiusFactor, offset) = orbs[i];
      final center = Offset(
        size.width * (0.5 + 0.42 * sin(phase + offset * (1 + i * 0.15))),
        size.height * (0.45 + 0.38 * cos(phase * (i.isEven ? 1 : -1) + offset)),
      );
      final radius = shortest * radiusFactor * (1 + 0.08 * sin(phase * 2 + i));
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: dark ? 0.45 : 0.55),
            color.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(_AuroraPainter old) => old.dark != dark;
}

/// Frosted-glass panel: blurred backdrop, translucent fill, hairline border.
class GlassPanel extends StatelessWidget {
  final Widget child;
  final bool dark;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double blur;

  const GlassPanel({
    super.key,
    required this.child,
    required this.dark,
    this.padding = const EdgeInsets.all(12),
    this.radius = 20,
    this.blur = 18,
  });

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return ClipRRect(
      borderRadius: r,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: r,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: dark
                  ? [
                      Colors.white.withValues(alpha: 0.10),
                      Colors.white.withValues(alpha: 0.04),
                    ]
                  : [
                      Colors.white.withValues(alpha: 0.75),
                      Colors.white.withValues(alpha: 0.45),
                    ],
            ),
            border: Border.all(
              color: dark
                  ? Colors.white.withValues(alpha: 0.14)
                  : Colors.white.withValues(alpha: 0.9),
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Squishes slightly while pressed and springs back on release.
class Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;

  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.pressedScale = 0.92,
  });

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (widget.onTap == null) return;
    setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _set(true),
      onTapCancel: () => _set(false),
      onTapUp: (_) => _set(false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? widget.pressedScale : 1,
        duration: Duration(milliseconds: _down ? 90 : 350),
        curve: _down ? Curves.easeOut : Curves.elasticOut,
        child: AnimatedOpacity(
          opacity: widget.onTap == null ? 0.45 : 1,
          duration: const Duration(milliseconds: 200),
          child: widget.child,
        ),
      ),
    );
  }
}

/// A number that counts up/down to its new value.
class AnimatedCount extends StatelessWidget {
  final int value;
  final String suffix;
  final TextStyle? style;

  const AnimatedCount({
    super.key,
    required this.value,
    this.suffix = '',
    this.style,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: value.toDouble()),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Text('${v.round()}$suffix', style: style),
    );
  }
}

/// Text painted with a gradient.
class GradientText extends StatelessWidget {
  final String text;
  final TextStyle style;
  final List<Color> colors;

  const GradientText(
    this.text, {
    super.key,
    required this.style,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) => LinearGradient(
        colors: colors,
      ).createShader(Rect.fromLTWH(0, 0, bounds.width, bounds.height)),
      child: Text(text, style: style),
    );
  }
}

/// Fade + slight zoom + upward slide between pages.
class SmoothPageTransitionsBuilder extends PageTransitionsBuilder {
  const SmoothPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    final outgoing = CurvedAnimation(
      parent: secondaryAnimation,
      curve: Curves.easeOutCubic,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, 0.04),
          end: Offset.zero,
        ).animate(curved),
        child: ScaleTransition(
          scale: Tween(begin: 0.96, end: 1.0).animate(curved),
          child: ScaleTransition(
            // The page underneath recedes a little.
            scale: Tween(begin: 1.0, end: 0.96).animate(outgoing),
            child: child,
          ),
        ),
      ),
    );
  }
}
