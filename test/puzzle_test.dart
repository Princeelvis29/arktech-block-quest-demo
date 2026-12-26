import 'package:flutter_test/flutter_test.dart';
import 'package:block_quest_demo/game/block_puzzle.dart';

void main() {
  test('every defined piece fits an empty board', () {
    final game = BlockPuzzle(seed: 42);
    for (final shape in blockShapes) {
      expect(
        game.canPlace(PuzzlePiece(shape.id, 0), 0, 0),
        isTrue,
        reason: shape.id,
      );
    }
  });

  test('successful placement consumes exactly one rack piece', () {
    final game = BlockPuzzle(seed: 9);
    final first = game.rack[0]!;
    final result = game.place(0, 0, 0);
    expect(result, isNotNull);
    expect(result!.tilesPlaced, first.shape.tiles.length);
    expect(game.rack[0], isNull);
    expect(game.moves, 1);
    expect(game.score, first.shape.tiles.length * 10);
  });

  test('occupied and out-of-bounds placements are rejected', () {
    final game = BlockPuzzle(seed: 1);
    game.board[0][0] = 1;
    expect(game.canPlace(const PuzzlePiece('single', 2), 0, 0), isFalse);
    expect(game.canPlace(const PuzzlePiece('square2', 2), 7, 7), isFalse);
    expect(game.canPlace(const PuzzlePiece('single', 2), -1, 0), isFalse);
  });

  test('clearing a row awards a score bonus and removes the line', () {
    final game = BlockPuzzle(seed: 2);
    for (var c = 0; c < 7; c++) {
      game.board[0][c] = 2;
    }
    // Pick any rack slot and replace it for a deterministic scoring test.
    game.rack[0] = const PuzzlePiece('single', 3);
    final result = game.place(0, 0, 7)!;
    expect(result.linesCleared, 1);
    expect(result.scoreEarned, 110);
    expect(game.board[0].every((cell) => cell == null), isTrue);
    expect(game.linesCleared, 1);
  });

  test('board and rack survive JSON save/restore', () {
    final game = BlockPuzzle(seed: 3);
    game.place(0, 0, 0);
    final restored = BlockPuzzle.fromJson(game.toJson());
    expect(restored.toJson(), game.toJson());
    expect(restored.score, game.score);
    expect(restored.moves, game.moves);
  });

  test('a full board with no legal placement is game over on restore', () {
    final game = BlockPuzzle(seed: 4);
    final json = game.toJson();
    json['board'] = List.generate(8, (_) => List.filled(8, 1));
    final restored = BlockPuzzle.fromJson(json);
    expect(restored.gameOver, isTrue);
    expect(restored.hasAvailableMove(), isFalse);
  });
}

// Additional Phase 2 geometry/animation metadata regression tests live below.
