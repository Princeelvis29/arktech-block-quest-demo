import 'package:flutter_test/flutter_test.dart';
import 'package:block_quest_demo/game/block_puzzle.dart';

void main() {
  test('rotation preserves shape area and identity', () {
    final piece = PuzzlePiece('bar3h', 2, rotation: 1);
    expect(piece.shape.rows, 3);
    expect(piece.shape.cols, 1);
    expect(piece.shape.tiles.length, 3);
    expect(piece.toJson()['rotation'], 1);
  });

  test('undo restores the previous board and score once', () {
    final game = BlockPuzzle(seed: 10);
    expect(game.place(0, 0, 0), isNotNull);
    expect(game.canUndoPreviousMove, isTrue);
    expect(game.undoPreviousMove(), isTrue);
    expect(game.moves, 0);
    expect(game.score, 0);
    expect(game.board.expand((row) => row).every((cell) => cell == null), isTrue);
    expect(game.undoPreviousMove(), isFalse);
  });

  test('invalid placement does not consume a piece or change score', () {
    final game = BlockPuzzle(seed: 5);
    final before = game.toJson();
    expect(game.place(0, -1, 0), isNull);
    expect(game.toJson(), before);
  });

  test('malformed serialized board is rejected', () {
    final game = BlockPuzzle(seed: 3);
    final data = game.toJson();
    data['board'] = [];
    expect(() => BlockPuzzle.fromJson(data), throwsFormatException);
  });
}
