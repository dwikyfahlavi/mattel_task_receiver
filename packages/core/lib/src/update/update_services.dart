import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:device_bridge/device_bridge.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path_provider/path_provider.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart';

import '../config/app_config.dart';
import '../error/failure.dart';
import '../error/result.dart';
import '../logging/app_logger.dart';
import '../version/version_gate.dart';
import '../version/version_models.dart';
import 'patch_status.dart';

/// Shorebird Dart patches (doc 13.2, D-29).
///
/// [checkAndDownload] asks Shorebird for a newer patch and downloads it in
/// the background; the patch applies on the next process start. [changes]
/// reports every step so the app can block on "restart to update" once a
/// patch is ready. Restarting is the caller's decision and only happens at a
/// safe point (nothing Assigned or In Progress).
class PatchUpdater {
  PatchUpdater({
    required AppConfig config,
    ShorebirdUpdater? updater,
    DeviceBridge bridge = const DeviceBridge(),
    Future<InstalledVersion> Function()? readVersion,
    bool? canRestartItself,
  }) : _config = config,
       _updater = updater ?? ShorebirdUpdater(),
       _bridge = bridge,
       _readVersion = readVersion ?? InstalledVersion.read,
       canRestartItself = canRestartItself ?? (!kIsWeb && Platform.isAndroid) {
    if (!_updater.isAvailable) _status = PatchStatus.unavailable;
  }

  final AppConfig _config;
  final ShorebirdUpdater _updater;
  final DeviceBridge _bridge;
  final Future<InstalledVersion> Function() _readVersion;

  /// Android restarts the process itself; elsewhere (iOS tablet) the user
  /// closes and reopens the app.
  final bool canRestartItself;

  final _changes = StreamController<PatchStatus>.broadcast();
  PatchStatus _status = const PatchStatus(phase: PatchPhase.idle);
  Future<PatchStatus>? _running;
  Future<void>? _installedRead;

  /// Staging builds follow the `staging` track so patches can be verified on
  /// a small group before `stable` (doc 19.4).
  UpdateTrack get _track =>
      _config.isProd ? UpdateTrack.stable : UpdateTrack.staging;

  bool get isAvailable => _updater.isAvailable;
  bool get restartRequired => _status.restartRequired;
  PatchStatus get status => _status;

  /// Emits on every phase change.
  Stream<PatchStatus> get changes => _changes.stream;

  /// Checks and, when a newer patch exists, downloads it. Concurrent calls
  /// share one run; once a patch is ready nothing more is fetched until the
  /// restart. Never throws.
  Future<PatchStatus> checkAndDownload() {
    if (!_updater.isAvailable || _status.restartRequired) {
      return Future.value(_status);
    }
    return _running ??= _run().whenComplete(() => _running = null);
  }

  Future<PatchStatus> _run() async {
    await _readInstalled();
    _set(_status.copyWith(phase: PatchPhase.checking));
    try {
      final check = await _updater.checkForUpdate(track: _track);
      switch (check) {
        case UpdateStatus.outdated:
          _set(_status.copyWith(phase: PatchPhase.downloading));
          await _updater.update(track: _track);
          await _ready();
        case UpdateStatus.restartRequired:
          await _ready();
        case UpdateStatus.upToDate || UpdateStatus.unavailable:
          _set(_status.copyWith(phase: PatchPhase.idle));
      }
    } on UpdateException catch (e) {
      AppLogger.warn('Shorebird update failed: ${e.reason}', error: e);
      _set(_status.copyWith(phase: PatchPhase.failed));
    } on Object catch (e) {
      AppLogger.warn('Shorebird check failed', error: e);
      _set(_status.copyWith(phase: PatchPhase.failed));
    }
    return _status;
  }

  /// Reads the installed release (`1.4.2+57`) and the running patch without
  /// checking for updates, and publishes them on [changes]. Works on builds
  /// without Shorebird too (the patch is then unknown). Never throws.
  Future<PatchStatus> loadInstalled() async {
    await _readInstalled();
    if (!_changes.isClosed) _changes.add(_status);
    return _status;
  }

  /// The installed release and the patch it runs, read once per process.
  /// Concurrent callers share the same read.
  Future<void> _readInstalled() => _installedRead ??= _doReadInstalled();

  Future<void> _doReadInstalled() async {
    try {
      final v = await _readVersion();
      _status = _status.copyWith(
        appVersion: v.version.toString(),
        buildNumber: v.build,
      );
    } on Object catch (e) {
      AppLogger.warn('App version unavailable', error: e);
    }
    if (!_updater.isAvailable) return;
    try {
      final current = await _updater.readCurrentPatch();
      if (current != null) {
        _status = _status.copyWith(currentPatch: current.number);
      }
    } on Object catch (e) {
      AppLogger.warn('Current patch unavailable', error: e);
    }
  }

  Future<void> _ready() async {
    int? next;
    try {
      next = (await _updater.readNextPatch())?.number;
    } on Object catch (e) {
      AppLogger.warn('Next patch unavailable', error: e);
    }
    _set(_status.copyWith(phase: PatchPhase.ready, nextPatch: next));
  }

  void _set(PatchStatus next) {
    if (next == _status) return;
    _status = next;
    if (!_changes.isClosed) _changes.add(next);
  }

  /// Restarts the process so the downloaded patch runs. The caller
  /// guarantees a safe point. Returns false when this platform cannot
  /// restart itself (the user must reopen the app).
  Future<bool> restart() async {
    if (!canRestartItself) return false;
    AppLogger.info('Restarting to apply a downloaded patch');
    await _bridge.restartApp();
    return true;
  }

  /// Restarts only if a patch is waiting. Caller guarantees a safe point.
  Future<void> restartIfReady() async {
    if (_status.restartRequired) await restart();
  }

  Future<void> dispose() => _changes.close();
}

/// In-app APK fallback (doc 13.2, flag `in_app_apk_update`): download,
/// verify SHA-256, then hand over to the system installer.
class ApkUpdater {
  ApkUpdater({Dio? dio, DeviceBridge bridge = const DeviceBridge()})
    : _dio = dio ?? Dio(),
      _bridge = bridge;

  final Dio _dio;
  final DeviceBridge _bridge;

  Future<Result<File>> download(
    ApkInfo apk, {
    void Function(double progress)? onProgress,
  }) async {
    final uri = Uri.tryParse(apk.url);
    if (uri == null || uri.scheme != 'https') {
      return const Result.err(UnexpectedFailure('APK url must be https'));
    }
    final dir = Directory(
      '${(await getTemporaryDirectory()).path}/apk_updates',
    );
    await dir.create(recursive: true);
    final file = File('${dir.path}/update.apk');
    try {
      await _dio.downloadUri(
        uri,
        file.path,
        onReceiveProgress: (received, total) {
          if (total > 0) onProgress?.call(received / total);
        },
      );
      final digest = await sha256.bind(file.openRead()).first;
      if (digest.toString().toLowerCase() != apk.sha256.toLowerCase()) {
        await file.delete();
        return const Result.err(UnexpectedFailure('APK checksum mismatch'));
      }
      return Result.ok(file);
    } on DioException {
      return const Result.err(NoConnectionFailure());
    } on FileSystemException catch (e) {
      return Result.err(UnexpectedFailure(e));
    }
  }

  Future<bool> canInstall() => _bridge.canRequestPackageInstalls();
  Future<void> openInstallPermissionSettings() =>
      _bridge.openInstallUnknownAppsSettings();
  Future<void> install(File apk) => _bridge.installApk(apk.path);
}
