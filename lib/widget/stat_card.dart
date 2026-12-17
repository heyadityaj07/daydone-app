import 'dart:math' as math;

import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:flutter/material.dart';

/// Which figure a tile shows; picks its artwork and colours.
enum StatArt {
  completed(Color(0xFF4ADE80), Color(0xFF15803D)),
  invoiced(Color(0xFF60A5FA), Color(0xFF1D4ED8)),
  sent(Color(0xFFC084FC), Color(0xFF7E22CE)),
  accepted(Color(0xFFFCD34D), Color(0xFFD97706));

  const StatArt(this.light, this.deep);
  final Color light;
  final Color deep;
}

/// One of the Home screen's figures.
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.title,
    required this.value,
    required this.art,
    this.loading = false,
    this.failed = false,
  });

  final String title;
  final String value;
  final StatArt art;
  final bool loading;
  final bool failed;

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final dark = theme.isDarkMode;
    final base = dark ? darkblack : Colors.white;
    const radius = BorderRadius.all(Radius.circular(22));

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(
              art.deep.withValues(alpha: dark ? 0.24 : 0.10),
              base,
            ),
            base,
          ],
        ),
        border: Border.all(
          color: art.light.withValues(alpha: dark ? 0.22 : 0.28),
        ),
        boxShadow: [
          if (!dark)
            BoxShadow(
              color: art.deep.withValues(alpha: 0.08),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The artwork gives up height first, so text is never clipped.
          Expanded(
            child: ExcludeSemantics(
              child: Align(
                alignment: Alignment.topLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: RepaintBoundary(
                    child: CustomPaint(
                      size: const Size.square(48),
                      painter: _StatArtPainter(art),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              title,
              maxLines: 1,
              style: TextStyle(
                color: dark ? Colors.white70 : Colors.black54,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(height: 2),
          if (loading)
            _PulsingPlaceholder(color: dark ? Colors.white24 : Colors.black12)
          else
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                failed ? '—' : value,
                maxLines: 1,
                style: TextStyle(
                  color: theme.titleColor,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A raised coloured tile carrying a white object, drawn on a 48 x 48 grid.
class _StatArtPainter extends CustomPainter {
  const _StatArtPainter(this.art);

  final StatArt art;

  static const _white = Color(0xFFFFFFFF);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 48, size.height / 48);

    RRect tile(double dy) => RRect.fromRectAndRadius(
      Rect.fromLTWH(2, 1 + dy, 44, 42),
      const Radius.circular(13),
    );
    final face = tile(0).outerRect;
    // The slab underneath gives the tile its thickness.
    canvas.drawRRect(
      tile(4),
      Paint()..color = Color.lerp(art.deep, Colors.black, 0.3)!,
    );
    canvas.drawRRect(
      tile(0),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [art.light, art.deep],
        ).createShader(face),
    );
    // Gloss across the top.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(5, 3, 38, 17),
        const Radius.circular(10),
      ),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _white.withValues(alpha: 0.38),
            _white.withValues(alpha: 0),
          ],
        ).createShader(const Rect.fromLTWH(5, 3, 38, 17)),
    );

    switch (art) {
      case StatArt.completed:
        _completed(canvas);
      case StatArt.invoiced:
        _invoiced(canvas);
      case StatArt.sent:
        _sent(canvas);
      case StatArt.accepted:
        _accepted(canvas);
    }
  }

  /// Draws [path] in white with a soft offset shadow beneath it.
  void _raised(Canvas canvas, Path path, [Color color = _white]) {
    canvas.drawPath(
      path.shift(const Offset(1.2, 2)),
      Paint()..color = Colors.black.withValues(alpha: 0.2),
    );
    canvas.drawPath(path, Paint()..color = color);
  }

  Paint _ink(double width, [Color? color]) => Paint()
    ..color = color ?? art.deep
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  Path _circle(double x, double y, double r) =>
      Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: r));

  void _completed(Canvas canvas) {
    _raised(canvas, _circle(24, 22, 13));
    canvas.drawPath(
      Path()
        ..moveTo(18, 22)
        ..lineTo(22.5, 26.5)
        ..lineTo(30.5, 17.5),
      _ink(3.6),
    );
  }

  void _invoiced(Canvas canvas) {
    final sheet = Path()
      ..moveTo(14, 9)
      ..lineTo(31, 9)
      ..lineTo(31, 34)
      ..lineTo(28, 31.5)
      ..lineTo(25, 34)
      ..lineTo(22.5, 31.5)
      ..lineTo(20, 34)
      ..lineTo(17, 31.5)
      ..lineTo(14, 34)
      ..close();
    _raised(canvas, sheet);
    for (final line in [(15.0, 27.0), (20.0, 27.0), (25.0, 23.0)]) {
      canvas.drawLine(
        Offset(18, line.$1),
        Offset(line.$2, line.$1),
        _ink(2.2),
      );
    }
    // A gold pound coin leaning on the invoice.
    _raised(canvas, _circle(32, 29, 9), const Color(0xFFFBBF24));
    canvas.drawCircle(const Offset(32, 29), 6.6, _ink(1.2, _white));
    final pound = TextPainter(
      text: const TextSpan(
        text: '£',
        style: TextStyle(
          color: _white,
          fontSize: 11,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    pound.paint(canvas, Offset(32 - pound.width / 2, 29 - pound.height / 2));
    pound.dispose();
  }

  void _sent(Canvas canvas) {
    _raised(
      canvas,
      Path()
        ..moveTo(10, 21)
        ..lineTo(38, 9)
        ..lineTo(29, 36)
        ..lineTo(22.5, 27)
        ..close(),
    );
    // The far wing, shaded to read as folded paper.
    canvas.drawPath(
      Path()
        ..moveTo(38, 9)
        ..lineTo(22.5, 27)
        ..lineTo(22, 35)
        ..lineTo(26, 31.5)
        ..close(),
      Paint()..color = const Color(0xFFE4CCFF),
    );
    canvas.drawLine(
      const Offset(9, 31),
      const Offset(15, 28),
      _ink(2, _white),
    );
    canvas.drawLine(
      const Offset(12, 36),
      const Offset(16, 34),
      _ink(2, _white),
    );
  }

  void _accepted(Canvas canvas) {
    // Ribbon tails behind a scalloped seal.
    for (final side in [-1.0, 1.0]) {
      _raised(
        canvas,
        Path()
          ..moveTo(24 + side * 2, 25)
          ..lineTo(24 + side * 10, 25)
          ..lineTo(24 + side * 12, 38)
          ..lineTo(24 + side * 8, 35.5)
          ..lineTo(24 + side * 4, 38)
          ..close(),
        const Color(0xFFFFF1C2),
      );
    }
    final seal = Path();
    for (var i = 0; i < 24; i++) {
      final r = i.isEven ? 13.5 : 11.5;
      final a = i * math.pi / 12;
      final p = Offset(24 + r * math.cos(a), 20 + r * math.sin(a));
      i == 0 ? seal.moveTo(p.dx, p.dy) : seal.lineTo(p.dx, p.dy);
    }
    _raised(canvas, seal..close());
    canvas.drawPath(
      Path()
        ..moveTo(19, 20)
        ..lineTo(22.8, 23.8)
        ..lineTo(29.5, 16.5),
      _ink(3.2),
    );
  }

  @override
  bool shouldRepaint(_StatArtPainter old) => old.art != art;
}

/// A softly pulsing bar shown while a value is still being fetched.
class _PulsingPlaceholder extends StatefulWidget {
  const _PulsingPlaceholder({required this.color});

  final Color color;

  @override
  State<_PulsingPlaceholder> createState() => _PulsingPlaceholderState();
}

class _PulsingPlaceholderState extends State<_PulsingPlaceholder>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.45, end: 1).animate(_controller),
      child: Container(
        height: 26,
        width: 72,
        decoration: BoxDecoration(
          color: widget.color,
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }
}
