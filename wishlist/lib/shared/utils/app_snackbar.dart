import 'dart:async';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/shared/infra/app_exception.dart';
import 'package:wishlist/shared/infra/utils/network_error.dart';
import 'package:wishlist/shared/infra/utils/social_sign_in_error.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/theme/text_styles.dart';

enum SnackBarType {
  success,
  error,
}

/// Affiche un snackbar avec un style moderne
///
/// Exemples :
/// ```dart
/// // Succès
/// showAppSnackBar(
///   context,
///   'Opération réussie',
///   type: SnackBarType.success,
/// );
///
/// // Erreur
/// showAppSnackBar(
///   context,
///   'Une erreur est survenue',
///   type: SnackBarType.error,
/// );
/// ```
///
/// Avec [actionLabel] et [onAction], un bouton à droite du message : le
/// toucher ferme le snackbar puis appelle [onAction], une seule fois. Le
/// snackbar survit à l'écran qui l'affiche : [onAction] ne doit pas dépendre de
/// son context. Le bouton est en gris foncé et en gras, quel que soit le thème
/// de [context].
///
/// [onClosed] est appelé quand le snackbar se ferme sans passer par son
/// bouton : fin du délai, glissement ou toucher. Jamais après [onAction], ni
/// quand l'appelant le ferme avec la fonction retournée. Avec
/// `autoClose: false` (accessibilité), le délai ne le ferme pas : il reste
/// jusqu'à un geste ou jusqu'à `close`.
///
/// [overlay] l'affiche dans cet overlay plutôt que dans celui au-dessus de
/// [context] : pour un widget placé au-dessus du Navigator, qui n'en a pas.
///
/// Retourne la fonction qui le retire tout de suite, sans animation.
VoidCallback showAppSnackBar(
  BuildContext context,
  String message, {
  required SnackBarType type,
  OverlayState? overlay,
  bool isTopSnackBar = false,
  Duration duration = const Duration(seconds: 4),
  String? actionLabel,
  VoidCallback? onAction,
  VoidCallback? onClosed,
  bool autoClose = true,
}) {
  assert(
    (actionLabel == null) == (onAction == null),
    'An action needs both a label and a callback',
  );
  final indicatorColor =
      type == SnackBarType.success ? Colors.green : Colors.red;

  final icon = type == SnackBarType.success
      ? Icons.check_circle_outline
      : Icons.error_outline;

  final overlayState = overlay ?? Overlay.of(context, rootOverlay: true);

  late final OverlayEntry overlayEntry;
  var isRemoved = false;
  void remove() {
    if (!isRemoved) {
      isRemoved = true;
      overlayEntry.remove();
    }
  }

  overlayEntry = OverlayEntry(
    builder: (context) => _AnimatedSnackBar(
      message: message,
      icon: icon,
      iconColor: indicatorColor,
      duration: duration,
      isTop: isTopSnackBar,
      actionLabel: actionLabel,
      onAction: onAction,
      onClosed: onClosed,
      autoClose: autoClose,
      onDismissed: remove,
    ),
  );

  overlayState.insert(overlayEntry);
  return remove;
}

/// Sends an unexpected error shown to the user to Sentry. Replaced in tests.
///
/// `appException` is the [AppException] that wrapped `error`, if any: its
/// status code and technical message go in the event's context.
@visibleForTesting
Future<void> Function(
  Object error,
  StackTrace? stackTrace, {
  AppException? appException,
}) captureUnexpectedError =
    (error, stackTrace, {appException}) => Sentry.captureException(
          error,
          stackTrace: stackTrace,
          withScope: appException == null
              ? null
              : (scope) => scope.setContexts('app_exception', {
                    'status_code': appException.statusCode,
                    'message': appException.message,
                  }),
        ).then<void>((_) {});

/// Whether [error] ends up as the generic message, so it is a bug or a
/// backend refusal (RLS...) that nobody else will report.
bool _isUnexpectedError(Object error) =>
    !(error is AppException && error.userMessageKey != null) &&
    // Expired session and rate limit: expected, not bugs
    !(error is AppException && const [401, 429].contains(error.statusCode)) &&
    // Safety net for social sign-in failures (Safari unavailable and no Google
    // account included): the sign-in screen reports the ones worth it at
    // their own level (and passes reportToSentry: false)
    error is! GoogleSignInException &&
    error is! SignInWithAppleAuthorizationException &&
    !isNetworkError(error) &&
    // A passing gateway error: not worth a report
    !isTransientServerError(error);

/// Reports an unexpected [error] to Sentry, by its original error when an
/// [AppException] wraps it. Sentry is only initialized in release builds:
/// elsewhere this does nothing, and it never throws.
void _reportUnexpectedError(Object error, StackTrace? stackTrace) {
  try {
    final appException = error is AppException ? error : null;
    unawaited(
      captureUnexpectedError(
        appException?.cause ?? error,
        stackTrace,
        appException: appException,
      ).catchError((Object _) {}),
    );
  } catch (_) {
    // Reporting must never break the error display.
  }
}

/// Reports [error] to Sentry like [showGenericError] does, for an error not
/// shown as is (a step that failed after the main one succeeded).
void reportIfUnexpected(Object error, StackTrace? stackTrace) {
  if (_isUnexpectedError(error)) {
    _reportUnexpectedError(error, stackTrace);
  }
}

/// Message shown for [error], the first matching case winning.
String _errorMessageOf(Object? error, AppLocalizations l10n) {
  if (error is AppException) {
    final message = error.userMessageKey?.toLocalizedString(l10n);
    if (message != null) {
      return message;
    }
  }
  if (isSafariUnavailable(error)) {
    return l10n.googleSignInSafariUnavailable;
  }
  if (isGoogleCredentialUnavailable(error)) {
    return l10n.googleSignInNoAccount;
  }
  if (isNetworkError(error)) {
    return l10n.networkError;
  }
  return l10n.genericError;
}

/// Affiche une erreur : si [error] est une [AppException] avec un message
/// reconnu (ex. saisie trop longue), affiche ce message ; si la feuille Google
/// n'a pas pu ouvrir Safari ou qu'Android n'a aucun compte Google, le dit ;
/// si c'est une erreur réseau, invite à vérifier la connexion ; sinon erreur
/// générique, envoyée à Sentry (avec [stackTrace] si l'appelant l'a).
/// [reportToSentry] à false quand l'appelant a déjà signalé l'erreur.
void showGenericError(
  BuildContext context, {
  Object? error,
  StackTrace? stackTrace,
  bool reportToSentry = true,
  bool isTopSnackBar = false,
  Duration duration = const Duration(seconds: 4),
  VoidCallback? onClosed,
}) {
  if (reportToSentry && error != null && _isUnexpectedError(error)) {
    _reportUnexpectedError(error, stackTrace);
  }
  WidgetsBinding.instance.addPostFrameCallback((_) {
    showAppSnackBar(
      context,
      _errorMessageOf(error, context.l10n),
      type: SnackBarType.error,
      isTopSnackBar: isTopSnackBar,
      duration: duration,
      onClosed: onClosed,
    );
  });
}

/// Widget qui gère l'animation d'entrée/sortie et la progress bar du snackbar
class _AnimatedSnackBar extends StatefulWidget {
  const _AnimatedSnackBar({
    required this.message,
    required this.icon,
    required this.iconColor,
    required this.duration,
    required this.isTop,
    required this.onDismissed,
    required this.autoClose,
    this.actionLabel,
    this.onAction,
    this.onClosed,
  });

  final String message;
  final IconData icon;
  final Color iconColor;
  final Duration duration;
  final bool isTop;
  final bool autoClose;
  final VoidCallback? onClosed;
  final VoidCallback onDismissed;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  State<_AnimatedSnackBar> createState() => _AnimatedSnackBarState();
}

class _AnimatedSnackBarState extends State<_AnimatedSnackBar>
    with TickerProviderStateMixin {
  late final AnimationController _slideController;
  late final AnimationController _progressController;
  late final Animation<Offset> _slideAnimation;
  late final Key _dismissibleKey;

  @override
  void initState() {
    super.initState();
    _dismissibleKey = ValueKey(DateTime.now().millisecondsSinceEpoch);

    // Animation d'entrée/sortie
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _slideAnimation = Tween<Offset>(
      begin: Offset(0, widget.isTop ? -1.5 : 1.5),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _slideController,
        curve: Curves.elasticOut,
        reverseCurve: Curves.easeInCubic,
      ),
    );

    // Animation de la progress bar (1.0 -> 0.0)
    _progressController = AnimationController(
      vsync: this,
      duration: widget.duration,
      value: 1,
    );

    // Démarrer les animations
    _slideController.forward();
    if (widget.autoClose) {
      _progressController.reverse().then((_) {
        if (mounted) {
          _notifyClosed();
          _dismiss();
        }
      });
    }
  }

  @override
  void dispose() {
    _slideController.dispose();
    _progressController.dispose();
    super.dispose();
  }

  bool _isClosedNotified = false;

  /// Prévient l'appelant, une seule fois, et jamais après le bouton d'action
  void _notifyClosed() {
    if (_isClosedNotified || _isActionDone) {
      return;
    }
    _isClosedNotified = true;
    widget.onClosed?.call();
  }

  /// Déclenche l'animation de sortie automatique
  void _dismiss() {
    if (!mounted) {
      return;
    }

    _slideController.duration = const Duration(milliseconds: 300);
    _slideController.reverse().then((_) {
      if (mounted) {
        widget.onDismissed();
      }
    });
  }

  /// Gère le dismiss manuel par swipe
  void _handleDismiss(DismissDirection direction) {
    _progressController.stop();
    _notifyClosed();
    widget.onDismissed();
  }

  /// Gère le dismiss manuel par tap
  void _handleTap() {
    _progressController.stop();
    _notifyClosed();
    _dismiss();
  }

  bool _isActionDone = false;

  /// Ferme le snackbar et lance l'action, une seule fois : le bouton reste
  /// visible pendant l'animation de sortie, mais il est trop tard une fois la
  /// fermeture notifiée (l'appelant a déjà agi comme si le bouton n'existait
  /// pas)
  void _handleAction() {
    if (_isActionDone || _isClosedNotified) {
      return;
    }
    // Before closing: the action is not a close without action
    _isActionDone = true;
    _handleTap();
    widget.onAction?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: SafeArea(
        child: Align(
          alignment:
              widget.isTop ? Alignment.topCenter : Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Dismissible(
              key: _dismissibleKey,
              onDismissed: _handleDismiss,
              dismissThresholds: const {
                DismissDirection.startToEnd: 0.3,
                DismissDirection.endToStart: 0.3,
              },
              child: GestureDetector(
                onTap: _handleTap,
                child: SlideTransition(
                  position: _slideAnimation,
                  child: AnimatedBuilder(
                    animation: _progressController,
                    builder: (context, child) => _AppSnackBarContent(
                      message: widget.message,
                      icon: widget.icon,
                      iconColor: widget.iconColor,
                      progress: _progressController.value,
                      actionLabel: widget.actionLabel,
                      onAction: widget.onAction == null ? null : _handleAction,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AppSnackBarContent extends StatelessWidget {
  const _AppSnackBarContent({
    required this.message,
    required this.icon,
    required this.iconColor,
    required this.progress,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final IconData icon;
  final Color iconColor;
  final double progress;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    const radius = 8.0;

    return Semantics(
      // Read out when it appears
      liveRegion: true,
      container: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(radius),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: radius,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Icon(
                    icon,
                    color: iconColor,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      message,
                      style: AppTextStyles.smaller.copyWith(
                        color: Colors.black87,
                        fontWeight: FontWeight.w500,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                  if (actionLabel case final actionLabel?) ...[
                    const SizedBox(width: 8),
                    // The overlay has no Material for the button's ink
                    Material(
                      type: MaterialType.transparency,
                      child: TextButton(
                        onPressed: onAction,
                        child: Text(
                          actionLabel,
                          style: AppTextStyles.smaller.copyWith(
                            color: AppColors.darkGrey,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            ClipRRect(
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(radius),
                bottomRight: Radius.circular(radius),
              ),
              child: Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity().scaledByDouble(-1, -1, 1, 1),
                child: LinearProgressIndicator(
                  value: progress,
                  backgroundColor: Colors.transparent,
                  valueColor: AlwaysStoppedAnimation<Color>(iconColor),
                  minHeight: 3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
