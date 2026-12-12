import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'package:pattern_box/pattern_box.dart';

/// Un WavePainter amélioré qui combine rotation et variation d'angle en une
/// seule classe
class EnhancedWavePainter extends PatternBox {
  EnhancedWavePainter({
    Color? color,
    double? gap,
    double? thickness,
    this.frequency = 3,
    this.amplitude = 10,
    this.angleVariation = 0.0, // Variation d'angle en radians
    double rotationAngleDegrees = 0.0, // Rotation globale en degrés
    this.useExpansion =
        false, // Active l'expansion de la zone de dessin avec la rotation
    bool? repaint,
  })  : assert(gap == null || gap > 0, 'gap must be > 0'),
        rotationAngle = rotationAngleDegrees * (pi / 180),
        super(
          color: color ?? Colors.grey,
          thickness: thickness ?? 2,
          type: PatternType.wave,
          gap: gap ?? 20,
          repaint: repaint ?? false,
        );

  final double frequency;
  final double amplitude;
  final double angleVariation; // Variation d'angle en radians
  final double rotationAngle;
  final bool useExpansion;

  @override
  void paint(Canvas canvas, Size size) {
    // Boîte vide (repli animé, SizedBox.shrink) : y / size.height et
    // x / size.width donneraient NaN.
    if (size.isEmpty) {
      return;
    }

    final paint = Paint()
      ..color = color
      ..strokeWidth = thickness
      ..style = PaintingStyle.stroke;

    canvas.save();

    // Applique la rotation avec ou sans expansion
    if (rotationAngle != 0 || useExpansion) {
      // Rotation avec expansion : agrandit la zone de dessin
      final center = Offset(size.width / 2, size.height / 2);

      // Agrandit la zone de dessin pour couvrir tout le widget après rotation
      final maxDimension = size.width > size.height ? size.width : size.height;
      final expandedSize = Size(maxDimension * 1.5, maxDimension * 1.5);
      final expandedOffset = Offset(
        (expandedSize.width - size.width) / 2,
        (expandedSize.height - size.height) / 2,
      );

      // Applique la rotation autour du centre
      canvas.translate(center.dx, center.dy);
      canvas.rotate(rotationAngle);
      canvas.translate(-center.dx, -center.dy);

      // Dessine les vagues sur une zone agrandie
      canvas.translate(-expandedOffset.dx, -expandedOffset.dy);
      _drawWaves(canvas, paint, expandedSize);
      canvas.translate(expandedOffset.dx, expandedOffset.dy);
    } else {
      // Pas de rotation globale, dessine normalement
      _drawWaves(canvas, paint, size);
    }

    // Restaure l'état global du canvas
    canvas.restore();
  }

  /// Pas d'échantillonnage horizontal maximal (px logiques) de la courbe.
  static const double maxSampleStep = 4;

  /// Pas minimal : un point par pixel, comme avant l'échantillonnage.
  static const double minSampleStep = 1;

  /// Écart maximal toléré (px logiques) entre les segments et la vraie courbe.
  static const double maxSampleError = 0.25;

  /// Pas d'échantillonnage pour une vague de largeur [width].
  ///
  /// Une corde de longueur h s'écarte de la courbe d'au plus h² / 8 × |y''|,
  /// avec |y''| ≤ amplitude × k² et k = 2π × frequency / width. Le pas est
  /// borné pour garder cet écart sous [maxSampleError]. Avec les presets de
  /// l'app, la courbure est faible et le pas vaut [maxSampleStep] ; il ne
  /// descend que pour des courbes serrées (par exemple frequency 3 et
  /// amplitude 10 sur 50 px), jusqu'à [minSampleStep].
  @visibleForTesting
  double sampleStepFor(double width) {
    final k = 2 * pi * frequency / width;
    final curvature = amplitude.abs() * k * k;
    if (curvature == 0 || !curvature.isFinite) {
      return maxSampleStep;
    }
    final step = sqrt(8 * maxSampleError / curvature);
    return step.clamp(minSampleStep, maxSampleStep);
  }

  /// Abscisses échantillonnées de 0 à [width], tous les [step] px, le
  /// dernier point tombant exactement sur [width].
  @visibleForTesting
  static List<double> sampleXs(double width, double step) {
    final xs = <double>[];
    for (double x = 0; x < width; x += step) {
      xs.add(x);
    }
    xs.add(width);
    return xs;
  }

  /// Dessine les vagues avec variation d'angle
  void _drawWaves(Canvas canvas, Paint paint, Size size) {
    // Garde-fou en release, où l'assert du constructeur ne joue pas : un gap
    // nul ou négatif ne ferait jamais avancer y.
    if (gap <= 0) {
      return;
    }

    // Même largeur pour toutes les vagues : abscisses calculées une fois.
    final xs = sampleXs(size.width, sampleStepFor(size.width));

    for (double y = 0; y <= size.height; y += gap) {
      final path = Path();

      // Calcule l'angle de variation progressif si nécessaire
      if (angleVariation != 0) {
        final progress = y / size.height;
        final variationAngle = (progress - 0.5) * 2 * angleVariation;

        // Sauvegarde l'état pour cette vague
        canvas.save();

        // Applique la rotation à cette vague
        final waveCenter = Offset(size.width / 2, y);
        canvas.translate(waveCenter.dx, waveCenter.dy);
        canvas.rotate(variationAngle);
        canvas.translate(-waveCenter.dx, -waveCenter.dy);
      }

      // Dessine la vague
      path.moveTo(0, y);
      for (final x in xs) {
        path.lineTo(
          x,
          y + sin((x / size.width) * frequency * 2 * pi) * amplitude,
        );
      }

      canvas.drawPath(path, paint);

      // Restaure l'état pour cette vague si nécessaire
      if (angleVariation != 0) {
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    if (oldDelegate is EnhancedWavePainter) {
      return oldDelegate.frequency != frequency ||
          oldDelegate.amplitude != amplitude ||
          oldDelegate.angleVariation != angleVariation ||
          oldDelegate.rotationAngle != rotationAngle ||
          oldDelegate.useExpansion != useExpansion ||
          oldDelegate.color != color ||
          oldDelegate.thickness != thickness ||
          oldDelegate.gap != gap;
    }
    return true;
  }
}
