import 'dart:async';

import 'package:app_shell/app_shell.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockUpdater extends Mock implements PatchUpdater {}

const _ready = PatchStatus(
  phase: PatchPhase.ready,
  appVersion: '1.4.2',
  buildNumber: 57,
  currentPatch: 3,
  nextPatch: 4,
);
const _idle = PatchStatus(phase: PatchPhase.idle);

void main() {
  late _MockUpdater updater;
  late StreamController<PatchStatus> changes;
  late StreamController<bool> taskActive;

  setUp(() {
    updater = _MockUpdater();
    changes = StreamController<PatchStatus>.broadcast();
    taskActive = StreamController<bool>.broadcast();
    when(() => updater.isAvailable).thenReturn(true);
    when(() => updater.status).thenReturn(_idle);
    when(() => updater.changes).thenAnswer((_) => changes.stream);
    when(updater.checkAndDownload).thenAnswer((_) async => _idle);
    when(updater.restart).thenAnswer((_) async => true);
  });
  tearDown(() async {
    await changes.close();
    await taskActive.close();
  });

  PatchGateCubit build({bool active = false, Duration? interval}) =>
      PatchGateCubit(
        updater: updater,
        taskActiveChanges: taskActive.stream,
        taskActive: active,
        checkInterval: interval ?? PatchGateCubit.defaultCheckInterval,
      );

  test('a ready patch blocks the app', () async {
    final cubit = build();
    expect(cubit.state.blocks, isFalse);
    changes.add(_ready);
    await pumpEventQueue();
    expect(cubit.state.blocks, isTrue);
    expect(cubit.state.status.nextPatch, 4);
    await cubit.close();
  });

  test('never blocks during a job; blocks as soon as it ends', () async {
    final cubit = build(active: true);
    changes.add(_ready);
    await pumpEventQueue();
    expect(cubit.state.blocks, isFalse, reason: 'job Assigned or In Progress');

    await cubit.restart();
    verifyNever(updater.restart);

    taskActive.add(false);
    await pumpEventQueue();
    expect(cubit.state.blocks, isTrue);
    await cubit.restart();
    verify(updater.restart).called(1);
    await cubit.close();
  });

  test('checks right away and then periodically', () async {
    final cubit = build(interval: const Duration(milliseconds: 20))..start();
    await Future<void>.delayed(const Duration(milliseconds: 70));
    verify(updater.checkAndDownload).called(greaterThanOrEqualTo(3));
    await cubit.close();
  });

  test('stops checking once a patch is ready', () async {
    when(updater.checkAndDownload).thenAnswer((_) async => _ready);
    final cubit = build(interval: const Duration(milliseconds: 20))..start();
    await Future<void>.delayed(const Duration(milliseconds: 80));
    verify(updater.checkAndDownload).called(1);
    expect(cubit.state.blocks, isTrue);
    await cubit.close();
  });

  test('loadVersion exposes the installed version and patch', () async {
    // Arrange
    const installed = PatchStatus(
      phase: PatchPhase.idle,
      appVersion: '1.4.2',
      buildNumber: 57,
      currentPatch: 3,
    );
    when(updater.loadInstalled).thenAnswer((_) async => installed);
    final cubit = build();

    // Act
    await cubit.loadVersion();

    // Assert
    expect(cubit.state.status, installed);
    expect(cubit.state.blocks, isFalse);
    await cubit.close();
  });

  test('builds without Shorebird never check or block', () async {
    when(() => updater.isAvailable).thenReturn(false);
    final cubit = build()..start();
    await cubit.check();
    verifyNever(updater.checkAndDownload);
    expect(cubit.state.blocks, isFalse);
    await cubit.close();
  });
}
