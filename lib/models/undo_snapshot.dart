/// Single-slot immutable snapshot saved immediately before a human player moves.
///
/// Storing exactly one snapshot guarantees strict 1-step Undo with no chaining.
class UndoSnapshot {
  const UndoSnapshot({
    required this.ownerPlayerIndex,
    required this.diceValue,
    required this.consecutiveSixes,
    required this.playerTokenSteps,
    required this.finishOrder,
    required this.movedTokenIndex,
    required this.fromStep,
    required this.toStep,
    int? activeMoverIndex,
    this.capturedPlayerIndex,
    this.capturedTokenIndex,
  }) : activeMoverIndex = activeMoverIndex ?? ownerPlayerIndex;

  /// Whose turn it was when the move occurred (owns the Undo charge).
  final int ownerPlayerIndex;

  /// Whose token actually moved (differs from [ownerPlayerIndex] in Team Up when assisting a partner).
  final int activeMoverIndex;

  final int diceValue;
  final int consecutiveSixes;

  /// Deep copy of all 4 players' token steps immediately before the move.
  final List<List<int>> playerTokenSteps;

  /// Finish rank list before the move (reverts win / home-finish updates).
  final List<int> finishOrder;

  final int movedTokenIndex;
  final int fromStep;
  final int toStep;
  final int? capturedPlayerIndex;
  final int? capturedTokenIndex;

  Map<String, dynamic> toJson() => {
    'ownerPlayerIndex': ownerPlayerIndex,
    'activeMoverIndex': activeMoverIndex,
    'diceValue': diceValue,
    'consecutiveSixes': consecutiveSixes,
    'playerTokenSteps': playerTokenSteps,
    'finishOrder': finishOrder,
    'movedTokenIndex': movedTokenIndex,
    'fromStep': fromStep,
    'toStep': toStep,
    'capturedPlayerIndex': capturedPlayerIndex,
    'capturedTokenIndex': capturedTokenIndex,
  };

  factory UndoSnapshot.fromJson(Map<String, dynamic> json) {
    final steps = (json['playerTokenSteps'] as List<dynamic>)
        .map(
          (row) => List<int>.unmodifiable(
            (row as List<dynamic>).map((v) => (v as num).toInt()),
          ),
        )
        .toList();
    final finish = (json['finishOrder'] as List<dynamic>?)
        ?.map((v) => (v as num).toInt())
        .toList();
    final owner = (json['ownerPlayerIndex'] as num).toInt();
    return UndoSnapshot(
      ownerPlayerIndex: owner,
      activeMoverIndex: (json['activeMoverIndex'] as num?)?.toInt() ?? owner,
      diceValue: (json['diceValue'] as num).toInt(),
      consecutiveSixes: (json['consecutiveSixes'] as num?)?.toInt() ?? 0,
      playerTokenSteps: List<List<int>>.unmodifiable(steps),
      finishOrder: List<int>.unmodifiable(finish ?? const []),
      movedTokenIndex: (json['movedTokenIndex'] as num).toInt(),
      fromStep: (json['fromStep'] as num).toInt(),
      toStep: (json['toStep'] as num).toInt(),
      capturedPlayerIndex: (json['capturedPlayerIndex'] as num?)?.toInt(),
      capturedTokenIndex: (json['capturedTokenIndex'] as num?)?.toInt(),
    );
  }
}
