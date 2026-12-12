import 'package:material_ui/material_ui.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/theme/widgets/snowflake_pattern_painter.dart';
import 'package:wishlist/shared/theme/wishlist_decoration.dart';

/// Pastilles des couleurs de wishlist ([AppColors.colorPalette]), la couleur
/// [selected] cochée. La pastille du thème de Noël montre son motif en
/// miniature. Les pastilles passent à la ligne sur un écran étroit.
class WishlistColorSelector extends StatelessWidget {
  const WishlistColorSelector({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final Color selected;
  final ValueChanged<Color> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      children: [
        for (final entry in AppColors.colorPalette.entries)
          _ColorSwatch(
            color: entry.key,
            label: _colorLabel(context.l10n, entry.value),
            isSelected: entry.key.toARGB32() == selected.toARGB32(),
            onTap: () => onSelected(entry.key),
          ),
      ],
    );
  }

  static String _colorLabel(AppLocalizations l10n, String colorName) {
    return switch (colorName) {
      'blue' => l10n.colorBlue,
      'purple' => l10n.colorPurple,
      'yellow' => l10n.colorYellow,
      'green' => l10n.colorGreen,
      'christmas' => l10n.colorChristmas,
      _ => colorName,
    };
  }
}

class _ColorSwatch extends StatelessWidget {
  const _ColorSwatch({
    required this.color,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  static const double _tapTargetSize = 44;
  static const double _swatchSize = 32;

  final Color color;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  /// Motif du thème en miniature, rien pour une couleur unie
  Widget? _preview() {
    if (WishlistDecoration.of(color) != WishlistDecoration.snowflakes) {
      return null;
    }
    return CustomPaint(
      painter: SnowflakePatternPainter(
        color: WishlistDecoration.motifColor(color),
        scale: 0.5,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      // excludeSemantics drops the InkResponse's own tap action
      onTap: onTap,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: _tapTargetSize / 2,
        child: SizedBox.square(
          dimension: _tapTargetSize,
          child: Center(
            child: Container(
              width: _swatchSize,
              height: _swatchSize,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
              // Par-dessus l'aperçu : une bordure en décoration décalerait
              // l'enfant de 2 px à la sélection
              foregroundDecoration: isSelected
                  ? BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.darkGrey, width: 2),
                    )
                  : null,
              child: ClipOval(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (_preview() case final preview?) preview,
                    if (isSelected)
                      const Icon(
                        Icons.check,
                        size: 18,
                        color: AppColors.background,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
