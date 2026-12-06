import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:wishlist/shared/infra/app_update_service.dart';

/// Compile-time switch of the Google Play in-app updates. Off by default, so
/// dev, local runs and tests keep opening the store page. The CD turns it on
/// for the Android release builds:
/// `flutter build appbundle --dart-define=PLAY_IN_APP_UPDATES=true`.
const bool kPlayInAppUpdatesEnabled = bool.fromEnvironment(
  'PLAY_IN_APP_UPDATES',
);

enum AppUpdateMode {
  /// Blocking screen: Play's full-screen flow.
  immediate,

  /// Recommendation dialog: background download, then a restart when the
  /// user chooses it.
  flexible,
}

/// How an in-app update attempt ended.
enum InAppUpdateResult {
  /// The update went through (immediate), or an update downloaded earlier is
  /// installing: the app restarts.
  done,

  /// Flexible: the download is finished, the install waits for the user
  /// ([InAppUpdater.completeUpdate]). Ignored, it is offered again when the
  /// app comes back to the foreground, or at the next session (the
  /// recommendation dialog, whose button installs it).
  downloaded,

  /// Ended without the update, and the store page would not help: the user
  /// closed the Play dialog, or cancelled the download.
  cancelled,

  /// The download failed after the user accepted it: the caller says so, and
  /// can point to the store page.
  failed,

  /// Play cannot update from here (not installed from Play, no update seen by
  /// Play yet, flow refused or failed): the caller opens the store page.
  unavailable,
}

/// Updates the app without leaving it.
abstract class InAppUpdater {
  /// Checks with Play, then runs the [mode] flow. Does not throw.
  Future<InAppUpdateResult> update(AppUpdateMode mode);

  /// Installs the update [update] left [InAppUpdateResult.downloaded]: the app
  /// restarts on the new version. Does not throw.
  void completeUpdate();

  /// Whether Play holds a downloaded update waiting for its install. Google
  /// recommends checking it when the app comes back to the foreground. Does
  /// not throw: false when unknown.
  Future<bool> isUpdateDownloaded();
}

/// Does nothing: the store page fallback is used.
class NoopInAppUpdater implements InAppUpdater {
  const NoopInAppUpdater();

  @override
  Future<InAppUpdateResult> update(AppUpdateMode mode) async =>
      InAppUpdateResult.unavailable;

  @override
  void completeUpdate() {}

  @override
  Future<bool> isUpdateDownloaded() async => false;
}

/// Play install error codes (`InstallErrorCode`) of a device or an install
/// Play cannot update, rather than of a bug: a breadcrumb, no Sentry event.
const _expectedCheckErrors = {
  -3, // ERROR_API_NOT_AVAILABLE: Play Store too old, or missing
  -5, // ERROR_INSTALL_UNAVAILABLE
  -6, // ERROR_INSTALL_NOT_ALLOWED: device state (battery, storage)
  -9, // ERROR_PLAY_STORE_NOT_FOUND
  -10, // ERROR_APP_NOT_OWNED: sideloaded, flutter run, other store
};

/// Plugin error code of a download that failed after the user accepted it.
const _downloadErrorCode = 'Error during installation';

/// Install error code in a Play exception message
/// (`-10: Install Error(-10): The app is not owned...`), if any.
int? _installErrorCode(Object error) {
  final message = error is PlatformException ? error.message : '$error';
  final match = RegExp(r'Install Error\((-?\d+)\)').firstMatch(message ?? '');
  return match == null ? null : int.tryParse(match.group(1)!);
}

/// No user data in there: Play's messages are generic.
String _describe(Object error) => error is PlatformException
    ? 'PlatformException code=${error.code} message=${error.message}'
    : '${error.runtimeType}';

/// Google Play implementation (Android only), on top of `in_app_update`.
class PlayInAppUpdater implements InAppUpdater {
  PlayInAppUpdater({
    AppUpdateReporter report = reportAppUpdateIssue,
    this.checkTimeout = const Duration(seconds: 20),
    this.waitTimeout = const Duration(minutes: 5),
    this.pollInterval = const Duration(seconds: 5),
  }) : _report = report;

  final AppUpdateReporter _report;

  /// The plugin answers `checkForUpdate` from a Play task: if that task never
  /// ends, nothing else would.
  final Duration checkTimeout;

  /// How long the blocking screen waits for a flexible download already
  /// running, before falling back to the store page.
  final Duration waitTimeout;

  /// While a download already running is followed, how often Play is asked
  /// for its state: the plugin's events only start once its listener is
  /// registered, so a download that ended in between would never be heard.
  final Duration pollInterval;

  /// The plugin's install states, listened to once for the updater's
  /// lifetime: the EventChannel keeps a single handler, so a subscription
  /// per flow would orphan the one of the flow before.
  late final Stream<InstallStatus> _statuses = _shareStatuses();

  Stream<InstallStatus> _shareStatuses() {
    // Lives as long as the updater, which lives as long as the app.
    // ignore: close_sinks
    final controller = StreamController<InstallStatus>.broadcast();
    InAppUpdate.installUpdateListener.listen(
      controller.add,
      onError: (Object _) {},
    );
    return controller.stream;
  }

  /// Ends the flexible flow in progress, if any, when another one starts:
  /// the plugin holds a single pending result, so the first flow would never
  /// hear its call answered.
  void Function(InAppUpdateResult)? _endActiveFlow;

  @override
  Future<InAppUpdateResult> update(AppUpdateMode mode) async {
    final AppUpdateInfo info;
    try {
      info = await InAppUpdate.checkForUpdate().timeout(checkTimeout);
    } catch (e) {
      debugPrint('[Wishy InAppUpdate] check failed: $e');
      final code = _installErrorCode(e);
      _report(
        'In-app update check failed: ${_describe(e)}',
        capture: !_expectedCheckErrors.contains(code),
        kind: 'in_app_update_check/${code ?? e.runtimeType}',
      );
      return InAppUpdateResult.unavailable;
    }
    return switch (mode) {
      AppUpdateMode.immediate => _immediate(info),
      AppUpdateMode.flexible => _flexible(info),
    };
  }

  /// Play does not see the update yet (it reaches the devices some time
  /// after the release, while the server policy can be raised at once), or
  /// does not allow this flow: the store page, without a Sentry event.
  InAppUpdateResult _notOffered(AppUpdateMode mode, AppUpdateInfo info) {
    _report(
      'In-app update not offered (${mode.name}): '
      'availability=${info.updateAvailability.name} '
      'immediateAllowed=${info.immediateUpdateAllowed} '
      'flexibleAllowed=${info.flexibleUpdateAllowed}',
      capture: false,
    );
    return InAppUpdateResult.unavailable;
  }

  /// A flexible download is running (started from the recommendation dialog,
  /// maybe in an earlier session): `developerTriggeredUpdateInProgress` covers
  /// it too, but it is not an immediate update to resume.
  bool _flexibleRunning(AppUpdateInfo info) =>
      info.installStatus == InstallStatus.pending ||
      info.installStatus == InstallStatus.downloading;

  Future<InAppUpdateResult> _immediate(AppUpdateInfo info) async {
    // Downloaded by an earlier flexible update: only the install is left.
    if (info.installStatus == InstallStatus.downloaded) {
      return _completeFlexible();
    }
    if (info.installStatus == InstallStatus.installing) {
      return InAppUpdateResult.done;
    }
    final inProgress = info.updateAvailability ==
        UpdateAvailability.developerTriggeredUpdateInProgress;
    // `installStatus` is reported for both types while an update is in
    // progress, so a running download may be an interrupted IMMEDIATE update:
    // when Play allows IMMEDIATE, the same call as the first time attaches to
    // it (as Play recommends). Only when it does not (otherwise it launches
    // nothing and the plugin never answers) is it a flexible download, to
    // wait for before installing it.
    if (!info.immediateUpdateAllowed) {
      if (inProgress && _flexibleRunning(info)) {
        final result = await _flexibleFlow(
          resuming: true,
          timeout: waitTimeout,
        );
        return result == InAppUpdateResult.downloaded
            ? _completeFlexible()
            : result;
      }
      return _notOffered(AppUpdateMode.immediate, info);
    }
    if (!inProgress &&
        info.updateAvailability != UpdateAvailability.updateAvailable) {
      return _notOffered(AppUpdateMode.immediate, info);
    }
    try {
      switch (await InAppUpdate.performImmediateUpdate()) {
        case AppUpdateResult.success:
          return InAppUpdateResult.done;
        case AppUpdateResult.userDeniedUpdate:
          return InAppUpdateResult.cancelled;
        case AppUpdateResult.inAppUpdateFailed:
          _report(
            'In-app update failed (immediate)',
            kind: 'in_app_update_immediate_failed',
          );
          return InAppUpdateResult.unavailable;
      }
    } catch (e) {
      debugPrint('[Wishy InAppUpdate] immediate flow failed: $e');
      _report(
        'In-app update error (immediate): ${_describe(e)}',
        kind: 'in_app_update_immediate_error',
      );
      return InAppUpdateResult.unavailable;
    }
  }

  Future<InAppUpdateResult> _flexible(AppUpdateInfo info) async {
    // Downloaded in an earlier session: only the install is left.
    if (info.installStatus == InstallStatus.downloaded) {
      return _completeFlexible();
    }
    if (info.installStatus == InstallStatus.installing) {
      return InAppUpdateResult.done;
    }
    // Already downloading (the app was closed meanwhile): the download goes
    // on, and the listener the plugin registers in `startFlexibleUpdate` tells
    // when it ends. To check on a device: whether Play shows its consent
    // sheet again for the call.
    if (_flexibleRunning(info)) {
      return _flexibleFlow(resuming: true);
    }
    // An immediate update in progress: its own flow takes over.
    if (info.updateAvailability ==
        UpdateAvailability.developerTriggeredUpdateInProgress) {
      return InAppUpdateResult.cancelled;
    }
    if (info.updateAvailability != UpdateAvailability.updateAvailable ||
        !info.flexibleUpdateAllowed) {
      return _notOffered(AppUpdateMode.flexible, info);
    }
    return _flexibleFlow();
  }

  /// Starts the flexible download and follows it to its end, or, when
  /// [resuming] one already running, only follows it. With a [timeout], gives
  /// up on a download that does not end.
  Future<InAppUpdateResult> _flexibleFlow({
    bool resuming = false,
    Duration? timeout,
  }) async {
    // The plugin's future ends when the download is finished, refused or
    // failed, but never when it is cancelled from the notification: the
    // install state stream tells that one.
    final outcome = Completer<InAppUpdateResult>();
    void finish(InAppUpdateResult result) {
      if (!outcome.isCompleted) {
        outcome.complete(result);
      }
    }

    // A flow still waiting is superseded: it ends cancelled, not hanging.
    _endActiveFlow?.call(InAppUpdateResult.cancelled);
    _endActiveFlow = finish;

    void onStarted(AppUpdateResult result) {
      if (outcome.isCompleted) {
        return;
      }
      switch (result) {
        case AppUpdateResult.success:
          finish(InAppUpdateResult.downloaded);
        case AppUpdateResult.userDeniedUpdate:
          finish(InAppUpdateResult.cancelled);
        case AppUpdateResult.inAppUpdateFailed:
          _report(
            'In-app update failed (flexible)',
            kind: 'in_app_update_flexible_failed',
          );
          finish(InAppUpdateResult.unavailable);
      }
    }

    void onStartError(Object e) {
      debugPrint('[Wishy InAppUpdate] flexible flow failed: $e');
      if (outcome.isCompleted) {
        return;
      }
      // Once the user accepted, opening the store page minutes later would
      // come out of nowhere: the flow just stops.
      final afterConsent =
          e is PlatformException && e.code == _downloadErrorCode;
      _report(
        'In-app update error (flexible): ${_describe(e)}',
        kind: afterConsent
            ? 'in_app_update_download_failed'
            : 'in_app_update_flexible_error',
      );
      finish(
        afterConsent ? InAppUpdateResult.failed : InAppUpdateResult.unavailable,
      );
    }

    final subscription = _statuses.listen(
      (status) {
        if (status == InstallStatus.downloaded) {
          finish(InAppUpdateResult.downloaded);
        } else if (outcome.isCompleted) {
          return;
        } else if (status == InstallStatus.canceled) {
          _report('In-app update download cancelled', capture: false);
          finish(InAppUpdateResult.cancelled);
        } else if (status == InstallStatus.failed) {
          _report(
            'In-app update download failed',
            kind: 'in_app_update_download_failed',
          );
          finish(InAppUpdateResult.failed);
        }
      },
    );
    unawaited(
      InAppUpdate.startFlexibleUpdate().then(onStarted, onError: onStartError),
    );
    // The download may have ended between the check and the plugin's
    // listener: no event would ever say so.
    final poll = resuming
        ? Timer.periodic(pollInterval, (_) async {
            if (!outcome.isCompleted && await isUpdateDownloaded()) {
              finish(InAppUpdateResult.downloaded);
            }
          })
        : null;
    // Downloaded: no restart from here, the user may be typing something.
    // The caller offers it.
    try {
      return await (timeout == null
          ? outcome.future
          : outcome.future.timeout(
              timeout,
              onTimeout: () {
                _report(
                  'In-app update download did not end in time',
                  capture: false,
                );
                return InAppUpdateResult.unavailable;
              },
            ));
    } finally {
      poll?.cancel();
      if (identical(_endActiveFlow, finish)) {
        _endActiveFlow = null;
      }
      await subscription.cancel();
    }
  }

  @override
  void completeUpdate() => _completeFlexible();

  @override
  Future<bool> isUpdateDownloaded() async {
    try {
      final info = await InAppUpdate.checkForUpdate().timeout(checkTimeout);
      return info.installStatus == InstallStatus.downloaded;
    } catch (_) {
      return false;
    }
  }

  /// Installs the downloaded update: Play restarts the app on the new
  /// version. The plugin never answers this call, so it is not awaited.
  InAppUpdateResult _completeFlexible() {
    unawaited(
      InAppUpdate.completeFlexibleUpdate().catchError((Object e) {
        debugPrint('[Wishy InAppUpdate] install failed: $e');
        _report(
          'In-app update install failed (flexible): ${_describe(e)}',
          kind: 'in_app_update_complete_error',
        );
      }),
    );
    return InAppUpdateResult.done;
  }
}

/// Whether the in-app updates are on. Overridable in tests.
final playInAppUpdatesEnabledProvider = Provider<bool>(
  (ref) => kPlayInAppUpdatesEnabled,
);

/// The updater to use: Play on Android when the switch is on, a no-op
/// otherwise (iOS, dev and local builds). Overridable in tests.
final inAppUpdaterProvider = Provider<InAppUpdater>((ref) {
  final isAndroid = ref.watch(appUpdatePlatformProvider) == 'android';
  if (ref.watch(playInAppUpdatesEnabledProvider) && isAndroid) {
    return PlayInAppUpdater();
  }
  return const NoopInAppUpdater();
});

/// Runs the "Mettre à jour" action: the Play in-app flow when possible,
/// otherwise [openStore] with the server's `update_url`. Never throws, and a
/// cancelled Play flow does not open the store (the wall stays, if any).
/// Returns how the flow ended: on [InAppUpdateResult.downloaded], the caller
/// offers the restart, on [InAppUpdateResult.failed] (flexible) it says so.
Future<InAppUpdateResult> runAppUpdate({
  required InAppUpdater updater,
  required AppUpdateMode mode,
  required VoidCallback? openStore,
  AppUpdateReporter report = reportAppUpdateIssue,
}) async {
  var result = InAppUpdateResult.unavailable;
  try {
    result = await updater.update(mode);
  } catch (e) {
    debugPrint('[Wishy InAppUpdate] failed, falling back to the store: $e');
    report(
      'In-app update error: ${_describe(e)}',
      kind: 'in_app_update_unexpected',
    );
  }
  // The blocking screen has no snack-bar to say a download failed: the store
  // page is its way out.
  if (result == InAppUpdateResult.unavailable ||
      (result == InAppUpdateResult.failed && mode == AppUpdateMode.immediate)) {
    openStore?.call();
  }
  return result;
}
