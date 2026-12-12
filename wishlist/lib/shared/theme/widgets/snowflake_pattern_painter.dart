import 'dart:math';

import 'package:flutter/material.dart';

/// Semis de petits flocons ton sur ton, à la place des vagues d'une wishlist
/// au thème de Noël.
///
/// Le fond est découpé en tuiles carrées de 72 px (× [scale]). Chaque tuile
/// porte un grand flocon et un petit, légèrement tournés :
/// les tuiles se répètent sans que la grille saute aux yeux.
class SnowflakePatternPainter extends CustomPainter {
  SnowflakePatternPainter({required this.color, this.scale = 1});

  static const double _tileSize = 72;
  static const double _strokeWidth = 2;

  /// Rayon d'une branche du grand flocon, à l'échelle 1
  static const double _radius = 12;

  final Color color;

  /// Échelle des tuiles et des flocons : 1 sur une carte ou une app bar, moins
  /// dans une pastille du sélecteur de couleur
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    final tile = _tileSize * scale;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = _strokeWidth * scale
      ..strokeCap = StrokeCap.round;

    for (var y = 0.0; y < size.height + tile; y += tile) {
      for (var x = 0.0; x < size.width + tile; x += tile) {
        _drawSnowflake(
          canvas,
          Offset(x + tile * 0.27, y + tile * 0.3),
          radius: _radius * scale,
          angle: -0.2,
          paint: stroke,
        );
        _drawSnowflake(
          canvas,
          Offset(x + tile * 0.75, y + tile * 0.74),
          radius: _radius * scale * 0.62,
          angle: 0.18,
          paint: stroke,
        );
      }
    }
  }

  /// Flocon à six branches, chacune avec deux paires de ramures en V
  static void _drawSnowflake(
    Canvas canvas,
    Offset center, {
    required double radius,
    required double angle,
    required Paint paint,
  }) {
    final branch = Path()
      ..moveTo(0, 0)
      ..lineTo(radius, 0)
      // Ramures intérieures
      ..moveTo(radius * 0.42, 0)
      ..lineTo(radius * 0.66, -radius * 0.24)
      ..moveTo(radius * 0.42, 0)
      ..lineTo(radius * 0.66, radius * 0.24)
      // Ramures extérieures, plus courtes
      ..moveTo(radius * 0.7, 0)
      ..lineTo(radius * 0.86, -radius * 0.16)
      ..moveTo(radius * 0.7, 0)
      ..lineTo(radius * 0.86, radius * 0.16);

    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(angle);
    for (var i = 0; i < 6; i++) {
      canvas
        ..drawPath(branch, paint)
        ..rotate(pi / 3);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(SnowflakePatternPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.scale != scale;
  }
}
