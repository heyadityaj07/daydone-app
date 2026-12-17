import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// The Home screen's summary of today's work.
class TodayBanner extends StatelessWidget {
  const TodayBanner({
    super.key,
    required this.jobs,
    required this.revenue,
    this.date,
  });

  final int jobs;

  /// Already formatted, e.g. "£0.00".
  final String revenue;
  final DateTime? date;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(28));
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2F6BF0), Color(0xFF5B55E0), Color(0xFFA37CFF)],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4C8DF5).withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: CustomPaint(
          painter: const _WavePainter(),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 10, 18),
            child: LayoutBuilder(
              builder: (context, box) {
                // Large text or a narrow phone needs the artwork's space.
                final art =
                    box.maxWidth / MediaQuery.textScalerOf(context).scale(1) >=
                    235;
                return Row(
                  children: [
                    Expanded(child: _details()),
                    if (art)
                      const ExcludeSemantics(
                        child: RepaintBoundary(
                          child: CustomPaint(
                            size: Size(88, 104),
                            painter: _ClipboardPainter(),
                          ),
                        ),
                      )
                    else
                      const SizedBox(width: 8),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _details() => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.calendar_today_rounded,
              color: Colors.white,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _fit(
              Text.rich(
                TextSpan(
                  text: 'Today',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                  children: [
                    TextSpan(
                      text:
                          '  •  ${DateFormat('EEE, d MMM y').format(date ?? DateTime.now())}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w400,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
                maxLines: 1,
                style: const TextStyle(color: Colors.white, fontSize: 16),
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      IntrinsicHeight(
        child: Row(
          children: [
            Expanded(flex: 4, child: _stat('$jobs', 'Jobs Scheduled')),
            Container(
              width: 1,
              margin: const EdgeInsets.symmetric(horizontal: 12),
              color: Colors.white24,
            ),
            Expanded(flex: 5, child: _stat(revenue, 'Expected Revenue')),
          ],
        ),
      ),
    ],
  );

  Widget _stat(String value, String label) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _fit(
        Text(
          value,
          maxLines: 1,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 30,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      _fit(
        Text(
          label,
          maxLines: 1,
          style: const TextStyle(color: Colors.white70, fontSize: 13),
        ),
      ),
    ],
  );

  // Shrinks rather than wraps, so long amounts stay on one line.
  Widget _fit(Widget child) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: child,
  );
}

/// Soft waves along the bottom right corner.
class _WavePainter extends CustomPainter {
  const _WavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.08);
    for (final lift in [0.0, 14.0]) {
      canvas.drawPath(
        Path()
          ..moveTo(w * 0.55 + lift * 3, h)
          ..cubicTo(
            w * 0.7,
            h * 0.62 + lift,
            w * 0.82,
            h * 0.95,
            w,
            h * 0.55 + lift,
          )
          ..lineTo(w, h)
          ..close(),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_WavePainter old) => false;
}

/// A tilted clipboard with depth, drawn so it stays sharp at any density.
class _ClipboardPainter extends CustomPainter {
  const _ClipboardPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 88, size.height / 104);

    // Sparks
    final spark = Paint()
      ..color = Colors.white
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(5, 33), const Offset(13, 37), spark);
    canvas.drawLine(const Offset(11, 19), const Offset(18, 26), spark);
    canvas.drawLine(const Offset(24, 9), const Offset(26, 18), spark);

    canvas.translate(50, 60);
    canvas.rotate(7 * math.pi / 180);

    RRect board(double dx, double dy) => RRect.fromRectAndRadius(
      Rect.fromLTWH(-27 + dx, -34 + dy, 54, 72),
      const Radius.circular(9),
    );
    canvas.drawRRect(
      board(3, 7),
      Paint()
        ..color = const Color(0x552A1A80)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    // The darker slab behind the sheet gives it thickness.
    canvas.drawRRect(board(4, 3), Paint()..color = const Color(0xFF9C8CF0));
    canvas.drawRRect(
      board(0, 0),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFFFFF), Color(0xFFD9D2FF)],
        ).createShader(board(0, 0).outerRect),
    );

    // Clip
    final clip = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFF1EDFF), Color(0xFFAB9BF5)],
      ).createShader(const Rect.fromLTWH(-16, -46, 32, 18));
    canvas.drawCircle(const Offset(0, -38), 8, clip);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-15, -38, 30, 11),
        const Radius.circular(4),
      ),
      clip,
    );
    canvas.drawCircle(
      const Offset(0, -39),
      2.6,
      Paint()..color = const Color(0xFF6B58D6),
    );

    // Ticks and lines
    final ink = Paint()
      ..color = const Color(0xFF7259E6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final y in [-8.0, 14.0]) {
      canvas.drawPath(
        Path()
          ..moveTo(-18, y)
          ..lineTo(-13, y + 5)
          ..lineTo(-4, y - 5),
        ink,
      );
      canvas.drawLine(Offset(4, y + 2), Offset(18, y + 2), ink);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ClipboardPainter old) => false;
}
