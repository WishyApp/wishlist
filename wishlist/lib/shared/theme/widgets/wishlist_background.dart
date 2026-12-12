import 'package:material_ui/material_ui.dart';
import 'package:wishlist/shared/theme/widgets/app_wave_pattern.dart';
import 'package:wishlist/shared/theme/widgets/snowfall.dart';
import 'package:wishlist/shared/theme/widgets/snowflake_pattern_painter.dart';
import 'package:wishlist/shared/theme/wishlist_decoration.dart';

/// Mémoire d'une ouverture d'écran : la neige n'y joue qu'une fois, même si
/// l'app bar est recréée (écran passé un instant en chargement). Un écran en
/// crée une à son ouverture ; la rouvrir plus tard en crée une neuve.
class SnowSession {
  bool _used = false;
}

/// Fond d'une wishlist (carte, app bars) : les vagues de [AppWavePattern], ou
/// le motif de flocons du thème de Noël ([WishlistDecoration]).
class WishlistBackground extends StatefulWidget {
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
    this.snowSession,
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
  /// Noël seulement : l'app bar d'une wishlist qu'on ouvre. Seul le premier
  /// affichage compte : une wishlist qui prend la couleur de Noël une fois
  /// ouverte (retour des réglages, changement en temps réel) ne neige pas.
  final bool snowOnOpen;

  /// Mémoire de l'ouverture de l'écran, pour ne pas rejouer la neige quand le
  /// fond est recréé. Sans elle, chaque affichage du fond neige.
  final SnowSession? snowSession;
  final Widget? child;

  @override
  State<WishlistBackground> createState() => _WishlistBackgroundState();
}

class _WishlistBackgroundState extends State<WishlistBackground> {
  /// Décidé à l'affichage : la neige joue si l'écran s'ouvre déjà en Noël
  late bool _snowing;

  bool _isChristmas() =>
      WishlistDecoration.of(widget.backgroundColor) ==
      WishlistDecoration.snowflakes;

  @override
  void initState() {
    super.initState();
    // Le premier affichage du fond de l'ouverture consomme la neige, de
    // quelque couleur qu'il soit : devenir Noël plus tard ne la déclenche pas
    final session = widget.snowSession;
    final first = session == null || !session._used;
    session?._used = true;
    _snowing = widget.snowOnOpen && first && _isChristmas();
  }

  @override
  Widget build(BuildContext context) {
    final isChristmas = _isChristmas();
    // Une neige coupée (autre couleur) ne reprend pas au retour de Noël
    if (!isChristmas) {
      _snowing = false;
    }

    // Toujours la même forme (Stack + calque de neige), pour que changer de
    // couleur ne remonte pas le sous-arbre de l'app bar. La neige passe sous
    // le contenu (titre, boutons) : elle ne gêne ni la lecture ni les touchers
    final content = Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(
          child: _snowing ? const Snowfall() : const SizedBox.shrink(),
        ),
        widget.child ?? const SizedBox.shrink(),
      ],
    );

    return AppWavePattern(
      backgroundColor: widget.backgroundColor,
      preset: widget.preset,
      rotationType: widget.rotationType,
      rotationAngle: widget.rotationAngle,
      deterministicId: widget.deterministicId,
      borderRadius: widget.borderRadius,
      onTap: widget.onTap,
      customPainter: isChristmas
          ? SnowflakePatternPainter(
              color: WishlistDecoration.motifColor(widget.backgroundColor),
            )
          : null,
      child: content,
    );
  }
}
