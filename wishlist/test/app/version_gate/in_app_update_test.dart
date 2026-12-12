import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:wishlist/app/version_gate/app_version_gate.dart';
import 'package:wishlist/shared/infra/app_info_provider.dart';
import 'package:wishlist/shared/infra/app_update_service.dart';
import 'package:wishlist/shared/infra/in_app_updater.dart';
import 'package:wishlist/shared/infra/no_retry.dart';
import 'package:wishlist/shared/infra/repositories/app_version/app_version_repository.dart';
import 'package:wishlist/shared/infra/repositories/app_version/app_version_repository_provider.dart';
import 'package:wishlist/shared/models/app_version_policy.dart';
import 'package:wishlist/shared/theme/widgets/buttons.dart';

import '../../fixtures/override_utils.dart';
import '../../pump_app.dart';

class _FakeUpdater implements InAppUpdater {
  _FakeUpdater({
    this.resultFor = const {},
    this.result = InAppUpdateResult.done,
    this.error,
    this.until,
    this.stillDownloaded = true,
  });

  /// What Play says on resume.
  bool stillDownloaded;

  final InAppUpdateResult result;

  /// Per mode, over [result].
  final Map<AppUpdateMode, InAppUpdateResult> resultFor;
  final Exception? error;

  /// When set, the flow runs until it completes (Play's screen is up).
  final Future<void>? until;
  final modes = <AppUpdateMode>[];
  int completed = 0;
  int downloadedChecks = 0;

  @override
  Future<bool> isUpdateDownloaded() async {
    downloadedChecks++;
    return stillDownloaded;
  }

  @override
  Future<InAppUpdateResult> update(AppUpdateMode mode) async {
    modes.add(mode);
    final gate = _gates[mode];
    if (gate != null) {
      await gate.future;
    } else {
      await until;
    }
    final error = this.error;
    if (error != null) {
      throw error;
    }
    return resultFor[mode] ?? result;
  }

  /// Holds the flow of [mode] until the returned completer completes.
  Completer<void> hold(AppUpdateMode mode) => _gates[mode] = Completer<void>();
  final _gates = <AppUpdateMode, Completer<void>>{};

  @override
  void completeUpdate() => completed++;
}

class _FakeRepository implements AppVersionRepository {
  _FakeRepository(this.policy);
  AppVersionPolicy policy;

  @override
  Future<AppVersionPolicy?> getPolicy(String platform) async => policy;
}

const _url = 'https://example.com/store';
const _required = AppVersionPolicy(
  minVersion: '0.3.0',
  recommendedVersion: '0.3.0',
  updateUrl: _url,
);
const _recommended = AppVersionPolicy(
  minVersion: '0.1.0',
  recommendedVersion: '0.3.0',
  updateUrl: _url,
);

Future<void> _pumpGate(
  WidgetTester tester,
  AppVersionPolicy policy,
  _FakeUpdater updater,
  List<String> opened, {
  _FakeRepository? repository,
}) async {
  // As in app.dart: builder of MaterialApp.router, above the Navigator that
  // shows the recommendation dialog.
  final navigatorKey = GlobalKey<NavigatorState>();
  await tester.pumpRouterApp(
    '/',
    navigatorKey: navigatorKey,
    routes: [GoRoute(path: '/', builder: (_, __) => const Scaffold())],
    overrides: [
      appVersionRepositoryProvider.overrideWithValue(
        repository ?? _FakeRepository(policy),
      ),
      appUpdatePlatformProvider.overrideWithValue('android'),
      inAppUpdaterProvider.overrideWithValue(updater),
      appInfoProvider.overrideWith(
        (ref) async => PackageInfo(
          appName: 'Wishy',
          packageName: 'com.example.wishlist',
          version: '0.2.0',
          buildNumber: '1',
        ),
      ),
      appUpdateUrlLauncherProvider.overrideWithValue(
        (url) async => opened.add(url),
      ),
    ],
    builder: (context, child) =>
        AppVersionGate(navigatorKey: navigatorKey, child: child!),
  );
  // Post-frame check, then the repository future
  await tester.pump();
  await tester.pump();
  await tester.pumpAndSettle();
}

/// What the Play plugin answers, through its platform channels.
class _FakePlay {
  _FakePlay({
    this.availability = UpdateAvailability.updateAvailable,
    this.installStatus = InstallStatus.unknown,
    this.immediateAllowed = true,
    this.flexibleAllowed = true,
    this.checkError,
    this.immediateError,
    this.flexibleError,
    this.flexibleEvents = const [InstallStatus.downloaded],
    this.flexibleFinishes = true,
    this.statusAfterFirstCheck,
  });

  /// What the checks after the first one report.
  final InstallStatus? statusAfterFirstCheck;
  static _FakePlay? _current;

  final UpdateAvailability availability;
  final InstallStatus installStatus;
  final bool immediateAllowed;
  final bool flexibleAllowed;
  final PlatformException? checkError;
  final PlatformException? immediateError;
  final PlatformException? flexibleError;

  /// Install states sent while the flexible download runs.
  final List<InstallStatus> flexibleEvents;

  /// False: the plugin never answers startFlexibleUpdate (a download
  /// cancelled from the notification).
  final bool flexibleFinishes;

  final calls = <String>[];
  MockStreamHandlerEventSink? _sink;

  static const _methods = MethodChannel('de.ffuf.in_app_update/methods');
  static const _events = EventChannel('de.ffuf.in_app_update/stateEvents');

  void install() {
    _current = this;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_methods, _handle);
    messenger.setMockStreamHandler(
      _events,
      MockStreamHandler.inline(
        onListen: (_, sink) => _sink = sink,
        onCancel: (_) => _sink = null,
      ),
    );
    addTearDown(() {
      messenger
        ..setMockMethodCallHandler(_methods, null)
        ..setMockStreamHandler(_events, null);
    });
  }

  Future<Object?> _handle(MethodCall call) async {
    calls.add(call.method);
    switch (call.method) {
      case 'checkForUpdate':
        final error = checkError;
        if (error != null) {
          throw error;
        }
        return {
          'updateAvailability': availability.value,
          'immediateAllowed': immediateAllowed,
          'immediateAllowedPreconditions': <int>[],
          'flexibleAllowed': flexibleAllowed,
          'flexibleAllowedPreconditions': <int>[],
          'availableVersionCode': 19,
          'installStatus': (calls.where((c) => c == 'checkForUpdate').length > 1
                  ? statusAfterFirstCheck ?? installStatus
                  : installStatus)
              .value,
          'packageName': 'com.raphtang.wishy',
          'clientVersionStalenessDays': 1,
          'updatePriority': 0,
        };
      case 'performImmediateUpdate':
        final error = immediateError;
        if (error != null) {
          throw error;
        }
        return null;
      case 'startFlexibleUpdate':
        for (final status in flexibleEvents) {
          _sink?.success(status.value);
        }
        final error = flexibleError;
        if (error != null) {
          throw error;
        }
        if (!flexibleFinishes) {
          // Never answered: the call stays pending.
          return Completer<Object?>().future;
        }
        return null;
      case 'completeFlexibleUpdate':
        // The plugin never answers it either: the app restarts.
        return Completer<Object?>().future;
    }
    return null;
  }
}

class _Report {
  _Report(this.message, {required this.capture, this.kind});
  final String message;
  final bool capture;
  final String? kind;

  @override
  String toString() => '$message (capture: $capture, kind: $kind)';
}

PlatformException _taskFailure(int code) => PlatformException(
      code: 'TASK_FAILURE',
      message: '$code: Install Error($code): Play said no.',
    );

void main() {
  group('blocking screen', () {
    testWidgets('runs the immediate flow, no store page', (tester) async {
      final updater = _FakeUpdater();
      final opened = <String>[];
      await _pumpGate(tester, _required, updater, opened);

      await tester.tap(find.byType(PrimaryButton));
      await tester.pump();

      expect(updater.modes, [AppUpdateMode.immediate]);
      expect(opened, isEmpty);
    });

    testWidgets('a cancelled flow stays on the wall, no store page',
        (tester) async {
      final updater = _FakeUpdater(result: InAppUpdateResult.cancelled);
      final opened = <String>[];
      await _pumpGate(tester, _required, updater, opened);

      await tester.tap(find.byType(PrimaryButton));
      await tester.pump();

      expect(updater.modes, [AppUpdateMode.immediate]);
      expect(opened, isEmpty);
      expect(find.byType(PrimaryButton), findsOneWidget);
    });

    testWidgets('a double tap starts one flow, the button waits for it',
        (tester) async {
      final flow = Completer<void>();
      final updater = _FakeUpdater(
        result: InAppUpdateResult.cancelled,
        until: flow.future,
      );
      await _pumpGate(tester, _required, updater, []);

      // No frame in between: the button is still enabled for the second one
      await tester.tap(find.byType(PrimaryButton));
      await tester.tap(find.byType(PrimaryButton));
      await tester.pump();

      expect(updater.modes, [AppUpdateMode.immediate]);
      expect(
        tester.widget<PrimaryButton>(find.byType(PrimaryButton)).isLoading,
        isTrue,
      );

      flow.complete();
      await tester.pump();
      await tester.pump();

      expect(
        tester.widget<PrimaryButton>(find.byType(PrimaryButton)).isLoading,
        isFalse,
      );
      await tester.tap(find.byType(PrimaryButton));
      await tester.pump();
      expect(updater.modes, hasLength(2));
    });

    testWidgets(
        'a flexible download running does not hold the wall: its button '
        'neither spins nor ignores taps', (tester) async {
      final updater = _FakeUpdater(
        resultFor: {AppUpdateMode.immediate: InAppUpdateResult.cancelled},
      );
      final flexible = updater.hold(AppUpdateMode.flexible);
      // Recommended at first: the user accepts the popup, the download runs
      final repository = _FakeRepository(_recommended);
      await _pumpGate(
        tester,
        _recommended,
        updater,
        [],
        repository: repository,
      );
      await tester.tap(find.byType(PrimaryButton));
      await tester.pumpAndSettle();
      expect(updater.modes, [AppUpdateMode.flexible]);

      // The policy is raised while it runs
      repository.policy = _required;
      final container = ProviderScope.containerOf(
        tester.element(find.byType(AppVersionGate)),
      );
      await container.read(appUpdateProvider.notifier).check(force: true);
      await tester.pumpAndSettle();

      final button = find.byType(PrimaryButton);
      expect(tester.widget<PrimaryButton>(button).isLoading, isFalse);
      await tester.tap(button);
      await tester.pump();
      expect(updater.modes, [AppUpdateMode.flexible, AppUpdateMode.immediate]);

      flexible.complete();
      await tester.pumpAndSettle();
    });

    for (final entry in {
      'Play cannot update': _FakeUpdater(
        result: InAppUpdateResult.unavailable,
      ),
      'the updater throws': _FakeUpdater(error: Exception('boom')),
    }.entries) {
      testWidgets('falls back to the url when ${entry.key}', (tester) async {
        final opened = <String>[];
        await _pumpGate(tester, _required, entry.value, opened);

        await tester.tap(find.byType(PrimaryButton));
        await tester.pump();

        expect(opened, [_url]);
        expect(find.byType(PrimaryButton), findsOneWidget);
      });
    }
  });

  group('recommendation dialog', () {
    testWidgets('runs the flexible flow, no store page', (tester) async {
      final updater = _FakeUpdater();
      final opened = <String>[];
      await _pumpGate(tester, _recommended, updater, opened);

      await tester.tap(find.byType(PrimaryButton));
      await tester.pumpAndSettle();

      expect(updater.modes, [AppUpdateMode.flexible]);
      expect(opened, isEmpty);
    });

    testWidgets('falls back to the url when Play cannot update',
        (tester) async {
      final opened = <String>[];
      await _pumpGate(
        tester,
        _recommended,
        _FakeUpdater(result: InAppUpdateResult.unavailable),
        opened,
      );

      await tester.tap(find.byType(PrimaryButton));
      await tester.pumpAndSettle();

      expect(opened, [_url]);
    });

    testWidgets('a double tap starts one flow', (tester) async {
      final flow = Completer<void>();
      final updater = _FakeUpdater(until: flow.future);
      await _pumpGate(tester, _recommended, updater, []);

      // No frame in between: the button is still enabled for the second one
      await tester.tap(find.byType(PrimaryButton));
      await tester.tap(find.byType(PrimaryButton));
      await tester.pumpAndSettle();

      expect(updater.modes, [AppUpdateMode.flexible]);
      flow.complete();
      await tester.pumpAndSettle();
    });

    testWidgets(
        'download finished: no restart, a snack-bar offers it until '
        'acted on', (tester) async {
      final flow = Completer<void>();
      final updater = _FakeUpdater(
        result: InAppUpdateResult.downloaded,
        until: flow.future,
      );
      await _pumpGate(tester, _recommended, updater, []);

      await tester.tap(find.byType(PrimaryButton));
      await tester.pumpAndSettle();
      // The dialog is gone while the download runs
      expect(find.byType(PrimaryButton), findsNothing);
      expect(find.text('Mise à jour prête'), findsNothing);

      flow.complete();
      await tester.pumpAndSettle();

      expect(find.text('Mise à jour prête'), findsOneWidget);
      expect(updater.completed, 0);

      // Stays: no auto close
      await tester.pump(const Duration(minutes: 1));
      await tester.pumpAndSettle();
      expect(find.text('Mise à jour prête'), findsOneWidget);
      expect(updater.completed, 0);

      await tester.tap(find.text('Redémarrer'));
      await tester.pumpAndSettle();

      expect(updater.completed, 1);
      expect(find.text('Mise à jour prête'), findsNothing);
    });

    testWidgets(
        'snack-bar dismissed: nothing installed, offered again on resume '
        'while Play holds the download', (tester) async {
      final updater = _FakeUpdater(result: InAppUpdateResult.downloaded);
      await _pumpGate(tester, _recommended, updater, []);

      await tester.tap(find.byType(PrimaryButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mise à jour prête'));
      await tester.pumpAndSettle();

      expect(find.text('Mise à jour prête'), findsNothing);
      expect(updater.completed, 0);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(updater.downloadedChecks, 1);
      expect(find.text('Mise à jour prête'), findsOneWidget);
      // Not stacked on a second resume
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('Mise à jour prête'), findsOneWidget);

      await tester.tap(find.text('Redémarrer'));
      await tester.pumpAndSettle();
      expect(updater.completed, 1);

      // Acted on: no more checks
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(updater.downloadedChecks, 2);
    });

    testWidgets('resume: Play no longer holds the download, no snack-bar',
        (tester) async {
      final updater = _FakeUpdater(
        result: InAppUpdateResult.downloaded,
        stillDownloaded: false,
      );
      await _pumpGate(tester, _recommended, updater, []);

      await tester.tap(find.byType(PrimaryButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mise à jour prête'));
      await tester.pumpAndSettle();

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(updater.downloadedChecks, 1);
      expect(find.text('Mise à jour prête'), findsNothing);
    });

    testWidgets('download failed: an error snack-bar, with the store page',
        (tester) async {
      final updater = _FakeUpdater(result: InAppUpdateResult.failed);
      final opened = <String>[];
      await _pumpGate(tester, _recommended, updater, opened);

      await tester.tap(find.byType(PrimaryButton));
      // The snack-bar closes by itself: no settling
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(
        find.text('Le téléchargement de la mise à jour a échoué'),
        findsOneWidget,
      );
      expect(opened, isEmpty);

      await tester.tap(find.text('Ouvrir le Play Store'));
      await tester.pumpAndSettle();
      expect(opened, [_url]);
    });

    testWidgets('cancelled download: no snack-bar', (tester) async {
      final updater = _FakeUpdater(result: InAppUpdateResult.cancelled);
      await _pumpGate(tester, _recommended, updater, []);

      await tester.tap(find.byType(PrimaryButton));
      await tester.pumpAndSettle();

      expect(find.text('Mise à jour prête'), findsNothing);
      expect(
        find.text('Le téléchargement de la mise à jour a échoué'),
        findsNothing,
      );
    });
  });

  group('runAppUpdate', () {
    test('returns how the flow ended, no store page when downloaded', () async {
      var opened = 0;
      final result = await runAppUpdate(
        updater: _FakeUpdater(result: InAppUpdateResult.downloaded),
        mode: AppUpdateMode.flexible,
        openStore: () => opened++,
      );
      expect(result, InAppUpdateResult.downloaded);
      expect(opened, 0);
    });

    test('failed: no store page for the dialog, the wall opens it', () async {
      var opened = 0;
      for (final mode in AppUpdateMode.values) {
        final result = await runAppUpdate(
          updater: _FakeUpdater(result: InAppUpdateResult.failed),
          mode: mode,
          openStore: () => opened++,
        );
        expect(result, InAppUpdateResult.failed);
      }
      expect(opened, 1);
    });

    test('no-op updater (switch off, iOS): opens the store', () async {
      var opened = 0;
      await runAppUpdate(
        updater: const NoopInAppUpdater(),
        mode: AppUpdateMode.immediate,
        openStore: () => opened++,
      );
      expect(opened, 1);
    });

    test('without url, does nothing and does not throw', () async {
      await runAppUpdate(
        updater: const NoopInAppUpdater(),
        mode: AppUpdateMode.flexible,
        openStore: null,
      );
    });

    test('an updater that throws is reported, then the store', () async {
      final reports = <_Report>[];
      var opened = 0;
      await runAppUpdate(
        updater: _FakeUpdater(error: Exception('boom')),
        mode: AppUpdateMode.immediate,
        openStore: () => opened++,
        report: (message, {capture = true, kind}) =>
            reports.add(_Report(message, capture: capture, kind: kind)),
      );
      expect(opened, 1);
      expect(reports.single.capture, isTrue);
    });
  });

  group('PlayInAppUpdater', () {
    late List<_Report> reports;

    setUp(() => reports = []);

    PlayInAppUpdater updater() => PlayInAppUpdater(
          report: (message, {capture = true, kind}) =>
              reports.add(_Report(message, capture: capture, kind: kind)),
        );

    group('check', () {
      for (final code in [-10, -9, -6, -5, -3]) {
        test('expected Play error $code: store page, breadcrumb only',
            () async {
          _FakePlay(checkError: _taskFailure(code)).install();

          final result = await updater().update(AppUpdateMode.immediate);

          expect(result, InAppUpdateResult.unavailable);
          expect(reports.single.capture, isFalse);
          expect(reports.single.kind, 'in_app_update_check/$code');
        });
      }

      test('unexpected Play error: store page, sent to Sentry', () async {
        _FakePlay(checkError: _taskFailure(-100)).install();

        final result = await updater().update(AppUpdateMode.flexible);

        expect(result, InAppUpdateResult.unavailable);
        expect(reports.single.capture, isTrue);
        expect(reports.single.kind, 'in_app_update_check/-100');
      });

      test('error without a Play code: sent to Sentry', () async {
        _FakePlay(
          checkError: PlatformException(code: 'REQUIRE_FOREGROUND_ACTIVITY'),
        ).install();

        final result = await updater().update(AppUpdateMode.immediate);

        expect(result, InAppUpdateResult.unavailable);
        expect(reports.single.capture, isTrue);
      });

      for (final mode in AppUpdateMode.values) {
        test(
            'no update seen by Play yet (${mode.name}): store page, '
            'breadcrumb only', () async {
          final play = _FakePlay(
            availability: UpdateAvailability.updateNotAvailable,
          )..install();

          final result = await updater().update(mode);

          expect(result, InAppUpdateResult.unavailable);
          expect(play.calls, ['checkForUpdate']);
          expect(reports.single.capture, isFalse);
        });
      }
    });

    group('immediate', () {
      test('accepted: done', () async {
        final play = _FakePlay()..install();

        final result = await updater().update(AppUpdateMode.immediate);

        expect(result, InAppUpdateResult.done);
        expect(play.calls, ['checkForUpdate', 'performImmediateUpdate']);
        expect(reports, isEmpty);
      });

      test('resumes an interrupted immediate update', () async {
        // Play reports the download state of either type
        final play = _FakePlay(
          availability: UpdateAvailability.developerTriggeredUpdateInProgress,
          installStatus: InstallStatus.downloading,
        )..install();

        final result = await updater().update(AppUpdateMode.immediate);

        expect(result, InAppUpdateResult.done);
        expect(play.calls, contains('performImmediateUpdate'));
      });

      test(
          'in progress but IMMEDIATE not allowed: store page, no call that '
          'would never answer', () async {
        final play = _FakePlay(
          availability: UpdateAvailability.developerTriggeredUpdateInProgress,
          immediateAllowed: false,
        )..install();

        final result = await updater().update(AppUpdateMode.immediate);

        expect(result, InAppUpdateResult.unavailable);
        expect(play.calls, ['checkForUpdate']);
      });

      test(
          'a flexible download running (earlier session): waits for it, '
          'then installs', () async {
        final play = _FakePlay(
          availability: UpdateAvailability.developerTriggeredUpdateInProgress,
          installStatus: InstallStatus.downloading,
          immediateAllowed: false,
          flexibleEvents: const [
            InstallStatus.downloading,
            InstallStatus.downloaded,
          ],
        )..install();

        final result = await updater().update(AppUpdateMode.immediate);

        expect(result, InAppUpdateResult.done);
        expect(play.calls, [
          'checkForUpdate',
          'startFlexibleUpdate',
          'completeFlexibleUpdate',
        ]);
      });

      test(
          'a download that ended before the listener existed: found by polling',
          () async {
        final play = _FakePlay(
          availability: UpdateAvailability.developerTriggeredUpdateInProgress,
          installStatus: InstallStatus.downloading,
          immediateAllowed: false,
          flexibleEvents: const [],
          flexibleFinishes: false,
          statusAfterFirstCheck: InstallStatus.downloaded,
        )..install();

        final result = await PlayInAppUpdater(
          report: (message, {capture = true, kind}) {},
          pollInterval: const Duration(milliseconds: 20),
        ).update(AppUpdateMode.immediate);

        expect(result, InAppUpdateResult.done);
        expect(play.calls, contains('completeFlexibleUpdate'));
      });

      test('a second flexible flow supersedes the first, which ends cancelled',
          () async {
        _FakePlay(
          flexibleEvents: const [],
          flexibleFinishes: false,
        ).install();
        final both =
            PlayInAppUpdater(report: (message, {capture = true, kind}) {});

        final first = both.update(AppUpdateMode.flexible);
        await Future<void>.delayed(const Duration(milliseconds: 50));
        final second = both.update(AppUpdateMode.flexible);

        expect(await first, InAppUpdateResult.cancelled);
        // The second one is still waiting: it hears the download end
        await Future<void>.delayed(const Duration(milliseconds: 50));
        _FakePlay._current?._sink?.success(InstallStatus.downloaded.value);
        expect(await second, InAppUpdateResult.downloaded);
      });

      test('a flexible download that never ends: store page after the wait',
          () async {
        final play = _FakePlay(
          availability: UpdateAvailability.developerTriggeredUpdateInProgress,
          installStatus: InstallStatus.downloading,
          immediateAllowed: false,
          flexibleEvents: const [InstallStatus.downloading],
          flexibleFinishes: false,
        )..install();

        final result = await PlayInAppUpdater(
          report: (message, {capture = true, kind}) {},
          waitTimeout: const Duration(milliseconds: 50),
        ).update(AppUpdateMode.immediate);

        expect(result, InAppUpdateResult.unavailable);
        expect(play.calls, isNot(contains('performImmediateUpdate')));
      });

      test('a flexible download that failed while waiting: failed', () async {
        _FakePlay(
          availability: UpdateAvailability.developerTriggeredUpdateInProgress,
          immediateAllowed: false,
          installStatus: InstallStatus.pending,
          flexibleEvents: const [InstallStatus.failed],
          flexibleFinishes: false,
        ).install();

        final result = await updater().update(AppUpdateMode.immediate);

        expect(result, InAppUpdateResult.failed);
      });

      test('a flexible update downloaded earlier: installs it', () async {
        final play = _FakePlay(
          availability: UpdateAvailability.developerTriggeredUpdateInProgress,
          installStatus: InstallStatus.downloaded,
        )..install();

        final result = await updater().update(AppUpdateMode.immediate);

        expect(result, InAppUpdateResult.done);
        expect(play.calls, ['checkForUpdate', 'completeFlexibleUpdate']);
      });

      test('cancelled by the user: no store page, nothing reported', () async {
        _FakePlay(
          immediateError: PlatformException(code: 'USER_DENIED_UPDATE'),
        ).install();

        final result = await updater().update(AppUpdateMode.immediate);

        expect(result, InAppUpdateResult.cancelled);
        expect(reports, isEmpty);
      });

      test('not allowed by Play: store page', () async {
        final play = _FakePlay(immediateAllowed: false)..install();

        final result = await updater().update(AppUpdateMode.immediate);

        expect(result, InAppUpdateResult.unavailable);
        expect(play.calls, ['checkForUpdate']);
        expect(reports.single.capture, isFalse);
      });

      test('failed: store page, sent to Sentry', () async {
        _FakePlay(
          immediateError: PlatformException(code: 'IN_APP_UPDATE_FAILED'),
        ).install();

        final result = await updater().update(AppUpdateMode.immediate);

        expect(result, InAppUpdateResult.unavailable);
        expect(reports.single.capture, isTrue);
        expect(reports.single.kind, 'in_app_update_immediate_failed');
      });

      test('other plugin error: store page, sent to Sentry', () async {
        _FakePlay(immediateError: PlatformException(code: 'WHATEVER'))
            .install();

        final result = await updater().update(AppUpdateMode.immediate);

        expect(result, InAppUpdateResult.unavailable);
        expect(reports.single.kind, 'in_app_update_immediate_error');
      });
    });

    group('flexible', () {
      test('downloaded: no restart, the caller offers it', () async {
        final play = _FakePlay()..install();

        final result = await updater().update(AppUpdateMode.flexible);

        expect(result, InAppUpdateResult.downloaded);
        expect(play.calls, ['checkForUpdate', 'startFlexibleUpdate']);
        expect(reports, isEmpty);
      });

      test('downloaded, call never answered: downloaded all the same',
          () async {
        final play = _FakePlay(flexibleFinishes: false)..install();

        final result = await updater().update(AppUpdateMode.flexible);

        expect(result, InAppUpdateResult.downloaded);
        expect(play.calls, isNot(contains('completeFlexibleUpdate')));
      });

      test('completeUpdate installs it (restart)', () async {
        final play = _FakePlay()..install();

        updater().completeUpdate();
        await Future<void>.delayed(Duration.zero);

        expect(play.calls, ['completeFlexibleUpdate']);
        expect(reports, isEmpty);
      });

      test('completeUpdate failing: sent to Sentry, does not throw', () async {
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        const channel = MethodChannel('de.ffuf.in_app_update/methods');
        messenger.setMockMethodCallHandler(
          channel,
          (_) async => throw PlatformException(code: 'NOPE'),
        );
        addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

        updater().completeUpdate();
        await Future<void>.delayed(Duration.zero);

        expect(reports.single.kind, 'in_app_update_complete_error');
      });

      test('already downloaded earlier: installs right away', () async {
        final play = _FakePlay(installStatus: InstallStatus.downloaded)
          ..install();

        final result = await updater().update(AppUpdateMode.flexible);

        expect(result, InAppUpdateResult.done);
        expect(play.calls, ['checkForUpdate', 'completeFlexibleUpdate']);
      });

      test(
          'already downloading (app closed meanwhile): follows the download '
          'to its end, the restart is offered', () async {
        final play = _FakePlay(
          availability: UpdateAvailability.developerTriggeredUpdateInProgress,
          installStatus: InstallStatus.downloading,
          flexibleEvents: const [
            InstallStatus.downloading,
            InstallStatus.downloaded,
          ],
          flexibleFinishes: false,
        )..install();

        final result = await updater().update(AppUpdateMode.flexible);

        expect(result, InAppUpdateResult.downloaded);
        expect(play.calls, ['checkForUpdate', 'startFlexibleUpdate']);
      });

      test('an immediate update in progress: left to its own flow', () async {
        final play = _FakePlay(
          availability: UpdateAvailability.developerTriggeredUpdateInProgress,
        )..install();

        final result = await updater().update(AppUpdateMode.flexible);

        expect(result, InAppUpdateResult.cancelled);
        expect(play.calls, ['checkForUpdate']);
      });

      test('check that never answers: store page after the timeout', () async {
        const channel = MethodChannel('de.ffuf.in_app_update/methods');
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(
          channel,
          (_) => Completer<Object?>().future,
        );
        addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

        final result = await PlayInAppUpdater(
          report: (message, {capture = true, kind}) =>
              reports.add(_Report(message, capture: capture, kind: kind)),
          checkTimeout: const Duration(milliseconds: 50),
        ).update(AppUpdateMode.immediate);

        expect(result, InAppUpdateResult.unavailable);
        expect(reports.single.kind, startsWith('in_app_update_check/'));
      });

      test('isUpdateDownloaded: reads the install status', () async {
        _FakePlay(installStatus: InstallStatus.downloaded).install();
        expect(await updater().isUpdateDownloaded(), isTrue);
        _FakePlay(installStatus: InstallStatus.downloading).install();
        expect(await updater().isUpdateDownloaded(), isFalse);
        _FakePlay(checkError: _taskFailure(-10)).install();
        expect(await updater().isUpdateDownloaded(), isFalse);
      });

      test('declined by the user: no store page, nothing reported', () async {
        _FakePlay(
          flexibleEvents: const [],
          flexibleError: PlatformException(code: 'USER_DENIED_UPDATE'),
        ).install();

        final result = await updater().update(AppUpdateMode.flexible);

        expect(result, InAppUpdateResult.cancelled);
        expect(reports, isEmpty);
      });

      test('download cancelled from the notification: no store page', () async {
        final play = _FakePlay(
          flexibleEvents: const [
            InstallStatus.pending,
            InstallStatus.downloading,
            InstallStatus.canceled,
          ],
          flexibleFinishes: false,
        )..install();

        final result = await updater().update(AppUpdateMode.flexible);

        expect(result, InAppUpdateResult.cancelled);
        expect(play.calls, isNot(contains('completeFlexibleUpdate')));
        expect(reports.single.capture, isFalse);
      });

      test('download failed after consent: failed, sent to Sentry', () async {
        final play = _FakePlay(
          flexibleEvents: const [InstallStatus.failed],
          flexibleError: PlatformException(
            code: 'Error during installation',
            message: '-100',
          ),
        )..install();

        final result = await updater().update(AppUpdateMode.flexible);

        expect(result, InAppUpdateResult.failed);
        expect(play.calls, isNot(contains('completeFlexibleUpdate')));
        // Reported once, though both the stream and the call say it
        expect(reports.single.capture, isTrue);
        expect(reports.single.kind, 'in_app_update_download_failed');
      });

      test('download failed, call never answered: failed all the same',
          () async {
        _FakePlay(
          flexibleEvents: const [InstallStatus.failed],
          flexibleFinishes: false,
        ).install();

        final result = await updater().update(AppUpdateMode.flexible);

        expect(result, InAppUpdateResult.failed);
        expect(reports.single.kind, 'in_app_update_download_failed');
      });

      test('flow failed before consent: store page, sent to Sentry', () async {
        _FakePlay(
          flexibleEvents: const [],
          flexibleError: PlatformException(code: 'IN_APP_UPDATE_FAILED'),
        ).install();

        final result = await updater().update(AppUpdateMode.flexible);

        expect(result, InAppUpdateResult.unavailable);
        expect(reports.single.kind, 'in_app_update_flexible_failed');
      });

      test('not allowed by Play: store page', () async {
        final play = _FakePlay(flexibleAllowed: false)..install();

        final result = await updater().update(AppUpdateMode.flexible);

        expect(result, InAppUpdateResult.unavailable);
        expect(play.calls, ['checkForUpdate']);
      });
    });
  });

  group('inAppUpdaterProvider', () {
    InAppUpdater read({required bool enabled, required String? platform}) {
      final container = ProviderContainer(
        retry: noRetry,
        overrides: lastOverrideWins([
          playInAppUpdatesEnabledProvider.overrideWithValue(enabled),
          appUpdatePlatformProvider.overrideWithValue(platform),
        ]),
      );
      addTearDown(container.dispose);
      return container.read(inAppUpdaterProvider);
    }

    test('is off by default (compile-time switch)', () {
      expect(kPlayInAppUpdatesEnabled, isFalse);
    });

    test('Play only on Android with the switch on', () {
      expect(
        read(enabled: true, platform: 'android'),
        isA<PlayInAppUpdater>(),
      );
    });

    test('no-op when the switch is off', () {
      expect(
        read(enabled: false, platform: 'android'),
        isA<NoopInAppUpdater>(),
      );
    });

    test('no-op on iOS and other platforms', () {
      expect(read(enabled: true, platform: 'ios'), isA<NoopInAppUpdater>());
      expect(read(enabled: true, platform: null), isA<NoopInAppUpdater>());
    });
  });
}
