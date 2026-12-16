import 'direction.dart';
import 'grid_position.dart';

/// Everything the simulation knows at one moment.
///
/// It is named for the robot because for a long time the robot was all there
/// was to know: the board was a constant the painter read. Balloons changed
/// that, so this now also carries the part of the board the run can alter.
/// Keeping both in one value is what lets the step history be a list of states
/// and step-back be an index into it.
class RobotState {
  RobotState({
    required this.position,
    required this.direction,
    required this.carryingParcel,
    required this.parcelPosition,
    required this.delivered,
    Set<GridPosition> poppedBalloons = const {},
  }) : poppedBalloons = Set.unmodifiable(poppedBalloons);

  final GridPosition position;
  final Direction direction;
  final bool carryingParcel;
  final GridPosition? parcelPosition;
  final bool delivered;

  /// Balloons this run has already burst. Their cells are floor from then on.
  final Set<GridPosition> poppedBalloons;

  bool isPopped(GridPosition cell) => poppedBalloons.contains(cell);

  RobotState copyWith({
    GridPosition? position,
    Direction? direction,
    bool? carryingParcel,
    GridPosition? parcelPosition,
    bool clearParcel = false,
    bool? delivered,
    Set<GridPosition>? poppedBalloons,
  }) {
    return RobotState(
      position: position ?? this.position,
      direction: direction ?? this.direction,
      carryingParcel: carryingParcel ?? this.carryingParcel,
      parcelPosition: clearParcel
          ? null
          : parcelPosition ?? this.parcelPosition,
      delivered: delivered ?? this.delivered,
      poppedBalloons: poppedBalloons ?? this.poppedBalloons,
    );
  }
}
