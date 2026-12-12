import 'package:material_ui/material_ui.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/shared/navigation/routes.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/theme/text_styles.dart';
import 'package:wishlist/shared/widgets/app_back_button.dart';

class AppAppBar extends StatelessWidget implements PreferredSizeWidget {
  const AppAppBar({
    super.key,
    required this.title,
  });

  final String title;

  @override
  Widget build(BuildContext context) {
    final isFirstRoute = ModalRoute.of(context)?.isFirst ?? true;
    // We allow "!" usage here because we know that the fontSize is not null
    final titleSize = isFirstRoute
        ? AppTextStyles.title.fontSize
        : AppTextStyles.title.fontSize! - 4;

    final actions = [
      if (isFirstRoute) const SettingsButton(),
    ];

    return AppBar(
      leading: AppBackButton.implied(context),
      centerTitle: false,
      scrolledUnderElevation: 0,
      backgroundColor: AppColors.background,
      actions: actions,
      actionsPadding: const EdgeInsets.only(right: 12),
      flexibleSpace: SafeArea(
        child: Padding(
          // Padding symétrique de 56 pour centrer par rapport à l'écran
          // (56 ≈ largeur du bouton retour ou du bouton settings)
          padding: EdgeInsets.symmetric(horizontal: isFirstRoute ? 20 : 56),
          child: Align(
            alignment: isFirstRoute ? Alignment.centerLeft : Alignment.center,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                title,
                style: AppTextStyles.title.copyWith(fontSize: titleSize),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

/// The settings cog of the first screens. Shared with the home header, which
/// has no [AppAppBar] but must show it at the same size and place.
class SettingsButton extends StatelessWidget {
  const SettingsButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: context.l10n.settingsScreenTitle,
      icon: const Icon(
        Icons.settings,
        color: AppColors.darkGrey,
        size: 32,
      ),
      onPressed: () => SettingsRoute().push(context),
    );
  }
}
