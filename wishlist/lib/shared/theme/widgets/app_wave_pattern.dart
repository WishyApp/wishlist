import 'package:material_ui/material_ui.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/theme/widgets/enhanced_wave_painter.dart';

/// Types de rotation prédéfinis
enum WaveRotationType {
  none, // Pas de rotation
  fixed, // Rotation fixe
  deterministic, // Rotation déterminée basée sur un ID (nord, est, sud, ouest)
}

/// Presets prédéfinis pour différents contextes
enum WavePreset {
  standard, // Preset standard
  appBar, // Preset pour AppBar
  card, // Preset pour les cartes
  pill, // Preset pour les pills
}

/// Paramètres personnalisés pour override les presets
class WaveCustomParams {
  const WaveCustomParams({
    this.frequency,
    this.thickness,
    this.gap,
    this.amplitude,
    this.angleVariation,
  });

  final double? frequency;
  final double? thickness;
  final double? gap;
  final double? amplitude;
  final double? angleVariation;
}

/// Widget custom qui factorise l'utilisation des patterns d'onde
/// dans toute l'application avec des paramètres prédéfinis
class AppWavePattern extends StatelessWidget {
  const AppWavePattern({
    super.key,
    required this.backgroundColor,
    this.patternColor,
    this.child,
    this.borderRadius,
    this.height,
    this.width,
    this.rotationType = WaveRotationType.none,
    this.rotationAngle = 0.0,
    this.preset = WavePreset.standard,
    this.customParams,
    this.deterministicId,
    this.onTap,
    this.customPainter,
  });

  final Color backgroundColor;
  final Color? patternColor;
  final Widget? child;
  final BorderRadiusGeometry? borderRadius;
  final double? height;
  final double? width;
  final WaveRotationType rotationType;
  final double rotationAngle;
  final WavePreset preset;
  final WaveCustomParams? customParams;
  final int? deterministicId; // ID pour la rotation déterminée
  final VoidCallback? onTap;

  /// Motif à peindre à la place des vagues (thèmes de Noël) : les paramètres
  /// de vagues, la rotation et [patternColor] sont alors ignorés
  final CustomPainter? customPainter;

  @override
  Widget build(BuildContext context) {
    final params = _getPresetParams();
    final finalParams = _mergeWithCustomParams(params);
    final finalRotation = _getFinalRotation();
    final finalPatternColor =
        patternColor ?? AppColors.lighten(backgroundColor);

    // Active l'expansion uniquement pour les rotations déterministes
    final useExpansion = rotationType == WaveRotationType.deterministic;

    // Le motif seul, sans fond ni rayon : le fond et la forme sont portés
    // une seule fois par le ClipRRect et le Container ci-dessous. Il est
    // isolé dans un RepaintBoundary, sans l'enfant : le splash de l'InkWell
    // et les animations de l'enfant ne repeignent pas les vagues.
    //
    // Un CustomPaint nu, sans PatternBoxWidget : ce dernier ajoute son propre
    // clip rectangulaire (Clip.hardEdge). Sous Impeller, ce clip imbriqué
    // dans le ClipRRect laisse passer une colonne d'un pixel du motif juste
    // après un bord droit tombant sur un demi-pixel, quand la liste est
    // rendue hors écran (effet d'étirement Android en overscroll). Le motif
    // déborde de sa boîte (vagues tournées) : seul le clip de forme
    // ci-dessous le découpe.
    final pattern = RepaintBoundary(
      child: CustomPaint(
        painter: customPainter ??
            EnhancedWavePainter(
              frequency: finalParams.frequency,
              thickness: finalParams.thickness,
              gap: finalParams.gap,
              color: finalPatternColor,
              amplitude: finalParams.amplitude,
              angleVariation: finalParams.angleVariation,
              rotationAngleDegrees: finalRotation,
              useExpansion: useExpansion,
            ),
      ),
    );

    // Le fond est peint une seule fois, dans la forme : le ClipRRect (lissé)
    // découpe à la fois ce fond, le motif et le splash. Un second fond peint
    // sous ce clip laisse fuir une ligne d'un pixel ou un halo aux coins
    // pendant le scroll.
    final content = Container(
      height: height,
      width: width,
      color: backgroundColor,
      child: onTap == null
          // L'enfant est posé sur le motif, avec des contraintes serrées :
          // le CustomPaint sans enfant prend toute la boîte.
          ? Stack(
              fit: StackFit.expand,
              children: [pattern, if (child != null) child!],
            )
          : Stack(
              children: [
                Positioned.fill(child: pattern),
                // Le Material + InkWell par-dessus pour le splash
                Positioned.fill(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: onTap,
                      highlightColor: Colors.transparent,
                      splashColor: AppColors.darken(
                        backgroundColor,
                      ).withValues(alpha: 0.5),
                      child: child ?? const SizedBox.shrink(),
                    ),
                  ),
                ),
              ],
            ),
    );

    final radius = borderRadius;
    if (radius == null) {
      // Sans rayon, un ClipRect garde le motif, qui déborde de sa boîte, et
      // le splash de l'InkWell dans la boîte.
      return ClipRect(child: content);
    }
    return ClipRRect(borderRadius: radius, child: content);
  }

  /// Retourne les paramètres selon le preset choisi
  _WaveParams _getPresetParams() {
    switch (preset) {
      case WavePreset.standard:
        return const _WaveParams(
          frequency: 0.8,
          thickness: 12,
          gap: 42,
          amplitude: 20,
          angleVariation: 0.2,
        );
      case WavePreset.appBar:
        return const _WaveParams(
          frequency: 1,
          thickness: 16,
          gap: 48,
          amplitude: 40,
          angleVariation: 0.4,
        );
      case WavePreset.card:
        return const _WaveParams(
          frequency: 0.8,
          thickness: 16,
          gap: 48,
          amplitude: 20,
          angleVariation: 0.2,
        );
      case WavePreset.pill:
        return const _WaveParams(
          frequency: 0.8,
          thickness: 12,
          gap: 42,
          amplitude: 80,
          angleVariation: 0.2,
        );
    }
  }

  /// Fusionne les paramètres du preset avec les paramètres personnalisés
  _WaveParams _mergeWithCustomParams(_WaveParams presetParams) {
    final params = customParams;
    if (params == null) {
      return presetParams;
    }

    return _WaveParams(
      frequency: params.frequency ?? presetParams.frequency,
      thickness: params.thickness ?? presetParams.thickness,
      gap: params.gap ?? presetParams.gap,
      amplitude: params.amplitude ?? presetParams.amplitude,
      angleVariation: params.angleVariation ?? presetParams.angleVariation,
    );
  }

  /// Calcule la rotation finale selon le type choisi
  double _getFinalRotation() {
    switch (rotationType) {
      case WaveRotationType.none:
        return 0;
      case WaveRotationType.fixed:
        return rotationAngle;
      case WaveRotationType.deterministic:
        // Rotation déterminée basée sur l'ID (north, east, south, west)
        if (deterministicId != null) {
          return (deterministicId! % 4) * 90.0;
        }
        return 0; // Fallback si pas d'ID
    }
  }
}

/// Classe interne pour les paramètres des vagues
class _WaveParams {
  const _WaveParams({
    required this.frequency,
    required this.thickness,
    required this.gap,
    required this.amplitude,
    required this.angleVariation,
  });

  final double frequency;
  final double thickness;
  final double gap;
  final double amplitude;
  final double angleVariation;
}
