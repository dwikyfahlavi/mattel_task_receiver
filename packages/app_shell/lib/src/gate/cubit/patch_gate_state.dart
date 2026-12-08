part of 'patch_gate_cubit.dart';

@immutable
class PatchGateState {
  const PatchGateState({required this.status, this.taskActive = false});

  final PatchStatus status;

  /// A job is Assigned or In Progress: the restart waits for it.
  final bool taskActive;

  /// The "restart to update" screen must be shown now.
  bool get blocks => status.restartRequired && !taskActive;

  PatchGateState copyWith({PatchStatus? status, bool? taskActive}) =>
      PatchGateState(
        status: status ?? this.status,
        taskActive: taskActive ?? this.taskActive,
      );

  @override
  bool operator ==(Object other) =>
      other is PatchGateState &&
      other.status == status &&
      other.taskActive == taskActive;

  @override
  int get hashCode => Object.hash(status, taskActive);
}
