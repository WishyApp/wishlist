import 'package:material_ui/material_ui.dart';
import 'package:wishlist/shared/theme/colors.dart';

/// Ce qui est peint sur le fond d'une wishlist : les vagues ton sur ton de
/// toutes les couleurs, ou le motif de flocons du thème de Noël.
///
/// La colonne `color` d'une wishlist n'accepte qu'un hex : le thème de Noël a
/// son hex réservé, [AppColors.christmas]. Une version de l'app qui ne le
/// connaît pas affiche un rouge à vagues, sans rien casser.
enum WishlistDecoration {
  /// Les vagues ton sur ton, la décoration de toutes les couleurs
  waves,

  /// De petits flocons ton sur ton à la place des vagues, et de la neige qui
  /// tombe quelques secondes sur l'app bar à l'ouverture de la wishlist
  snowflakes;

  static WishlistDecoration of(Color color) {
    return color.toARGB32() == AppColors.christmas.toARGB32()
        ? WishlistDecoration.snowflakes
        : WishlistDecoration.waves;
  }

  /// Couleur des motifs ton sur ton : plus claire que celle des vagues
  /// ([AppColors.lighten]), sinon de si petits motifs disparaissent.
  static Color motifColor(Color background) {
    return Color.lerp(background, Colors.white, 0.2)!;
  }
}
