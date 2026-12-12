import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:implicitly_animated_list/implicitly_animated_list.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/shared/widgets/entrance_replay.dart';

/// Liste animée : les items présents au premier affichage apparaissent en
/// cascade (staggered), les changements ultérieurs (ajout, suppression) sont
/// animés par une ImplicitlyAnimatedList.
///
/// Une seule liste (donc un seul ScrollPosition) est rendue pendant toute la
/// vie du widget : la position de scroll n'est jamais réinitialisée.
class AnimatedListView<T> extends StatelessWidget {
  const AnimatedListView({
    super.key,
    required this.items,
    required this.itemBuilder,
    required this.itemEquality,
    this.padding,
    this.itemSpacing = 0,
    this.animationDuration = const Duration(milliseconds: 375),
    this.animationDelay = 20,
    this.verticalOffset,
    this.obscuredTop = 0,
  });

  /// Liste des items à afficher
  final List<T> items;

  /// Builder pour créer un widget à partir d'un item
  final Widget Function(BuildContext context, T item, int index) itemBuilder;

  /// Fonction pour comparer deux items (utilisée par ImplicitlyAnimatedList)
  final bool Function(T oldItem, T newItem) itemEquality;

  /// Padding de la liste
  final EdgeInsets? padding;

  /// Espacement entre les items
  final double itemSpacing;

  /// Durée de l'animation staggered
  final Duration animationDuration;

  /// Valeur par défaut de [verticalOffset] (le décalage entre deux items de la
  /// cascade est un sixième de [animationDuration], comme dans le package)
  final int animationDelay;

  /// Offset vertical pour l'animation staggered (par défaut: animationDelay)
  final double? verticalOffset;

  /// Hauteur du haut de la liste cachée par un en-tête posé par-dessus : la
  /// cascade rejouée au retour sur un onglet part du premier item visible
  /// dessous (voir [EntranceReplay.obscuredTop]).
  final double obscuredTop;

  @override
  Widget build(BuildContext context) {
    final offset = verticalOffset ?? animationDelay.toDouble();

    // AnimationLimiter only animates the children built in its first frame:
    // items scrolled into view later, or inserted afterwards, are shown as is
    // (the latter use ImplicitlyAnimatedList's own insert animation).
    return AnimationLimiter(
      child: ImplicitlyAnimatedList<T>(
        padding: padding,
        itemData: items,
        itemEquality: itemEquality,
        initialAnimation: false,
        itemBuilder: (context, item) {
          final index = items.indexOf(item);
          final isLast = index >= items.length - 1;

          var child = itemBuilder(context, item, index);
          if (!isLast && itemSpacing > 0) {
            child = Padding(
              padding: EdgeInsets.only(bottom: itemSpacing),
              child: child,
            );
          }

          return AnimationConfiguration.staggeredList(
            position: index,
            duration: animationDuration,
            child: SlideAnimation(
              verticalOffset: offset,
              child: FadeInAnimation(
                // Plays the entrance again when a kept-alive home tab comes
                // back in front
                child: EntranceReplay(
                  position: index,
                  duration: animationDuration,
                  verticalOffset: offset,
                  obscuredTop: obscuredTop,
                  child: child,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
