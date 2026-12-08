import 'dart:async';

import 'package:core/core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'patch_gate_state.dart';

/// Shorebird patch gate (D-29). Downloads the newest patch in the background
/// and, once it is ready, blocks the app with the "restart to update" screen
/// until the user restarts.
///
/// It never blocks while a job is Assigned or In Progress (doc 13.2: never
/// restart during an assignment): the screen appears as soon as the job
/// ends. The watch still restarts by itself after the shift-end logout.
class PatchGateCubit extends Cubit<PatchGateState> {
  PatchGateCubit({
    required PatchUpdater updater,
    required Stream<bool> taskActiveChanges,
    bool taskActive = false,
    @visibleForTesting this.checkInterval = defaultCheckInterval,
  }) : _updater = updater,
       super(PatchGateState(status: updater.status, taskActive: taskActive)) {
    _subs = [
      updater.changes.listen((s) => _emit(state.copyWith(status: s))),
      taskActiveChanges.listen((a) => _emit(state.copyWith(taskActive: a))),
    ];
  }

  final PatchUpdater _updater;

  /// How often a running app looks for a new patch. A watch can stay in the
  /// foreground for a whole shift, so resume alone is not enough. One small
  /// HTTPS request per interval.
  final Duration checkInterval;

  static const defaultCheckInterval = Duration(minutes: 30);

  late final List<StreamSubscription<Object?>> _subs;
  Timer? _timer;

  /// First check now, then every [checkInterval]. No-op on builds without
  /// Shorebird.
  void start() {
    if (!_updater.isAvailable || _timer != null) return;
    unawaited(check());
    _timer = Timer.periodic(checkInterval, (_) => unawaited(check()));
  }

  /// Loads the installed version and running patch (shown in Profile).
  /// Works on every build, with or without Shorebird. Never throws.
  Future<void> loadVersion() async {
    final s = await _updater.loadInstalled();
    _emit(state.copyWith(status: s));
  }

  /// Checks and downloads now (start, resume). Never throws.
  Future<void> check() async {
    if (!_updater.isAvailable) return;
    final s = await _updater.checkAndDownload();
    _emit(state.copyWith(status: s));
    // Nothing more to fetch until the restart.
    if (s.restartRequired) _timer?.cancel();
  }

  /// Restarts to apply the patch. Refused while a job is open.
  Future<void> restart() async {
    if (!state.blocks) return;
    await _updater.restart();
  }

  void _emit(PatchGateState next) {
    if (!isClosed) emit(next);
  }

  @override
  Future<void> close() async {
    _timer?.cancel();
    for (final s in _subs) {
      await s.cancel();
    }
    return super.close();
  }
}
