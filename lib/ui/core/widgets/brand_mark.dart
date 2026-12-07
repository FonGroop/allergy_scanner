import 'package:flutter/material.dart';

/// The app logo: scanner corners around a leaf with a check cut out of it.
///
/// The geometry is on the 108-unit adaptive icon grid and matches
/// android/app/src/main/res/drawable/ic_launcher_foreground.xml and the PNGs
/// that tool/generate_app_icons_test.dart writes for iOS, macOS and the web.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: const BrandMarkPainter());
}

class BrandMarkPainter extends CustomPainter {
  const BrandMarkPainter({this.tile = true, this.cornerRadius = 0.26});

  static const background = Color(0xff0b5641);
  static const corners = Color(0xffb6f3b7);
  static const leaf = Color(0xffeaf7e2);

  /// Whether to fill the rounded square behind the mark.
  final bool tile;

  /// The tile's corner radius as a share of its side; 0 paints a full square.
  final double cornerRadius;

  /// The part of the 108 grid that a tile shows: launchers crop the adaptive
  /// icon to roughly its middle 72 units.
  static const _view = Rect.fromLTWH(18, 18, 72, 72);

  static Path leafWithCheck() => Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(39, 69)
    ..cubicTo(39, 50, 50, 39, 69, 39)
    ..cubicTo(69, 58, 58, 69, 39, 69)
    ..close()
    ..moveTo(47.414, 53.586)
    ..lineTo(51.44, 57.61)
    ..lineTo(60.522, 47.652)
    ..arcToPoint(const Offset(63.478, 50.348), radius: const Radius.circular(2))
    ..lineTo(51.58, 63.4)
    ..lineTo(44.586, 56.414)
    ..arcToPoint(const Offset(47.414, 53.586), radius: const Radius.circular(2))
    ..close();

  static Path cornerStrokes() => Path()
    ..moveTo(31, 43)
    ..lineTo(31, 37)
    ..quadraticBezierTo(31, 31, 37, 31)
    ..lineTo(43, 31)
    ..moveTo(65, 31)
    ..lineTo(71, 31)
    ..quadraticBezierTo(77, 31, 77, 37)
    ..lineTo(77, 43)
    ..moveTo(77, 65)
    ..lineTo(77, 71)
    ..quadraticBezierTo(77, 77, 71, 77)
    ..lineTo(65, 77)
    ..moveTo(43, 77)
    ..lineTo(37, 77)
    ..quadraticBezierTo(31, 77, 31, 71)
    ..lineTo(31, 65);

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / _view.width;
    if (tile) {
      final rect = Offset.zero & size;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          rect,
          Radius.circular(size.shortestSide * cornerRadius),
        ),
        Paint()..color = background,
      );
    }
    canvas
      ..save()
      ..scale(scale)
      ..translate(-_view.left, -_view.top)
      ..drawPath(
        cornerStrokes(),
        Paint()
          ..color = corners
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      )
      ..drawPath(leafWithCheck(), Paint()..color = leaf)
      ..restore();
  }

  @override
  bool shouldRepaint(BrandMarkPainter oldDelegate) =>
      oldDelegate.tile != tile || oldDelegate.cornerRadius != cornerRadius;
}
