import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'brand_mark.dart';

/// Mosque skyline (dome, side domes, two minarets) filling its box.
class MosquePainter extends CustomPainter {
  final Color color;
  const MosquePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final p = Paint()..color = color;
    final base = h * 0.74;

    // main building
    canvas.drawRect(Rect.fromLTRB(w * 0.22, base, w * 0.78, h), p);
    // central dome + spire
    canvas.drawArc(
      Rect.fromLTRB(w * 0.31, base - h * 0.36, w * 0.69, base + h * 0.36),
      math.pi,
      math.pi,
      true,
      p,
    );
    canvas.drawRect(
      Rect.fromLTRB(w * 0.495, h * 0.10, w * 0.505, base - h * 0.30),
      p,
    );
    canvas.drawCircle(Offset(w * 0.5, h * 0.09), w * 0.014, p);
    // side domes
    for (final cx in [0.19, 0.81]) {
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(w * cx, base + h * 0.02),
          width: w * 0.16,
          height: h * 0.32,
        ),
        math.pi,
        math.pi,
        true,
        p,
      );
    }
    // minarets
    for (final x in [0.07, 0.93]) {
      final left = w * (x - 0.022), right = w * (x + 0.022);
      canvas.drawRect(Rect.fromLTRB(left, h * 0.30, right, h), p);
      final tip = Path()
        ..moveTo(left - w * 0.008, h * 0.30)
        ..lineTo(w * x, h * 0.12)
        ..lineTo(right + w * 0.008, h * 0.30)
        ..close();
      canvas.drawPath(tip, p);
    }
  }

  @override
  bool shouldRepaint(covariant MosquePainter old) => old.color != color;
}

/// A crescent moon.
class CrescentPainter extends CustomPainter {
  final Color color;
  const CrescentPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2;
    final c = Offset(size.width / 2, size.height / 2);
    final outer = Path()..addOval(Rect.fromCircle(center: c, radius: r));
    final cut = Path()
      ..addOval(
        Rect.fromCircle(
          center: c.translate(r * 0.42, -r * 0.12),
          radius: r * 0.82,
        ),
      );
    canvas.drawPath(
      Path.combine(PathOperation.difference, outer, cut),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant CrescentPainter old) => old.color != color;
}

/// One gold geometric corner (top-left); use [CornerOrnaments] for all four.
class _CornerPainter extends CustomPainter {
  final Color color;
  const _CornerPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    for (final f in [0.35, 0.55, 0.75, 0.95]) {
      canvas.drawArc(
        Rect.fromLTWH(-s * f, -s * f, s * f * 2, s * f * 2),
        0,
        math.pi / 2,
        false,
        line,
      );
    }
    // small 8-point star in the corner
    final star = _starPath(Offset(s * 0.30, s * 0.30), s * 0.10, s * 0.06, 8);
    canvas.drawPath(star, Paint()..color = color);
    canvas.drawLine(Offset(s * 0.10, 0), Offset(s * 0.10, s * 0.10), line);
    canvas.drawLine(Offset(0, s * 0.10), Offset(s * 0.10, s * 0.10), line);
  }

  @override
  bool shouldRepaint(covariant _CornerPainter old) => old.color != color;
}

Path _starPath(Offset c, double outer, double inner, int points) {
  final path = Path();
  for (var i = 0; i < points * 2; i++) {
    final r = i.isEven ? outer : inner;
    final a = -math.pi / 2 + i * math.pi / points;
    final pt = Offset(c.dx + r * math.cos(a), c.dy + r * math.sin(a));
    i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
  }
  return path..close();
}

/// Gold corner ornaments in all four corners of the parent [Stack].
class CornerOrnaments extends StatelessWidget {
  final double size;
  final Color color;
  const CornerOrnaments({
    super.key,
    this.size = 120,
    this.color = AppColors.gold,
  });

  Widget _corner(double sx, double sy) => Transform(
    alignment: Alignment.center,
    transform: Matrix4.diagonal3Values(sx, sy, 1),
    child: CustomPaint(size: Size(size, size), painter: _CornerPainter(color)),
  );

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: [
          Positioned(left: 10, top: 10, child: _corner(1, 1)),
          Positioned(right: 10, top: 10, child: _corner(-1, 1)),
          Positioned(left: 10, bottom: 10, child: _corner(1, -1)),
          Positioned(right: 10, bottom: 10, child: _corner(-1, -1)),
        ],
      ),
    );
  }
}

/// Emerald 8-point star with a gold outline and a number: surah badges.
class StarBadge extends StatelessWidget {
  final String label;
  final double size;
  final Color fill;
  final Color stroke;
  final Color textColor;

  const StarBadge({
    super.key,
    required this.label,
    this.size = 42,
    this.fill = AppColors.emerald,
    this.stroke = AppColors.gold,
    this.textColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _StarBadgePainter(fill, stroke),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: textColor,
              fontWeight: FontWeight.w700,
              fontSize: size * (label.length > 2 ? 0.28 : 0.34),
            ),
          ),
        ),
      ),
    );
  }
}

class _StarBadgePainter extends CustomPainter {
  final Color fill, stroke;
  const _StarBadgePainter(this.fill, this.stroke);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide / 2;
    final path = _starPath(c, r, r * 0.80, 8);
    canvas.drawPath(path, Paint()..color = fill);
    canvas.drawPath(
      path,
      Paint()
        ..color = stroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  @override
  bool shouldRepaint(covariant _StarBadgePainter old) =>
      old.fill != fill || old.stroke != stroke;
}

/// Pointed gold arch with the crescent and app name: Splash/Login logo.
class ArchLogo extends StatelessWidget {
  final double width;
  final bool showTagline;
  const ArchLogo({super.key, this.width = 220, this.showTagline = false});

  @override
  Widget build(BuildContext context) {
    return TilawaLogo(
      markSize: width * 0.56,
      onDark: true,
      showTagline: showTagline,
    );
  }
}

/// Illuminated open Quran on a stand (Welcome screen).
class OpenQuranPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final center = Offset(w / 2, h * 0.5);

    // soft golden glow
    canvas.drawCircle(
      center,
      w * 0.48,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.gold.withValues(alpha: 0.45),
            AppColors.gold.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: w * 0.48)),
    );

    // stand (rehal)
    final stand = Paint()
      ..color = const Color(0xFF8A6A2F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(w * 0.30, h * 0.96),
      Offset(w * 0.70, h * 0.78),
      stand,
    );
    canvas.drawLine(
      Offset(w * 0.70, h * 0.96),
      Offset(w * 0.30, h * 0.78),
      stand,
    );

    Path page(double sx) => Path()
      ..moveTo(w * 0.5, h * 0.34)
      ..quadraticBezierTo(
        w * (0.5 + sx * 0.25),
        h * 0.22,
        w * (0.5 + sx * 0.46),
        h * 0.28,
      )
      ..lineTo(w * (0.5 + sx * 0.46), h * 0.74)
      ..quadraticBezierTo(w * (0.5 + sx * 0.25), h * 0.68, w * 0.5, h * 0.80)
      ..close();

    final fill = Paint()..color = AppColors.ivoryLight;
    final edge = Paint()
      ..color = AppColors.gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;
    for (final sx in [-1.0, 1.0]) {
      canvas.drawPath(page(sx), fill);
      canvas.drawPath(page(sx), edge);
      // text lines
      final lines = Paint()
        ..color = AppColors.emerald.withValues(alpha: 0.45)
        ..strokeWidth = 1.6;
      for (var i = 0; i < 6; i++) {
        final y = h * (0.40 + i * 0.05);
        canvas.drawLine(
          Offset(w * (0.5 + sx * 0.08), y),
          Offset(w * (0.5 + sx * 0.38), y - h * 0.01),
          lines,
        );
      }
    }
    // spine
    canvas.drawLine(
      Offset(w * 0.5, h * 0.34),
      Offset(w * 0.5, h * 0.80),
      Paint()
        ..color = AppColors.gold
        ..strokeWidth = 2.4,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
