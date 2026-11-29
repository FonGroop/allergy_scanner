import 'package:flutter/material.dart';

import '../localization/app_localizations.dart';

/// The shield and barcode from the Android launcher, drawn at the device scale.
class BrandWordmark extends StatelessWidget {
  const BrandWordmark({super.key, this.foreground});

  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        CustomPaint(
          size: const Size(28, 32),
          painter: _ShieldPainter(foreground ?? theme.colorScheme.primary),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            context.l10n.text('appName'),
            style: theme.textTheme.titleLarge?.copyWith(color: foreground),
          ),
        ),
      ],
    );
  }
}

class _ShieldPainter extends CustomPainter {
  const _ShieldPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 28, size.height / 32);
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
      Path()
        ..moveTo(14, 1.5)
        ..quadraticBezierTo(19, 5, 26, 5.5)
        ..lineTo(26, 14)
        ..quadraticBezierTo(26, 24, 14, 30)
        ..quadraticBezierTo(2, 24, 2, 14)
        ..lineTo(2, 5.5)
        ..quadraticBezierTo(9, 5, 14, 1.5)
        ..close(),
      pen,
    );
    for (final x in [8.0, 12.0, 16.0, 20.0]) {
      canvas.drawLine(Offset(x, 10), Offset(x, 19), pen);
    }
  }

  @override
  bool shouldRepaint(_ShieldPainter oldDelegate) => oldDelegate.color != color;
}
