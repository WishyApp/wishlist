import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/app/version_gate/app_update_required_screen.dart';
import 'package:wishlist/app/version_gate/update_text_variant.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/shared/infra/app_update_service.dart';
import 'package:wishlist/shared/infra/in_app_updater.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/theme/text_styles.dart';
import 'package:wishlist/shared/utils/app_snackbar.dart';
import 'package:wishlist/shared/widgets/dialogs/app_dialog.dart';

/// Wraps the whole app (see `MaterialApp.router`'s builder, so it covers the
/// sign in screens too) and applies the server's version policy:
///
/// - older than the minimum: [AppUpdateRequiredScreen] replaces the app. The
///   child is not built, so there is no navigation behind it. The system back
///   button is left alone: the router has no Navigator left to pop, nobody
///   handles it and the app exits, as from any root screen.
/// - older than the recommended version: a dialog, once per app session.
///
/// A flexible update downloaded in the background does not restart the app on
/// its own: a snack-bar offers the restart.
///
/// The policy is read at launch and each time the app comes back to the
/// foreground.
class AppVersionGate extends ConsumerStatefulWidget {
  const AppVersionGate({
    super.key,
    required this.child,
    required this.navigatorKey,
  });

  final Widget child;

  /// Key of the router's Navigator, which shows the recommendation dialog.
  final GlobalKey<NavigatorState> navigatorKey;

  @override
  ConsumerState<AppVersionGate> createState() => _AppVersionGateState();
}

class _AppVersionGateState extends ConsumerState<AppVersionGate>
    with WidgetsBindingObserver {
  bool _recommendationShown = false;

  /// The popup's flexible flow runs, until the download ends (minutes). Apart
  /// from [_wallUpdating]: the wall may show while it runs, and its button
  /// must not wait for a download.
  bool _flexibleUpdating = false;

  /// The wall's immediate flow runs: a second tap would start another one.
  bool _wallUpdating = false;

  /// A flexible download finished and its restart was offered: offered again
  /// on resume if Play still holds it (the snack-bar may have been dismissed).
  bool _restartPending = false;

  /// Removes the restart snack-bar currently shown.
  VoidCallback? _closeRestartSnackBar;

  /// Route of the recommendation dialog, to remove it and nothing else.
  Route<void>? _dialogRoute;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _check(force: true));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_check().then((_) => _reofferRestart()));
    }
  }

  Future<void> _check({bool force = false}) async {
    if (!mounted) {
      return;
    }
    await ref.read(appUpdateProvider.notifier).check(force: force);
    if (mounted) {
      _showRecommendation();
    }
  }

  void _openStore(String url) {
    ref.read(appUpdateUrlLauncherProvider)(url);
  }

  /// Play in-app update when available (Android, switch on), else the store
  /// page. Ignored while a flow of the same kind runs (a fast double tap). A
  /// flexible flow runs until the download ends, which can take minutes: it
  /// does not hold the wall's button.
  Future<void> _update(AppUpdateMode mode, String? url) async {
    final isWall = mode == AppUpdateMode.immediate;
    if (isWall ? _wallUpdating : _flexibleUpdating) {
      return;
    }
    setState(() {
      if (isWall) {
        _wallUpdating = true;
      } else {
        _flexibleUpdating = true;
      }
    });
    final updater = ref.read(inAppUpdaterProvider);
    final result = await runAppUpdate(
      updater: updater,
      mode: mode,
      openStore: url == null ? null : () => _openStore(url),
    );
    if (!mounted) {
      return;
    }
    setState(() {
      if (isWall) {
        _wallUpdating = false;
      } else {
        _flexibleUpdating = false;
      }
    });
    switch (result) {
      case InAppUpdateResult.downloaded:
        _restartPending = true;
        _offerRestart(updater);
      case InAppUpdateResult.failed:
        _showDownloadFailed(url);
      case InAppUpdateResult.done ||
            InAppUpdateResult.cancelled ||
            InAppUpdateResult.unavailable:
        break;
    }
  }

  /// Download finished: the restart is the user's call (they may be typing
  /// something), from a snack-bar that stays until they act on it or dismiss
  /// it, over whatever screen is open. Dismissed, it comes back when the app
  /// returns to the foreground, and the next session's dialog installs the
  /// update. Not shown over the wall (no Navigator, hence no overlay): its
  /// button installs it.
  void _offerRestart(InAppUpdater updater) {
    final navigator = widget.navigatorKey.currentState;
    final overlay = navigator?.overlay;
    if (navigator == null || overlay == null) {
      return;
    }
    _closeRestartSnackBar?.call();
    final l10n = navigator.context.l10n;
    _closeRestartSnackBar = showAppSnackBar(
      navigator.context,
      l10n.updateReadyMessage,
      type: SnackBarType.success,
      overlay: overlay,
      autoClose: false,
      actionLabel: l10n.updateRestartButton,
      onAction: () {
        _restartPending = false;
        updater.completeUpdate();
      },
    );
  }

  /// Back in the foreground with a restart offered earlier: if Play still
  /// holds the downloaded update, offers it again.
  Future<void> _reofferRestart() async {
    if (!_restartPending || !mounted) {
      return;
    }
    final updater = ref.read(inAppUpdaterProvider);
    final downloaded = await updater.isUpdateDownloaded();
    if (!mounted) {
      return;
    }
    if (!downloaded) {
      _restartPending = false;
      return;
    }
    _offerRestart(updater);
  }

  /// The download failed after the user accepted it: says so, with a way to
  /// the store page when the server gave one.
  void _showDownloadFailed(String? url) {
    final navigator = widget.navigatorKey.currentState;
    final overlay = navigator?.overlay;
    if (navigator == null || overlay == null) {
      return;
    }
    final l10n = navigator.context.l10n;
    showAppSnackBar(
      navigator.context,
      l10n.updateDownloadFailedMessage,
      type: SnackBarType.error,
      overlay: overlay,
      actionLabel: url == null ? null : l10n.updateOpenStoreButton,
      onAction: url == null ? null : () => _openStore(url),
    );
  }

  /// Once per app session, over the router's Navigator (this widget is above
  /// it, so its own context cannot show a dialog). Skipped silently while that
  /// Navigator does not exist yet: the next check tries again.
  void _showRecommendation() {
    final decision = ref.read(appUpdateProvider);
    final context = widget.navigatorKey.currentContext;
    if (decision.status != AppUpdateStatus.recommended ||
        _recommendationShown ||
        (_dialogRoute?.isActive ?? false) ||
        context == null) {
      return;
    }
    _recommendationShown = true;

    final l10n = context.l10n;
    final url = decision.updateUrl;
    final description = switch (UpdateTextVariant.of(
      hasLink: url != null,
      platform: ref.read(appUpdatePlatformProvider),
    )) {
      UpdateTextVariant.iosStore => l10n.updateAvailableNoLinkIosMessage,
      UpdateTextVariant.androidStore =>
        l10n.updateAvailableNoLinkAndroidMessage,
      UpdateTextVariant.generic => l10n.updateAvailableMessage,
    };

    unawaited(
      showAppDialog(
        context,
        title: l10n.updateAvailableTitle,
        content: Builder(
          builder: (dialogContext) {
            // The only way to get the route showAppDialog pushes
            _dialogRoute = ModalRoute.of(dialogContext) as Route<void>?;
            return Text(
              description,
              style: AppTextStyles.small.copyWith(color: AppColors.makara),
            );
          },
        ),
        confirmButtonLabel: l10n.updateButton,
        cancelButtonLabel: l10n.updateLaterButton,
        onCancel: () {},
        // No confirm button without a store page. Not awaited: the dialog
        // closes while the download runs.
        onConfirm: url == null
            ? null
            : () async => unawaited(_update(AppUpdateMode.flexible, url)),
      ),
    );
  }

  /// Removes the dialog's own route: a page opened above it (a share, a
  /// deep link) stays, and a dialog already gone is not "closed" again, which
  /// would pop a real page.
  void _closeDialog() {
    final route = _dialogRoute;
    _dialogRoute = null;
    if (route != null && route.isActive) {
      route.navigator?.removeRoute(route);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(appUpdateProvider, (_, decision) {
      switch (decision.status) {
        case AppUpdateStatus.required:
          // The wall replaces the app, Navigator and dialog route included:
          // nothing to remove.
          _dialogRoute = null;
        case AppUpdateStatus.upToDate:
          _closeDialog();
        case AppUpdateStatus.recommended:
          break;
      }
    });

    final decision = ref.watch(appUpdateProvider);
    if (decision.status == AppUpdateStatus.required) {
      final url = decision.updateUrl;
      return AppUpdateRequiredScreen(
        platform: ref.read(appUpdatePlatformProvider),
        isUpdating: _wallUpdating,
        onUpdate: url == null
            ? null
            : () => unawaited(_update(AppUpdateMode.immediate, url)),
      );
    }
    return widget.child;
  }
}
