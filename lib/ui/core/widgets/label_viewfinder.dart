import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// A static ingredient label, distinct from the live camera preview.
class LabelViewfinder extends StatelessWidget {
  const LabelViewfinder({super.key});

  @override
  Widget build(BuildContext context) => const ExcludeSemantics(
    child: SizedBox(
      height: 146,
      width: double.infinity,
      child: CustomPaint(painter: _LabelPainter()),
    ),
  );
}

class _LabelPainter extends CustomPainter {
  const _LabelPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final scale = (size.width / 250).clamp(0.0, 1.0).toDouble();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale);
    final pen = Paint()..strokeCap = StrokeCap.round;
    const ink = AppTheme.viewfinder;
    const mint = AppTheme.scanMint;
    pen.color = const Color(0xff365645);
    for (var x = -7; x <= 7; x++) {
      for (var y = -3; y <= 3; y++) {
        canvas.drawCircle(Offset(x * 18.0, y * 18.0), 0.9, pen);
      }
    }

    // Folded side and printed face of a carton, in pack-label proportions.
    canvas.save();
    canvas.rotate(-0.11);
    canvas.drawPath(
      Path()
        ..moveTo(34, -49)
        ..lineTo(48, -40)
        ..lineTo(48, 49)
        ..lineTo(34, 55)
        ..close(),
      pen..color = const Color(0xff73a88a),
    );
    canvas.drawRRect(
      RRect.fromLTRBR(-41, -49, 35, 55, const Radius.circular(3)),
      pen..color = const Color(0xffe3eed5),
    );
    canvas.drawRect(
      const Rect.fromLTWH(-41, -35, 76, 19),
      pen..color = const Color(0xff7dac85),
    );
    for (final (y, length) in [
      (-5.0, 34.0),
      (3.0, 50.0),
      (9.0, 43.0),
      (15.0, 48.0),
    ]) {
      canvas.drawLine(
        Offset(-31, y),
        Offset(-31 + length, y),
        pen
          ..color = ink
          ..strokeWidth = y == -5 ? 3 : 1.5,
      );
    }
    var barX = -31.0;
    for (final width in [2, 1, 3, 1, 2, 3, 1, 1, 3, 2, 1, 2, 3, 1]) {
      canvas.drawRect(Rect.fromLTWH(barX, 26, width.toDouble(), 17), pen);
      barX += width + 2;
    }
    canvas.restore();

    pen
      ..color = mint
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    for (final dx in [-1.0, 1.0]) {
      for (final dy in [-1.0, 1.0]) {
        canvas.save();
        canvas.scale(dx, dy);
        canvas.drawPath(
          Path()
            ..moveTo(68, 46)
            ..lineTo(79, 46)
            ..quadraticBezierTo(84, 46, 84, 41)
            ..lineTo(84, 31),
          pen,
        );
        canvas.restore();
      }
    }
    canvas.drawLine(
      const Offset(-97, 6),
      const Offset(97, 6),
      pen
        ..color = mint.withValues(alpha: 0.13)
        ..strokeWidth = 8,
    );
    canvas.drawLine(
      const Offset(-97, 6),
      const Offset(97, 6),
      pen
        ..color = mint
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_LabelPainter oldDelegate) => false;
}
