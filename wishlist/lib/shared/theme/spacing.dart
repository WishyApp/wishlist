abstract final class AppSpacing {
  /// Hauteur de la nav bar flottante (bouton add)
  static const double navBarHeight = 80;

  /// Marge minimale sous la nav bar quand le système ne signale aucun inset
  static const double navBarMinBottomMargin = 16;

  /// Fallback pour le padding du contenu (utilisé si pas dans un AppScaffold)
  static const double navBarContentPadding = navBarHeight;
}
