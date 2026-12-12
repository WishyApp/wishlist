import 'package:material_ui/material_ui.dart';

/// Flutter's [BackButton] without the "Back" tooltip it shows on a long
/// press. [TooltipVisibility] also drops the tooltip from the semantics tree,
/// so the label is set here: screen readers announce "Back, button" once.
class AppBackButton extends StatelessWidget {
  const AppBackButton({super.key, this.onPressed});

  /// Defaults to [Navigator.maybePop], like [BackButton].
  final VoidCallback? onPressed;

  /// A back button when the current route can be popped, `null` otherwise.
  /// Pass it as `leading` in place of the one an [AppBar] adds on its own.
  ///
  /// Unlike [AppBar], it never shows a close button on a `fullscreenDialog`
  /// route nor a menu button when the [Scaffold] has a drawer: the app has
  /// neither.
  ///
  /// Depends only on whether the route can pop, so [context] is not rebuilt
  /// when other routes are pushed or popped above.
  static Widget? implied(BuildContext context) {
    final canPop = ModalRoute.canPopOf(context) ?? false;
    return canPop ? const AppBackButton() : null;
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: MaterialLocalizations.of(context).backButtonTooltip,
      child: TooltipVisibility(
        visible: false,
        child: BackButton(onPressed: onPressed),
      ),
    );
  }
}
