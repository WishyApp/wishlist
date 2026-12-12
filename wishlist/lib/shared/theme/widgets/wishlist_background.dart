import 'package:flutter/material.dart';
import 'package:wishlist/shared/theme/widgets/app_wave_pattern.dart';
import 'package:wishlist/shared/theme/widgets/snowfall.dart';
import 'package:wishlist/shared/theme/widgets/snowflake_pattern_painter.dart';
import 'package:wishlist/shared/theme/wishlist_decoration.dart';

/// Fond d'une wishlist (carte, app bars) : les vagues de [AppWavePattern], ou
/// le motif de flocons du thème de Noël ([WishlistDecoration]).
class WishlistBackground extends StatelessWidget {
  const WishlistBackground({
    super.key,
    required this.backgroundColor,
    this.preset = WavePreset.standard,
    this.rotationType = WaveRotationType.none,
    this.rotationAngle = 0.0,
    this.deterministicId,
    this.borderRadius,
    this.onTap,
    this.snowOnOpen = false,
    this.child,
  });

  final Color backgroundColor;
  final WavePreset preset;
  final WaveRotationType rotationType;
  final double rotationAngle;
  final int? deterministicId;
  final BorderRadiusGeometry? borderRadius;
  final VoidCallback? onTap;

  /// Fait tomber la neige quelques secondes à l'affichage, pour le thème de
  /// Noël seulement : l'app bar d'une wishlist qu'on ouvre
  final bool snowOnOpen;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final isChristmas =
        WishlistDecoration.of(backgroundColor) == WishlistDecoration.snowflakes;

    // La neige passe sous le contenu (titre, boutons) : elle ne gêne ni la
    // lecture ni les touchers
    final content = isChristmas && snowOnOpen
        ? Stack(
            fit: StackFit.passthrough,
            children: [
              const Positioned.fill(child: Snowfall()),
              if (child != null) child!,
            ],
          )
        : child;

    return AppWavePattern(
      backgroundColor: backgroundColor,
      preset: preset,
      rotationType: rotationType,
      rotationAngle: rotationAngle,
      deterministicId: deterministicId,
      borderRadius: borderRadius,
      onTap: onTap,
      customPainter: isChristmas
          ? SnowflakePatternPainter(
              color: WishlistDecoration.motifColor(backgroundColor),
            )
          : null,
      child: content,
    );
  }
}
