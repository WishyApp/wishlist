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
  /// ([InAppUpdater.completeUpdate]). Ignored, it is installed the next time
  /// they tap "Mettre à jour".
  downloaded,

  /// Ended without the update, and the store page would not help: the user
  /// closed the Play dialog, or the download stopped after they accepted it.
  cancelled,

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
}

/// Does nothing: the store page fallback is used.
class NoopInAppUpdater implements InAppUpdater {
  const NoopInAppUpdater();

  @override
  Future<InAppUpdateResult> update(AppUpdateMode mode) async =>
      InAppUpdateResult.unavailable;

  @override
  void completeUpdate() {}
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
  const PlayInAppUpdater({AppUpdateReporter report = reportAppUpdateIssue})
      : _report = report;

  final AppUpdateReporter _report;

  @override
  Future<InAppUpdateResult> update(AppUpdateMode mode) async {
    final AppUpdateInfo info;
    try {
      info = await InAppUpdate.checkForUpdate();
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

  Future<InAppUpdateResult> _immediate(AppUpdateInfo info) async {
    // Downloaded by an earlier flexible update: only the install is left.
    if (info.installStatus == InstallStatus.downloaded) {
      return _completeFlexible();
    }
    // An immediate update interrupted (app killed) is resumed by the same
    // call, as Play recommends.
    final resumable = info.updateAvailability ==
        UpdateAvailability.developerTriggeredUpdateInProgress;
    final available =
        info.updateAvailability == UpdateAvailability.updateAvailable &&
            info.immediateUpdateAllowed;
    if (!resumable && !available) {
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
    // Already downloading: nothing to start, nor to open.
    if (info.updateAvailability ==
        UpdateAvailability.developerTriggeredUpdateInProgress) {
      return InAppUpdateResult.cancelled;
    }
    if (info.updateAvailability != UpdateAvailability.updateAvailable ||
        !info.flexibleUpdateAllowed) {
      return _notOffered(AppUpdateMode.flexible, info);
    }

    // The plugin's future ends when the download is finished, refused or
    // failed, but never when it is cancelled from the notification: the
    // install state stream tells that one.
    final outcome = Completer<InAppUpdateResult>();
    void finish(InAppUpdateResult result) {
      if (!outcome.isCompleted) {
        outcome.complete(result);
      }
    }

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
        afterConsent
            ? InAppUpdateResult.cancelled
            : InAppUpdateResult.unavailable,
      );
    }

    final subscription = InAppUpdate.installUpdateListener.listen(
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
          finish(InAppUpdateResult.cancelled);
        }
      },
      onError: (Object _) {},
    );
    unawaited(
      InAppUpdate.startFlexibleUpdate().then(onStarted, onError: onStartError),
    );
    // Downloaded: no restart from here, the user may be typing something.
    // The caller offers it.
    try {
      return await outcome.future;
    } finally {
      await subscription.cancel();
    }
  }

  @override
  void completeUpdate() => _completeFlexible();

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
    return const PlayInAppUpdater();
  }
  return const NoopInAppUpdater();
});

/// Runs the "Mettre à jour" action: the Play in-app flow when possible,
/// otherwise [openStore] with the server's `update_url`. Never throws, and a
/// cancelled Play flow does not open the store (the wall stays, if any).
/// Returns how the flow ended: on [InAppUpdateResult.downloaded], the caller
/// offers the restart.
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
  if (result == InAppUpdateResult.unavailable) {
    openStore?.call();
  }
  return result;
}
