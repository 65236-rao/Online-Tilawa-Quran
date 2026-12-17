import 'package:flutter/material.dart';

import 'app_brand.dart';
import 'app_theme.dart';

class TilawaBrandMark extends StatelessWidget {
  final double size;
  final bool onDark;

  const TilawaBrandMark({super.key, this.size = 72, this.onDark = false});

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(
      painter: _TilawaMarkPainter(
        primary: onDark ? AppColors.gold : AppColors.emerald,
        secondary: onDark ? Colors.white : AppColors.gold,
      ),
    ),
  );
}

class TilawaLogo extends StatelessWidget {
  final double markSize;
  final bool onDark;
  final bool showTagline;
  final bool horizontal;

  const TilawaLogo({
    super.key,
    this.markSize = 64,
    this.onDark = false,
    this.showTagline = false,
    this.horizontal = false,
  });

  @override
  Widget build(BuildContext context) {
    final titleColor = onDark ? AppColors.goldSoft : AppColors.emerald;
    final subtitleColor = onDark ? Colors.white70 : AppColors.muted;
    final identity = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: horizontal
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        Text(
          AppBrand.name,
          style: TextStyle(
            color: titleColor,
            fontSize: markSize * 0.30,
            fontWeight: FontWeight.w800,
            letterSpacing: markSize * 0.025,
          ),
        ),
        if (showTagline) ...[
          const SizedBox(height: 4),
          Text(
            AppBrand.tagline,
            style: TextStyle(
              color: subtitleColor,
              fontSize: markSize * 0.13,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ],
    );

    if (horizontal) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TilawaBrandMark(size: markSize, onDark: onDark),
          SizedBox(width: markSize * 0.2),
          identity,
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TilawaBrandMark(size: markSize, onDark: onDark),
        SizedBox(height: markSize * 0.12),
        identity,
      ],
    );
  }
}

class _TilawaMarkPainter extends CustomPainter {
  final Color primary;
  final Color secondary;

  const _TilawaMarkPainter({required this.primary, required this.secondary});

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide;
    final outline = Paint()
      ..color = primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = scale * 0.045
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    final detail = Paint()
      ..color = secondary
      ..style = PaintingStyle.stroke
      ..strokeWidth = scale * 0.038
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    final frame = Path()
      ..moveTo(size.width * 0.5, size.height * 0.08)
      ..quadraticBezierTo(
        size.width * 0.79,
        size.height * 0.19,
        size.width * 0.79,
        size.height * 0.42,
      )
      ..lineTo(size.width * 0.79, size.height * 0.79)
      ..lineTo(size.width * 0.21, size.height * 0.79)
      ..lineTo(size.width * 0.21, size.height * 0.42)
      ..quadraticBezierTo(
        size.width * 0.21,
        size.height * 0.19,
        size.width * 0.5,
        size.height * 0.08,
      );
    canvas.drawPath(frame, outline);

    final pages = Path()
      ..moveTo(size.width * 0.5, size.height * 0.43)
      ..cubicTo(
        size.width * 0.43,
        size.height * 0.39,
        size.width * 0.34,
        size.height * 0.34,
        size.width * 0.29,
        size.height * 0.35,
      )
      ..lineTo(size.width * 0.29, size.height * 0.62)
      ..cubicTo(
        size.width * 0.37,
        size.height * 0.59,
        size.width * 0.44,
        size.height * 0.63,
        size.width * 0.5,
        size.height * 0.69,
      )
      ..cubicTo(
        size.width * 0.56,
        size.height * 0.63,
        size.width * 0.63,
        size.height * 0.59,
        size.width * 0.71,
        size.height * 0.62,
      )
      ..lineTo(size.width * 0.71, size.height * 0.35)
      ..cubicTo(
        size.width * 0.66,
        size.height * 0.34,
        size.width * 0.57,
        size.height * 0.39,
        size.width * 0.5,
        size.height * 0.43,
      );
    canvas.drawPath(pages, detail);

    canvas.drawLine(
      Offset(size.width * 0.5, size.height * 0.43),
      Offset(size.width * 0.5, size.height * 0.69),
      outline,
    );
    canvas.drawLine(
      Offset(size.width * 0.34, size.height * 0.42),
      Offset(size.width * 0.43, size.height * 0.46),
      detail,
    );
    canvas.drawLine(
      Offset(size.width * 0.66, size.height * 0.42),
      Offset(size.width * 0.57, size.height * 0.46),
      detail,
    );
    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.25),
      scale * 0.032,
      Paint()..color = secondary,
    );
  }

  @override
  bool shouldRepaint(covariant _TilawaMarkPainter oldDelegate) =>
      primary != oldDelegate.primary || secondary != oldDelegate.secondary;
}
