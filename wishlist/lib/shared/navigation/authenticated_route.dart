import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlist/shared/infra/current_user_id_provider.dart';
import 'package:wishlist/shared/infra/supabase_client_provider.dart';

/// Base of every route that needs a session (all but auth, forgot password and
/// reset password, which the router redirect lets through without one).
///
/// On sign-out the session is cleared before go_router's redirect lands, so
/// the current screen can rebuild once without a user. Anything it reads
/// through `currentUserNonNull` there would throw a 401. [SessionGuard] builds
/// nothing of the route in that case: [buildScreen] is not even called.
///
/// The router redirect also keeps a user without a pseudo (no profile yet) on
/// the pseudo step, but go_router does not run it on a pop: [SessionGuard]
/// builds nothing of a route that [requiresPseudo] for such a user and asks
/// the router to run its redirect again.
///
/// Subclasses implement [buildScreen] instead of `build`.
abstract class AuthenticatedRoute extends GoRouteData {
  /// Whether the user needs a pseudo (so a profile) to see this route: all of
  /// them but the pseudo step itself.
  bool get requiresPseudo => true;

  @override
  Widget build(BuildContext context, GoRouterState state) => SessionGuard(
        requiresPseudo: requiresPseudo,
        builder: () => buildScreen(context, state),
      );

  Widget buildScreen(BuildContext context, GoRouterState state);
}

/// Whether [user] has picked a pseudo, as the router redirect tells it: the
/// `pseudo` key of the metadata, set by the database with the profile.
bool hasPseudo(User user) => user.userMetadata?.containsKey('pseudo') ?? false;

/// Shows what [builder] returns only while there is a session, an empty page
/// otherwise.
///
/// Two conditions must hold, because they do not flip at the same time on
/// sign-out (gotrue clears `currentUser`, then awaits its storage, then emits
/// `signedOut`):
/// - `currentUserIdProvider` is not null: the guard rebuilds when it changes;
/// - `auth.currentUser` is not null, read live at build time: covers a rebuild
///   of the guard in the window where the provider has not caught up yet.
///
/// When the session goes away, popups of the root navigator (dialogs, bottom
/// sheets) are closed once: they were opened by the screen being removed and
/// hold its `ref`. Pages are not popups, so this does not interfere with the
/// router's redirect.
///
/// With [requiresPseudo], a user without a pseudo gets an empty page too, and
/// the router runs its redirect again (once), which leads to the pseudo step.
class SessionGuard extends ConsumerStatefulWidget {
  const SessionGuard({
    required this.builder,
    this.requiresPseudo = false,
    super.key,
  });

  final Widget Function() builder;
  final bool requiresPseudo;

  @override
  ConsumerState<SessionGuard> createState() => _SessionGuardState();
}

class _SessionGuardState extends ConsumerState<SessionGuard> {
  bool _popupsClosed = false;
  bool _redirectRequested = false;

  @override
  Widget build(BuildContext context) {
    final hasUserId = ref.watch(currentUserIdProvider) != null;
    final liveUser = ref.read(supabaseClientProvider).auth.currentUser;

    if (hasUserId && liveUser != null) {
      _popupsClosed = false;
      // Only currentUserIdProvider is watched, not the metadata: losing the
      // pseudo without changing user does not happen today (the database sets
      // it with the profile, which is never deleted alone), so a route is not
      // rebuilt for that. A pop rebuilds it (ModalRoute), which is the case.
      if (widget.requiresPseudo && !hasPseudo(liveUser)) {
        return _emptyAndRedirect();
      }
      _redirectRequested = false;
      return widget.builder();
    }

    if (!_popupsClosed) {
      _popupsClosed = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        Navigator.of(context, rootNavigator: true)
            .popUntil((route) => route is! PopupRoute);
      });
    }
    return const Scaffold();
  }

  /// Reached by a pop (Android back, iOS edge swipe) onto a route the redirect
  /// would not let a user without a pseudo see: it sends them to the pseudo
  /// step when run again. Only once the route is on top (a pop makes it so,
  /// and rebuilds it): below another one, the redirect would keep things as
  /// they are.
  Widget _emptyAndRedirect() {
    final isCurrent = ModalRoute.isCurrentOf(context) ?? true;
    if (!isCurrent) {
      _redirectRequested = false;
    } else if (!_redirectRequested) {
      _redirectRequested = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          GoRouter.maybeOf(context)?.refresh();
        }
      });
    }
    return const Scaffold();
  }
}
