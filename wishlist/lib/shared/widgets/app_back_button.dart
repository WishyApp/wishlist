import 'package:flutter/material.dart';

/// Flutter's [BackButton] without the "Back" tooltip it shows on a long
/// press. Screen readers still announce it with the same label.
class AppBackButton extends StatelessWidget {
  const AppBackButton({super.key, this.onPressed});

  /// Defaults to [Navigator.maybePop], like [BackButton].
  final VoidCallback? onPressed;

  /// The back button an [AppBar] would add on its own: shown only when the
  /// current route can be left, `null` otherwise. Pass it as `leading`.
  static Widget? implied(BuildContext context) {
    final canLeave = ModalRoute.of(context)?.impliesAppBarDismissal ?? false;
    return canLeave ? const AppBackButton() : null;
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
