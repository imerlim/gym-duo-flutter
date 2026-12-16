import 'dart:math' as math;

import 'package:flutter/material.dart';

class MuscleAnatomyIcon extends StatelessWidget {
  const MuscleAnatomyIcon({
    super.key,
    required this.muscle,
    required this.highlightColor,
    this.selected = false,
    this.size = 48,
  });

  final String muscle;
  final Color highlightColor;
  final bool selected;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _MuscleAnatomyPainter(
          muscle: muscle,
          highlightColor: highlightColor,
          selected: selected,
        ),
      ),
    );
  }
}

class _MuscleAnatomyPainter extends CustomPainter {
  const _MuscleAnatomyPainter({
    required this.muscle,
    required this.highlightColor,
    required this.selected,
  });

  final String muscle;
  final Color highlightColor;
  final bool selected;

  static const Set<String> _lowerMuscles = <String>{
    'Pernas',
    'Glúteos',
    'Adutor/Abdutor',
    'Panturrilhas',
  };

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 64, size.height / 64);

    final silhouetteFill = Paint()
      ..color = const Color(0xFF27272A)
      ..style = PaintingStyle.fill;

    final silhouetteStroke = Paint()
      ..color = const Color(0xCC52525B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeJoin = StrokeJoin.round;

    final highlightPaint = Paint()
      ..color = highlightColor.withValues(alpha: selected ? 1.0 : 0.85)
      ..style = PaintingStyle.fill;

    if (!_lowerMuscles.contains(muscle)) {
      _drawUpperBody(
        canvas,
        silhouetteFill,
        silhouetteStroke,
        highlightPaint,
      );
    } else {
      _drawLowerBody(
        canvas,
        silhouetteFill,
        silhouetteStroke,
        highlightPaint,
      );
    }

    canvas.restore();
  }

  void _drawUpperBody(
    Canvas canvas,
    Paint silhouetteFill,
    Paint silhouetteStroke,
    Paint highlightPaint,
  ) {
    final headPaint = Paint()
      ..color = const Color(0xB33F3F46)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(const Offset(32, 10), 5.5, headPaint);

    final torso = Path()
      ..moveTo(21, 18)
      ..cubicTo(21, 16, 43, 16, 43, 18)
      ..lineTo(46, 25)
      ..lineTo(52, 44)
      ..lineTo(47, 45)
      ..lineTo(42, 29)
      ..lineTo(40, 54)
      ..lineTo(24, 54)
      ..lineTo(22, 29)
      ..lineTo(17, 45)
      ..lineTo(12, 44)
      ..lineTo(18, 25)
      ..close();

    canvas.drawPath(torso, silhouetteFill);
    canvas.drawPath(torso, silhouetteStroke);

    switch (muscle) {
      case 'Peito':
        final left = Path()
          ..moveTo(23, 20)
          ..quadraticBezierTo(27.5, 19, 31.5, 21)
          ..lineTo(31.5, 29)
          ..quadraticBezierTo(26, 30, 22.5, 26.5)
          ..close();
        final right = Path()
          ..moveTo(41, 20)
          ..quadraticBezierTo(36.5, 19, 32.5, 21)
          ..lineTo(32.5, 29)
          ..quadraticBezierTo(38, 30, 41.5, 26.5)
          ..close();
        canvas.drawPath(left, highlightPaint);
        canvas.drawPath(right, highlightPaint);
      case 'Ombros':
        _drawRotatedOval(canvas, 19.5, 21, 4.2, 3.8, -18, highlightPaint);
        _drawRotatedOval(canvas, 44.5, 21, 4.2, 3.8, 18, highlightPaint);
      case 'Bíceps':
        _drawRotatedOval(canvas, 17.5, 30.5, 2.6, 5.2, 14, highlightPaint);
        _drawRotatedOval(canvas, 46.5, 30.5, 2.6, 5.2, -14, highlightPaint);
      case 'Tríceps':
        final left = Path()
          ..moveTo(16, 25)
          ..lineTo(20, 26)
          ..lineTo(18, 36)
          ..lineTo(14.5, 34.5)
          ..close();
        final right = Path()
          ..moveTo(48, 25)
          ..lineTo(44, 26)
          ..lineTo(46, 36)
          ..lineTo(49.5, 34.5)
          ..close();
        canvas.drawPath(left, highlightPaint);
        canvas.drawPath(right, highlightPaint);
      case 'Antebraço':
        final left = Path()
          ..moveTo(14.5, 35.5)
          ..lineTo(18.2, 36.5)
          ..lineTo(16, 45)
          ..lineTo(12.5, 44)
          ..close();
        final right = Path()
          ..moveTo(49.5, 35.5)
          ..lineTo(45.8, 36.5)
          ..lineTo(48, 45)
          ..lineTo(51.5, 44)
          ..close();
        canvas.drawPath(left, highlightPaint);
        canvas.drawPath(right, highlightPaint);
      case 'Abdômen':
        const rects = <Rect>[
          Rect.fromLTWH(26.5, 30, 4.8, 4.5),
          Rect.fromLTWH(32.7, 30, 4.8, 4.5),
          Rect.fromLTWH(26.5, 35.8, 4.8, 4.5),
          Rect.fromLTWH(32.7, 35.8, 4.8, 4.5),
          Rect.fromLTWH(27, 41.6, 4.3, 5),
          Rect.fromLTWH(32.7, 41.6, 4.3, 5),
        ];
        for (final rect in rects) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(1.2)),
            highlightPaint,
          );
        }
      case 'Costas':
        final back = Path()
          ..moveTo(23, 19)
          ..lineTo(32, 23)
          ..lineTo(41, 19)
          ..lineTo(40, 34)
          ..lineTo(32, 39)
          ..lineTo(24, 34)
          ..close();
        canvas.drawPath(back, highlightPaint);
    }
  }

  void _drawLowerBody(
    Canvas canvas,
    Paint silhouetteFill,
    Paint silhouetteStroke,
    Paint highlightPaint,
  ) {
    final legs = Path()
      ..moveTo(20, 8)
      ..lineTo(44, 8)
      ..lineTo(46, 21)
      ..lineTo(42, 38)
      ..lineTo(41, 57)
      ..lineTo(35, 57)
      ..lineTo(33.5, 38)
      ..lineTo(32, 24)
      ..lineTo(30.5, 38)
      ..lineTo(29, 57)
      ..lineTo(23, 57)
      ..lineTo(22, 38)
      ..lineTo(18, 21)
      ..close();

    canvas.drawPath(legs, silhouetteFill);
    canvas.drawPath(legs, silhouetteStroke);

    switch (muscle) {
      case 'Pernas':
        final left = Path()
          ..moveTo(20.5, 18)
          ..lineTo(29.5, 19)
          ..lineTo(29, 36)
          ..lineTo(22.5, 36)
          ..close();
        final right = Path()
          ..moveTo(43.5, 18)
          ..lineTo(34.5, 19)
          ..lineTo(35, 36)
          ..lineTo(41.5, 36)
          ..close();
        canvas.drawPath(left, highlightPaint);
        canvas.drawPath(right, highlightPaint);
      case 'Glúteos':
        final left = Path()
          ..moveTo(20, 11)
          ..quadraticBezierTo(26, 10, 31.5, 13)
          ..lineTo(31.5, 23)
          ..quadraticBezierTo(24, 24.5, 19.5, 19)
          ..close();
        final right = Path()
          ..moveTo(44, 11)
          ..quadraticBezierTo(38, 10, 32.5, 13)
          ..lineTo(32.5, 23)
          ..quadraticBezierTo(40, 24.5, 44.5, 19)
          ..close();
        canvas.drawPath(left, highlightPaint);
        canvas.drawPath(right, highlightPaint);
      case 'Adutor/Abdutor':
        final innerLeft = Path()
          ..moveTo(26.5, 18)
          ..lineTo(31, 19)
          ..lineTo(29.5, 32)
          ..lineTo(26, 30)
          ..close();
        final innerRight = Path()
          ..moveTo(37.5, 18)
          ..lineTo(33, 19)
          ..lineTo(34.5, 32)
          ..lineTo(38, 30)
          ..close();
        final outerLeft = Path()
          ..moveTo(18.5, 17)
          ..lineTo(21.5, 18)
          ..lineTo(22, 28)
          ..lineTo(19, 26)
          ..close();
        final outerRight = Path()
          ..moveTo(45.5, 17)
          ..lineTo(42.5, 18)
          ..lineTo(42, 28)
          ..lineTo(45, 26)
          ..close();
        canvas.drawPath(innerLeft, highlightPaint);
        canvas.drawPath(innerRight, highlightPaint);
        canvas.drawPath(outerLeft, highlightPaint);
        canvas.drawPath(outerRight, highlightPaint);
      case 'Panturrilhas':
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(26, 46), width: 6.8, height: 14),
          highlightPaint,
        );
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(38, 46), width: 6.8, height: 14),
          highlightPaint,
        );
    }
  }

  void _drawRotatedOval(
    Canvas canvas,
    double cx,
    double cy,
    double rx,
    double ry,
    double degrees,
    Paint paint,
  ) {
    canvas.save();
    canvas.translate(cx, cy);
    canvas.rotate(degrees * math.pi / 180);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2),
      paint,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MuscleAnatomyPainter oldDelegate) {
    return oldDelegate.muscle != muscle ||
        oldDelegate.highlightColor != highlightColor ||
        oldDelegate.selected != selected;
  }
}
