import 'package:meta/meta.dart';

/// Where the Shorebird patch flow is (doc 13.2).
enum PatchPhase {
  /// Not a Shorebird release build (debug, `flutter run`, tests).
  unavailable,

  /// Up to date, or not checked yet.
  idle,

  /// Asking Shorebird whether a newer patch exists.
  checking,

  /// A newer patch is being downloaded in the background.
  downloading,

  /// A patch is downloaded and only applies after a restart.
  ready,

  /// The last check or download failed; retried at the next check.
  failed,
}

/// What the app knows about its own code version: the installed release
/// (`1.4.2+57`) and the Shorebird patch it runs and will run.
@immutable
class PatchStatus {
  const PatchStatus({
    required this.phase,
    this.appVersion,
    this.buildNumber,
    this.currentPatch,
    this.nextPatch,
  });

  static const unavailable = PatchStatus(phase: PatchPhase.unavailable);

  final PatchPhase phase;

  /// Release version from the APK (`1.4.2`). A patch keeps it.
  final String? appVersion;

  /// Build number from the APK (`57`).
  final int? buildNumber;

  /// Patch running now; null when the release runs unpatched.
  final int? currentPatch;

  /// Patch that starts after the restart; null when none is waiting.
  final int? nextPatch;

  bool get restartRequired => phase == PatchPhase.ready;

  PatchStatus copyWith({
    PatchPhase? phase,
    String? appVersion,
    int? buildNumber,
    int? currentPatch,
    int? nextPatch,
  }) => PatchStatus(
    phase: phase ?? this.phase,
    appVersion: appVersion ?? this.appVersion,
    buildNumber: buildNumber ?? this.buildNumber,
    currentPatch: currentPatch ?? this.currentPatch,
    nextPatch: nextPatch ?? this.nextPatch,
  );

  @override
  bool operator ==(Object other) =>
      other is PatchStatus &&
      other.phase == phase &&
      other.appVersion == appVersion &&
      other.buildNumber == buildNumber &&
      other.currentPatch == currentPatch &&
      other.nextPatch == nextPatch;

  @override
  int get hashCode =>
      Object.hash(phase, appVersion, buildNumber, currentPatch, nextPatch);

  @override
  String toString() =>
      'PatchStatus($phase, $appVersion+$buildNumber, '
      'patch $currentPatch -> $nextPatch)';
}
