import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/reva_theme.dart';

/// The blue hero that opens the Discovery, Healing and Community pages on
/// the website: a navy-to-blue gradient, a pill badge, a two-tone title,
/// a short intro, slowly rising bubbles and a curved edge into the page.
class PageHero extends StatelessWidget {
  const PageHero({
    super.key,
    required this.badge,
    required this.title,
    required this.accent,
    required this.intro,
    this.action,
  });

  final String badge;
  final String title;
  final String accent;
  final String intro;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(-0.35, -1),
              end: Alignment(0.35, 1),
              stops: [0, 0.55, 1],
              colors: [RevaTheme.navy, RevaTheme.heroMid, RevaTheme.heroEnd],
            ),
          ),
          padding: const EdgeInsets.fromLTRB(28, 38, 28, 96),
          child: Column(
            children: [
              _Badge(label: badge),
              const SizedBox(height: 22),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 38,
                  fontWeight: FontWeight.w900,
                  height: 1.08,
                ),
              ),
              Text(
                accent,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: RevaTheme.snow,
                  fontSize: 38,
                  fontWeight: FontWeight.w900,
                  height: 1.08,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                intro,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xBFFFFFFF),
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  height: 1.75,
                ),
              ),
              if (action != null) ...[
                const SizedBox(height: 28),
                action!,
              ],
            ],
          ),
        ),
        const Positioned.fill(child: IgnorePointer(child: _Bubbles())),
        const Positioned(
          left: 0,
          right: 0,
          bottom: -1,
          height: 56,
          child: CustomPaint(painter: _WavePainter()),
        ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0x26B2E0F4),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: const Color(0x4DB2E0F4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(color: RevaTheme.snow, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              color: RevaTheme.snow,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 2,
            ),
          ),
        ],
      ),
    );
  }
}

/// Fills the bottom of the hero with the page colour in a soft curve,
/// like the website's ellipse clip.
class _WavePainter extends CustomPainter {
  const _WavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = RevaTheme.background;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.4, size.height),
        width: size.width * 2.2,
        height: size.height * 2,
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _BubbleSpec {
  const _BubbleSpec(this.left, this.bottom, this.size, this.seconds, this.phase);

  final double left; // fraction of width
  final double bottom; // fraction of height
  final double size;
  final double seconds;
  final double phase;
}

/// Faint rings that drift upwards, like the website's water bubbles.
class _Bubbles extends StatefulWidget {
  const _Bubbles();

  @override
  State<_Bubbles> createState() => _BubblesState();
}

class _BubblesState extends State<_Bubbles> with SingleTickerProviderStateMixin {
  static const _specs = [
    _BubbleSpec(0.10, 0.20, 60, 8, 0.00),
    _BubbleSpec(0.22, 0.30, 30, 6, 0.33),
    _BubbleSpec(0.70, 0.15, 45, 9, 0.55),
    _BubbleSpec(0.50, 0.28, 20, 7, 0.15),
    _BubbleSpec(0.86, 0.35, 55, 10, 0.80),
  ];

  // Longest common multiple of the bubble periods (6, 7, 8, 9 and 10 s), so
  // every bubble is back at its start when the loop restarts, with no jump.
  static const _loopSeconds = 2520;

  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: _loopSeconds))..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        return AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final seconds = _controller.value * _loopSeconds;
            return Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                for (final b in _specs)
                  _bubble(b, w, h, ((seconds / b.seconds) + b.phase) % 1.0),
              ],
            );
          },
        );
      },
    );
  }

  Widget _bubble(_BubbleSpec b, double w, double h, double p) {
    final opacity = math.sin(p * math.pi) * 0.4;
    final scale = 0.8 + 0.5 * p;
    return Positioned(
      left: w * b.left,
      bottom: h * b.bottom + 150 * p,
      child: Opacity(
        opacity: opacity,
        child: Transform.scale(
          scale: scale,
          child: Container(
            width: b.size,
            height: b.size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0x40B2E0F4)),
            ),
          ),
        ),
      ),
    );
  }
}
