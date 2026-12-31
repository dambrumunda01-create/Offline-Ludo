import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_offline/models/board_geometry.dart';
import 'package:ludo_offline/models/ludo_enums.dart';

void main() {
  group('BoardGeometry', () {
    test('outer track has 52 unique cells inside 15x15 grid', () {
      expect(BoardGeometry.outerTrack.length, 52);
      final unique = BoardGeometry.outerTrack.toSet();
      expect(unique.length, 52);

      for (final cell in BoardGeometry.outerTrack) {
        expect(cell.row, inInclusiveRange(0, 14));
        expect(cell.col, inInclusiveRange(0, 14));
      }
    });

    test('consecutive outer track cells are adjacent (Manhattan or corner diagonal)', () {
      for (var i = 0; i < 52; i++) {
        final a = BoardGeometry.outerTrack[i];
        final b = BoardGeometry.outerTrack[(i + 1) % 52];
        final dr = (a.row - b.row).abs();
        final dc = (a.col - b.col).abs();
        // Straight steps have distance 1; inner 4 turns around the center box step diagonally (1,1).
        final validStraight = (dr + dc) == 1;
        final validCorner = dr == 1 && dc == 1;
        expect(
          validStraight || validCorner,
          isTrue,
          reason: 'Track discontinuity between index $i ($a) and ${(i + 1) % 52} ($b)',
        );
      }
    });

    test('home lanes align directly with entry arrows and center box', () {
      expect(BoardGeometry.homeLanes.length, 4);
      for (final color in PlayerColor.values) {
        final lane = BoardGeometry.homeLanes[color]!;
        expect(lane.length, 5);
        final entryIdx = BoardGeometry.entryArrowIndices[color]!;
        final entryCell = BoardGeometry.outerTrack[entryIdx];
        // Last shared step before home lane must equal entry arrow index.
        expect(
          BoardGeometry.toGlobalTrackIndex(color, BoardGeometry.maxSharedStep),
          entryIdx,
        );
        // First home lane cell must be orthogonally adjacent to entry cell.
        final dr = (entryCell.row - lane.first.row).abs();
        final dc = (entryCell.col - lane.first.col).abs();
        expect(dr + dc, 1, reason: 'Entry mismatch for $color');
        // Final home lane cell must border the 3x3 center box (6..8, 6..8).
        final last = lane.last;
        final touchesCenter =
            (last.row >= 5 && last.row <= 9) &&
            (last.col >= 5 && last.col <= 9) &&
            ((last.row == 5 || last.row == 9) != (last.col == 5 || last.col == 9));
        expect(touchesCenter, isTrue, reason: 'Home lane end mismatch for $color');
      }
    });

    test('4 star squares sit 8 steps after each start square', () {
      expect(BoardGeometry.starIndices, {8, 21, 34, 47});
      for (final color in PlayerColor.values) {
        final start = BoardGeometry.startIndexFor(color);
        expect(BoardGeometry.isStarGlobalIndex((start + 8) % 52), isTrue);
        expect(BoardGeometry.isSafeGlobalIndex(start), isTrue);
      }
      expect(BoardGeometry.safeIndices.length, 8);
    });

    test('stacking offsets return distinct coordinates for 2 to 6 tokens', () {
      for (var n = 2; n <= 6; n++) {
        final slots = BoardGeometry.stackSlots(n);
        expect(slots.length, n);
        final uniqueCoords = slots.map((s) => '${s.dx},${s.dy}').toSet();
        expect(uniqueCoords.length, n);
      }
    });
  });
}
