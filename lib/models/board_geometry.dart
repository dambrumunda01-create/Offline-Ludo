import 'ludo_enums.dart';

/// Immutable integer grid cell on the classic 15x15 Ludo board.
class GridCell {
  const GridCell(this.row, this.col);

  final int row;
  final int col;

  /// Center point in board-unit coordinates `(x=col+0.5, y=row+0.5)`.
  GridPos get center => GridPos(col + 0.5, row + 0.5);

  @override
  bool operator ==(Object other) =>
      other is GridCell && other.row == row && other.col == col;

  @override
  int get hashCode => Object.hash(row, col);

  @override
  String toString() => 'GridCell($row, $col)';
}

/// Fractional board-unit position where `x` is column `[0..15]` and `y` is row `[0..15]`.
class GridPos {
  const GridPos(this.x, this.y);

  final double x;
  final double y;

  GridPos translate(double dx, double dy) => GridPos(x + dx, y + dy);
}

/// Normalized intra-cell offset and token scale when multiple tokens share a cell.
class TokenStackSlot {
  const TokenStackSlot({
    required this.dx,
    required this.dy,
    required this.scale,
  });

  /// Offset as fraction of cell width.
  final double dx;

  /// Offset as fraction of cell height.
  final double dy;

  /// Scale multiplier relative to a single centered token.
  final double scale;
}

/// Single source of truth for the classic 15x15 Ludo board layout and track math.
///
/// Relative token `step` encoding:
/// - `-1`: inside player's starting yard
/// - `0..50`: on the shared 52-cell outer ring (`(startIndex + step) % 52`)
/// - `51..55`: inside the player's 5-cell colored home lane
/// - `56`: arrived inside the center Home triangle
class BoardGeometry {
  BoardGeometry._();

  static const int boardSize = 15;
  static const int outerTrackLength = 52;
  static const int yardStep = -1;
  static const int maxSharedStep = 50;
  static const int homeLaneStartStep = 51;
  static const int homeLaneEndStep = 55;
  static const int homeStep = 56;
  static const int tokensPerPlayer = 4;

  /// Clockwise 52-cell outer ring starting at Blue's start square `(13, 6)`.
  static const List<GridCell> outerTrack = [
    // Blue arm moving up (0..4)
    GridCell(13, 6), // 0: Blue start
    GridCell(12, 6),
    GridCell(11, 6),
    GridCell(10, 6),
    GridCell(9, 6),
    // Left arm bottom row moving left (5..10)
    GridCell(8, 5),
    GridCell(8, 4),
    GridCell(8, 3),
    GridCell(8, 2), // 8: Star
    GridCell(8, 1),
    GridCell(8, 0),
    // Left edge turn (11) & Red arm moving right (12..17)
    GridCell(7, 0), // 11: Red home-lane entry arrow
    GridCell(6, 0),
    GridCell(6, 1), // 13: Red start
    GridCell(6, 2),
    GridCell(6, 3),
    GridCell(6, 4),
    GridCell(6, 5),
    // Top arm left col moving up (18..23)
    GridCell(5, 6),
    GridCell(4, 6),
    GridCell(3, 6),
    GridCell(2, 6), // 21: Star
    GridCell(1, 6),
    GridCell(0, 6),
    // Top edge turn (24) & Green arm moving down (25..30)
    GridCell(0, 7), // 24: Green home-lane entry arrow
    GridCell(0, 8),
    GridCell(1, 8), // 26: Green start
    GridCell(2, 8),
    GridCell(3, 8),
    GridCell(4, 8),
    GridCell(5, 8),
    // Right arm top row moving right (31..36)
    GridCell(6, 9),
    GridCell(6, 10),
    GridCell(6, 11),
    GridCell(6, 12), // 34: Star
    GridCell(6, 13),
    GridCell(6, 14),
    // Right edge turn (37) & Yellow arm moving left (38..43)
    GridCell(7, 14), // 37: Yellow home-lane entry arrow
    GridCell(8, 14),
    GridCell(8, 13), // 39: Yellow start
    GridCell(8, 12),
    GridCell(8, 11),
    GridCell(8, 10),
    GridCell(8, 9),
    // Bottom arm right col moving down (44..49)
    GridCell(9, 8),
    GridCell(10, 8),
    GridCell(11, 8),
    GridCell(12, 8), // 47: Star
    GridCell(13, 8),
    GridCell(14, 8),
    // Bottom edge turn (50..51)
    GridCell(14, 7), // 50: Blue home-lane entry arrow
    GridCell(14, 6),
  ];

  static const Map<PlayerColor, int> startIndices = {
    PlayerColor.blue: 0,
    PlayerColor.red: 13,
    PlayerColor.green: 26,
    PlayerColor.yellow: 39,
  };

  /// The 4 outer-track indices where directional home-lane entry arrows are drawn.
  static const Map<PlayerColor, int> entryArrowIndices = {
    PlayerColor.blue: 50,
    PlayerColor.red: 11,
    PlayerColor.green: 24,
    PlayerColor.yellow: 37,
  };

  /// The 4 safe star squares on the shared ring.
  static const Set<int> starIndices = {8, 21, 34, 47};

  /// All 8 classic safe squares (4 star squares + 4 colored start squares).
  static const Set<int> safeIndices = {0, 8, 13, 21, 26, 34, 39, 47};

  /// Colored 5-cell home lanes leading to the center triangles (steps 51..55).
  static const Map<PlayerColor, List<GridCell>> homeLanes = {
    PlayerColor.blue: [
      GridCell(13, 7),
      GridCell(12, 7),
      GridCell(11, 7),
      GridCell(10, 7),
      GridCell(9, 7),
    ],
    PlayerColor.red: [
      GridCell(7, 1),
      GridCell(7, 2),
      GridCell(7, 3),
      GridCell(7, 4),
      GridCell(7, 5),
    ],
    PlayerColor.green: [
      GridCell(1, 7),
      GridCell(2, 7),
      GridCell(3, 7),
      GridCell(4, 7),
      GridCell(5, 7),
    ],
    PlayerColor.yellow: [
      GridCell(7, 13),
      GridCell(7, 12),
      GridCell(7, 11),
      GridCell(7, 10),
      GridCell(7, 9),
    ],
  };

  /// Four symmetric circle centers inside each 6x6 starting yard (board units).
  static const Map<PlayerColor, List<GridPos>> yardSlots = {
    PlayerColor.blue: [
      GridPos(2.1, 11.1),
      GridPos(3.9, 11.1),
      GridPos(2.1, 12.9),
      GridPos(3.9, 12.9),
    ],
    PlayerColor.red: [
      GridPos(2.1, 2.1),
      GridPos(3.9, 2.1),
      GridPos(2.1, 3.9),
      GridPos(3.9, 3.9),
    ],
    PlayerColor.green: [
      GridPos(11.1, 2.1),
      GridPos(12.9, 2.1),
      GridPos(11.1, 3.9),
      GridPos(12.9, 3.9),
    ],
    PlayerColor.yellow: [
      GridPos(11.1, 11.1),
      GridPos(12.9, 11.1),
      GridPos(11.1, 12.9),
      GridPos(12.9, 12.9),
    ],
  };

  /// Four compact token slots inside each player's center home triangle.
  static const Map<PlayerColor, List<GridPos>> homeTriangleSlots = {
    PlayerColor.blue: [
      GridPos(7.05, 8.6),
      GridPos(7.95, 8.6),
      GridPos(7.28, 8.15),
      GridPos(7.72, 8.15),
    ],
    PlayerColor.red: [
      GridPos(6.4, 7.05),
      GridPos(6.4, 7.95),
      GridPos(6.85, 7.28),
      GridPos(6.85, 7.72),
    ],
    PlayerColor.green: [
      GridPos(7.05, 6.4),
      GridPos(7.95, 6.4),
      GridPos(7.28, 6.85),
      GridPos(7.72, 6.85),
    ],
    PlayerColor.yellow: [
      GridPos(8.6, 7.05),
      GridPos(8.6, 7.95),
      GridPos(8.15, 7.28),
      GridPos(8.15, 7.72),
    ],
  };

  static int startIndexFor(PlayerColor color) => startIndices[color]!;

  /// Converts a token's relative `step` (`0..50`) to its shared outer-ring index.
  /// Returns `null` when the token is in the yard, home lane, or home center.
  static int? toGlobalTrackIndex(PlayerColor color, int step) {
    if (step < 0 || step > maxSharedStep) return null;
    return (startIndexFor(color) + step) % outerTrackLength;
  }

  static bool isSafeGlobalIndex(int globalIndex) =>
      safeIndices.contains(globalIndex);

  static bool isStarGlobalIndex(int globalIndex) =>
      starIndices.contains(globalIndex);

  static bool isSafeStep(PlayerColor color, int step) {
    final globalIndex = toGlobalTrackIndex(color, step);
    return globalIndex != null && isSafeGlobalIndex(globalIndex);
  }

  static bool isStarStep(PlayerColor color, int step) {
    final globalIndex = toGlobalTrackIndex(color, step);
    return globalIndex != null && isStarGlobalIndex(globalIndex);
  }

  /// Returns a unique key for grouping tokens that occupy the exact same board cell.
  /// Returns `null` for yard and home center tokens because they have dedicated slots.
  static String? occupancyKey(PlayerColor color, int step) {
    if (step == yardStep || step == homeStep) return null;
    final globalIndex = toGlobalTrackIndex(color, step);
    if (globalIndex != null) return 'ring:$globalIndex';
    return 'home:${color.name}:$step';
  }

  /// Computes the center position in board units `[0..15]` for any token state.
  static GridPos tokenPosition(PlayerColor color, int tokenIndex, int step) {
    if (step <= yardStep) {
      return yardSlots[color]![tokenIndex];
    }
    if (step <= maxSharedStep) {
      final globalIndex = (startIndexFor(color) + step) % outerTrackLength;
      return outerTrack[globalIndex].center;
    }
    if (step <= homeLaneEndStep) {
      final laneIndex = step - homeLaneStartStep;
      return homeLanes[color]![laneIndex].center;
    }
    return homeTriangleSlots[color]![tokenIndex];
  }

  /// Visual offsets so 2+ tokens sharing the same cell remain distinct and tappable.
  static List<TokenStackSlot> stackSlots(int count) {
    if (count <= 1) {
      return const [TokenStackSlot(dx: 0.0, dy: 0.0, scale: 1.0)];
    }
    if (count == 2) {
      return const [
        TokenStackSlot(dx: -0.22, dy: 0.0, scale: 0.78),
        TokenStackSlot(dx: 0.22, dy: 0.0, scale: 0.78),
      ];
    }
    if (count == 3) {
      return const [
        TokenStackSlot(dx: -0.22, dy: 0.16, scale: 0.70),
        TokenStackSlot(dx: 0.22, dy: 0.16, scale: 0.70),
        TokenStackSlot(dx: 0.0, dy: -0.20, scale: 0.70),
      ];
    }
    if (count == 4) {
      return const [
        TokenStackSlot(dx: -0.22, dy: -0.22, scale: 0.62),
        TokenStackSlot(dx: 0.22, dy: -0.22, scale: 0.62),
        TokenStackSlot(dx: -0.22, dy: 0.22, scale: 0.62),
        TokenStackSlot(dx: 0.22, dy: 0.22, scale: 0.62),
      ];
    }
    // 5+ tokens sharing one safe square: compact staggered grid around cell center.
    return List.generate(count, (i) {
      final col = i % 3;
      final row = (i ~/ 3) % 3;
      return TokenStackSlot(
        dx: (col - 1) * 0.22,
        dy: (row - 0.5) * 0.22,
        scale: 0.56,
      );
    });
  }
}
