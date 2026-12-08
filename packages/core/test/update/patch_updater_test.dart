import 'dart:async';

import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pub_semver/pub_semver.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart';

class _MockShorebird extends Mock implements ShorebirdUpdater {}

AppConfig _config({AppEnvironment env = AppEnvironment.dev}) =>
    AppConfig.fromValues(
      environment: env,
      kind: AppKind.watch,
      rawBaseUrl: 'https://api.example.com/',
      rawPins: 'a,b',
      rawFake: '',
      rawKeys: '',
      isReleaseBuild: false,
    );

void main() {
  late _MockShorebird shorebird;

  setUpAll(() => registerFallbackValue(UpdateTrack.stable));

  setUp(() {
    shorebird = _MockShorebird();
    when(() => shorebird.isAvailable).thenReturn(true);
    when(shorebird.readCurrentPatch)
        .thenAnswer((_) async => const Patch(number: 3));
    when(shorebird.readNextPatch)
        .thenAnswer((_) async => const Patch(number: 4));
    when(() => shorebird.update(track: any(named: 'track')))
        .thenAnswer((_) async {});
  });

  PatchUpdater build({
    bool canRestart = true,
    AppEnvironment env = AppEnvironment.dev,
  }) => PatchUpdater(
    config: _config(env: env),
    updater: shorebird,
    readVersion: () async => InstalledVersion(Version.parse('1.4.2'), 57),
    canRestartItself: canRestart,
  );

  void checkReturns(UpdateStatus s) =>
      when(() => shorebird.checkForUpdate(track: any(named: 'track')))
          .thenAnswer((_) async => s);

  test(
    'a newer patch is downloaded and reported ready with both numbers',
    () async {
      checkReturns(UpdateStatus.outdated);
      final updater = build();
      final phases = <PatchPhase>[];
      updater.changes.listen((s) => phases.add(s.phase));

      final s = await updater.checkAndDownload();
      // Broadcast events arrive asynchronously.
      await pumpEventQueue();

      expect(phases, [
        PatchPhase.checking,
        PatchPhase.downloading,
        PatchPhase.ready,
      ]);
      expect(s.restartRequired, isTrue);
      expect(s.appVersion, '1.4.2');
      expect(s.buildNumber, 57);
      expect(s.currentPatch, 3);
      expect(s.nextPatch, 4);
      verify(() => shorebird.update(track: any(named: 'track'))).called(1);
    },
  );

  test('a patch downloaded earlier is ready without a new download', () async {
    checkReturns(UpdateStatus.restartRequired);
    final s = await build().checkAndDownload();
    expect(s.phase, PatchPhase.ready);
    verifyNever(() => shorebird.update(track: any(named: 'track')));
  });

  test('up to date stays idle and shows the running patch', () async {
    checkReturns(UpdateStatus.upToDate);
    final s = await build().checkAndDownload();
    expect(s.phase, PatchPhase.idle);
    expect(s.currentPatch, 3);
    expect(s.restartRequired, isFalse);
  });

  test('a failed download is reported and retried at the next check', () async {
    checkReturns(UpdateStatus.outdated);
    when(() => shorebird.update(track: any(named: 'track'))).thenThrow(
      const UpdateException(
        message: 'no network',
        reason: UpdateFailureReason.downloadFailed,
      ),
    );
    final updater = build();
    expect((await updater.checkAndDownload()).phase, PatchPhase.failed);

    when(() => shorebird.update(track: any(named: 'track')))
        .thenAnswer((_) async {});
    expect((await updater.checkAndDownload()).phase, PatchPhase.ready);
  });

  test(
    'concurrent checks share one run; nothing is fetched once ready',
    () async {
      final gate = Completer<UpdateStatus>();
      when(() => shorebird.checkForUpdate(track: any(named: 'track')))
          .thenAnswer((_) => gate.future);
      final updater = build();
      final a = updater.checkAndDownload();
      final b = updater.checkAndDownload();
      gate.complete(UpdateStatus.outdated);
      await Future.wait([a, b]);
      verify(() => shorebird.checkForUpdate(track: any(named: 'track')))
          .called(1);

      await updater.checkAndDownload();
      verifyNever(() => shorebird.checkForUpdate(track: any(named: 'track')));
    },
  );

  test(
    'prod follows the stable track, other flavors the staging track',
    () async {
      checkReturns(UpdateStatus.upToDate);
      await build(env: AppEnvironment.prod).checkAndDownload();
      verify(() => shorebird.checkForUpdate(track: UpdateTrack.stable))
          .called(1);
      await build().checkAndDownload();
      verify(() => shorebird.checkForUpdate(track: UpdateTrack.staging))
          .called(1);
    },
  );

  test('without Shorebird nothing is checked', () async {
    when(() => shorebird.isAvailable).thenReturn(false);
    final updater = build();
    expect(updater.status.phase, PatchPhase.unavailable);
    await updater.checkAndDownload();
    verifyNever(() => shorebird.checkForUpdate(track: any(named: 'track')));
  });

  test(
    'loadInstalled reports version and running patch without a check',
    () async {
      // Arrange
      final updater = build();
      final events = <PatchStatus>[];
      updater.changes.listen(events.add);

      // Act
      final s = await updater.loadInstalled();
      await pumpEventQueue();

      // Assert
      expect(s.appVersion, '1.4.2');
      expect(s.buildNumber, 57);
      expect(s.currentPatch, 3);
      expect(events.single, s);
      verifyNever(() => shorebird.checkForUpdate(track: any(named: 'track')));
    },
  );

  test('loadInstalled without Shorebird still reads the version', () async {
    // Arrange
    when(() => shorebird.isAvailable).thenReturn(false);
    final updater = build();

    // Act
    final s = await updater.loadInstalled();

    // Assert
    expect(s.phase, PatchPhase.unavailable);
    expect(s.appVersion, '1.4.2');
    expect(s.currentPatch, isNull);
    verifyNever(shorebird.readCurrentPatch);
  });

  test('restart is refused where the app cannot restart itself', () async {
    expect(await build(canRestart: false).restart(), isFalse);
  });
}
