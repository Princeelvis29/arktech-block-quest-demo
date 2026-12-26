import 'dart:math';

/// A square position inside a piece's top-left anchored bounding box.
class TileOffset {
  final int row;
  final int col;
  const TileOffset(this.row, this.col);
}

class BlockShape {
  final String id;
  final List<TileOffset> tiles;
  const BlockShape(this.id, this.tiles);

  int get rows => tiles.map((tile) => tile.row).reduce(max) + 1;
  int get cols => tiles.map((tile) => tile.col).reduce(max) + 1;
}

/// Original puzzle silhouettes; all use a top-left anchor.
const blockShapes = <BlockShape>[
  BlockShape('single', [TileOffset(0, 0)]),
  BlockShape('bar2h', [TileOffset(0, 0), TileOffset(0, 1)]),
  BlockShape('bar2v', [TileOffset(0, 0), TileOffset(1, 0)]),
  BlockShape('bar3h', [TileOffset(0, 0), TileOffset(0, 1), TileOffset(0, 2)]),
  BlockShape('bar3v', [TileOffset(0, 0), TileOffset(1, 0), TileOffset(2, 0)]),
  BlockShape('bar4h', [
    TileOffset(0, 0),
    TileOffset(0, 1),
    TileOffset(0, 2),
    TileOffset(0, 3),
  ]),
  BlockShape('bar4v', [
    TileOffset(0, 0),
    TileOffset(1, 0),
    TileOffset(2, 0),
    TileOffset(3, 0),
  ]),
  BlockShape('square2', [
    TileOffset(0, 0),
    TileOffset(0, 1),
    TileOffset(1, 0),
    TileOffset(1, 1),
  ]),
  BlockShape('corner1', [TileOffset(0, 0), TileOffset(1, 0), TileOffset(1, 1)]),
  BlockShape('corner2', [TileOffset(0, 1), TileOffset(1, 0), TileOffset(1, 1)]),
  BlockShape('corner3', [TileOffset(0, 0), TileOffset(0, 1), TileOffset(1, 0)]),
  BlockShape('corner4', [TileOffset(0, 0), TileOffset(0, 1), TileOffset(1, 1)]),
  BlockShape('tee', [
    TileOffset(0, 0),
    TileOffset(0, 1),
    TileOffset(0, 2),
    TileOffset(1, 1),
  ]),
  BlockShape('zig', [
    TileOffset(0, 1),
    TileOffset(0, 2),
    TileOffset(1, 0),
    TileOffset(1, 1),
  ]),
  BlockShape('zag', [
    TileOffset(0, 0),
    TileOffset(0, 1),
    TileOffset(1, 1),
    TileOffset(1, 2),
  ]),
  BlockShape('line5', [
    TileOffset(0, 0),
    TileOffset(0, 1),
    TileOffset(0, 2),
    TileOffset(0, 3),
    TileOffset(0, 4),
  ]),
];

BlockShape shapeById(String id) =>
    blockShapes.firstWhere((shape) => shape.id == id);

class PuzzlePiece {
  final String shapeId;
  final int color;
  final int rotation;
  const PuzzlePiece(this.shapeId, this.color, {this.rotation = 0});

  /// Clockwise quarter-turns are persisted without changing old shape IDs.
  BlockShape get shape {
    final original = shapeById(shapeId);
    var cells = original.tiles.toList();
    for (var turn = 0; turn < rotation % 4; turn++) {
      final bottom = cells.map((cell) => cell.row).reduce(max);
      cells = [
        for (final cell in cells) TileOffset(cell.col, bottom - cell.row),
      ];
    }
    final minRow = cells.map((cell) => cell.row).reduce(min);
    final minCol = cells.map((cell) => cell.col).reduce(min);
    return BlockShape(shapeId, [
      for (final cell in cells)
        TileOffset(cell.row - minRow, cell.col - minCol),
    ]);
  }

  Map<String, Object> toJson() => {
    'shape': shapeId,
    'color': color,
    'rotation': rotation % 4,
  };
}

class PlacementResult {
  final int tilesPlaced;
  final int linesCleared;
  final int scoreEarned;
  final int combo;
  final List<TileOffset> placedCells;
  final List<TileOffset> clearedCells;
  const PlacementResult(
    this.tilesPlaced,
    this.linesCleared,
    this.scoreEarned,
    this.combo, {
    required this.placedCells,
    required this.clearedCells,
  });
}

class BlockPuzzle {
  static const boardSize = 8;
  final Random _random;
  late final List<List<int?>> board;
  late final List<PuzzlePiece?> rack;
  int score = 0;
  int moves = 0;
  int linesCleared = 0;
  int combo = 0;
  int freeChangesUsed = 0;
  bool gameOver = false;
  bool undoUsed = false;
  Map<String, dynamic>? _undoBefore;

  bool get canUndoPreviousMove => !undoUsed && _undoBefore != null;

  BlockPuzzle({int? seed}) : _random = Random(seed) {
    board = List.generate(boardSize, (_) => List<int?>.filled(boardSize, null));
    rack = List<PuzzlePiece?>.filled(3, null);
    _refillRack();
  }

  /// Restores an offline session; malformed saved data can be discarded by caller.
  BlockPuzzle.fromJson(Map<String, dynamic> json) : _random = Random() {
    final rawBoard = json['board'];
    final rawRack = json['rack'];
    if (rawBoard is! List ||
        rawBoard.length != boardSize ||
        rawRack is! List ||
        rawRack.length != 3) {
      throw const FormatException('Invalid saved puzzle');
    }
    board = List.generate(boardSize, (row) {
      final rawRow = rawBoard[row];
      if (rawRow is! List || rawRow.length != boardSize) {
        throw const FormatException('Invalid puzzle board');
      }
      return List<int?>.generate(boardSize, (col) {
        final value = rawRow[col];
        if (value == null) {
          return null;
        }
        if (value is int && value >= 0 && value < 6) {
          return value;
        }
        throw const FormatException('Invalid puzzle tile');
      });
    });
    rack = List<PuzzlePiece?>.generate(3, (index) {
      final value = rawRack[index];
      if (value == null) {
        return null;
      }
      if (value is! Map) {
        throw const FormatException('Invalid puzzle piece');
      }
      final id = value['shape'];
      final color = value['color'];
      if (id is! String ||
          !blockShapes.any((s) => s.id == id) ||
          color is! int ||
          color < 0 ||
          color >= 6) {
        throw const FormatException('Invalid puzzle piece');
      }
      final rotation = value['rotation'];
      return PuzzlePiece(
        id,
        color,
        rotation: rotation is int && rotation >= 0 && rotation < 4
            ? rotation
            : 0,
      );
    });
    score = _safeInt(json['score']);
    moves = _safeInt(json['moves']);
    linesCleared = _safeInt(json['lines']);
    combo = _safeInt(json['combo']);
    undoUsed = json['undoUsed'] == true;
    final checkpoint = json['undoBefore'];
    if (!undoUsed &&
        checkpoint is Map<String, dynamic> &&
        checkpoint['board'] is List &&
        checkpoint['rack'] is List) {
      _undoBefore = checkpoint;
    }

    freeChangesUsed = _safeInt(json['freeChangesUsed']);
    if (rack.every((piece) => piece == null)) {
      _refillRack();
    }
    gameOver = !hasAvailableMove();
  }

  static int _safeInt(Object? value) =>
      value is int && value >= 0 && value <= 100000000 ? value : 0;

  Map<String, Object?> toJson() => {
    'board': board.map((row) => row.toList()).toList(),
    'rack': rack.map((piece) => piece?.toJson()).toList(),
    'score': score,
    'moves': moves,
    'lines': linesCleared,
    'combo': combo,
    'undoUsed': undoUsed,
    'undoBefore': _undoBefore,

    'freeChangesUsed': freeChangesUsed,
  };

  void _refillRack() {
    for (var index = 0; index < rack.length; index++) {
      // Early turns favor smaller pieces while leaving the high-score mode challenging.
      final maxShape = moves < 3 ? 12 : blockShapes.length;
      final shape = blockShapes[_random.nextInt(maxShape)];
      rack[index] = PuzzlePiece(shape.id, _random.nextInt(6));
    }
  }

  bool canPlace(PuzzlePiece piece, int row, int col) {
    if (row < 0 || col < 0) {
      return false;
    }
    for (final tile in piece.shape.tiles) {
      final r = row + tile.row;
      final c = col + tile.col;
      if (r >= boardSize || c >= boardSize || board[r][c] != null) {
        return false;
      }
    }
    return true;
  }

  bool canPlaceFromRack(int index, int row, int col) {
    if (index < 0 || index >= rack.length || gameOver) {
      return false;
    }
    final piece = rack[index];
    return piece != null && canPlace(piece, row, col);
  }

  PlacementResult? place(int index, int row, int col) {
    if (!canPlaceFromRack(index, row, col)) {
      return null;
    }
    // Keep only the most recent valid placement. Booster use invalidates it.
    if (!undoUsed) {
      _undoBefore = {
        'board': board.map((row) => row.toList()).toList(),
        'rack': rack.map((piece) => piece?.toJson()).toList(),
        'score': score,
        'moves': moves,
        'lines': linesCleared,
        'combo': combo,
        'freeChangesUsed': freeChangesUsed,
      };
    }
    final piece = rack[index]!;
    final placedCells = [
      for (final tile in piece.shape.tiles)
        TileOffset(row + tile.row, col + tile.col),
    ];
    for (final tile in placedCells) {
      board[tile.row][tile.col] = piece.color;
    }
    rack[index] = null;
    moves++;

    final fullRows = <int>[];
    final fullCols = <int>[];
    for (var i = 0; i < boardSize; i++) {
      if (board[i].every((cell) => cell != null)) {
        fullRows.add(i);
      }
      if (List.generate(
        boardSize,
        (r) => board[r][i],
      ).every((cell) => cell != null)) {
        fullCols.add(i);
      }
    }
    // Each intersection is animated once, even if both its row and column clear.
    final clearedKeys = <int>{};
    for (final r in fullRows) {
      for (var c = 0; c < boardSize; c++) {
        clearedKeys.add(r * boardSize + c);
      }
    }
    for (final c in fullCols) {
      for (var r = 0; r < boardSize; r++) {
        clearedKeys.add(r * boardSize + c);
      }
    }
    final clearedCells = [
      for (final key in clearedKeys)
        TileOffset(key ~/ boardSize, key % boardSize),
    ];
    // Evaluate rows and columns together before clearing intersecting tiles.
    for (final r in fullRows) {
      for (var c = 0; c < boardSize; c++) {
        board[r][c] = null;
      }
    }
    for (final c in fullCols) {
      for (var r = 0; r < boardSize; r++) {
        board[r][c] = null;
      }
    }
    final cleared = fullRows.length + fullCols.length;
    combo = cleared > 0 ? combo + 1 : 0;
    linesCleared += cleared;
    final earned =
        piece.shape.tiles.length * 10 +
        cleared * 100 * (combo == 0 ? 1 : combo);
    score += earned;
    if (rack.every((p) => p == null)) {
      _refillRack();
    }
    gameOver = !hasAvailableMove();
    return PlacementResult(
      piece.shape.tiles.length,
      cleared,
      earned,
      combo,
      placedCells: List.unmodifiable(placedCells),
      clearedCells: List.unmodifiable(clearedCells),
    );
  }

  bool hasAvailableMove() {
    for (final piece in rack) {
      if (piece == null) {
        continue;
      }
      for (var row = 0; row < boardSize; row++) {
        for (var col = 0; col < boardSize; col++) {
          if (canPlace(piece, row, col)) {
            return true;
          }
        }
      }
    }
    return false;
  }

  /// The changer offers pieces that fit somewhere, rather than a hopeless random piece.
  List<BlockShape> changeChoices(int index) {
    if (index < 0 || index >= rack.length || rack[index] == null) {
      return const [];
    }
    final existing = rack[index]!;
    return [
      for (final shape in blockShapes)
        if (shape.id != existing.shapeId &&
            _fitsSomewhere(PuzzlePiece(shape.id, existing.color)))
          shape,
    ];
  }

  bool _fitsSomewhere(PuzzlePiece piece) {
    for (var row = 0; row < boardSize; row++) {
      for (var col = 0; col < boardSize; col++) {
        if (canPlace(piece, row, col)) return true;
      }
    }
    return false;
  }

  bool changePiece(int index) {
    _undoBefore = null;
    final choices = changeChoices(index);
    if (choices.isEmpty) return false;
    final chosen = choices[_random.nextInt(choices.length)];
    rack[index] = PuzzlePiece(chosen.id, _random.nextInt(6));
    gameOver = !hasAvailableMove();
    return true;
  }

  bool rotatePiece(int index) {
    _undoBefore = null;
    if (index < 0 || index >= rack.length || rack[index] == null) return false;
    final old = rack[index]!;
    rack[index] = PuzzlePiece(
      old.shapeId,
      old.color,
      rotation: (old.rotation + 1) % 4,
    );
    gameOver = !hasAvailableMove();
    return true;
  }

  /// Replaces active rack slots; at least one new piece is guaranteed to fit.
  bool shufflePieces() {
    _undoBefore = null;
    final active = [
      for (var i = 0; i < rack.length; i++)
        if (rack[i] != null) i,
    ];
    if (active.isEmpty) return false;
    final options = [
      for (final shape in blockShapes)
        if (_fitsSomewhere(PuzzlePiece(shape.id, 0))) shape,
    ];
    if (options.isEmpty) return false;
    for (final index in active) {
      final shape = options[_random.nextInt(options.length)];
      rack[index] = PuzzlePiece(shape.id, _random.nextInt(6));
    }
    gameOver = !hasAvailableMove();
    return true;
  }

  /// Remove one occupied cell. Score/line totals are not changed.
  bool hammerCell(int row, int col) {
    if (row < 0 ||
        row >= boardSize ||
        col < 0 ||
        col >= boardSize ||
        board[row][col] == null) {
      return false;
    }
    _undoBefore = null;
    board[row][col] = null;
    gameOver = !hasAvailableMove();
    return true;
  }

  /// Undo the last placement once per board. Coins and lifetime rewards are
  /// intentionally not refunded; this prevents duplicate reward claims.
  bool undoPreviousMove() {
    if (!canUndoPreviousMove) return false;
    try {
      final previous = BlockPuzzle.fromJson(_undoBefore!);
      for (var row = 0; row < boardSize; row++) {
        for (var col = 0; col < boardSize; col++) {
          board[row][col] = previous.board[row][col];
        }
      }
      for (var index = 0; index < rack.length; index++) {
        rack[index] = previous.rack[index];
      }
      score = previous.score;
      moves = previous.moves;
      linesCleared = previous.linesCleared;
      combo = previous.combo;
      freeChangesUsed = max(freeChangesUsed, previous.freeChangesUsed);
      undoUsed = true;
      _undoBefore = null;
      gameOver = !hasAvailableMove();
      return true;
    } catch (_) {
      _undoBefore = null;
      return false;
    }
  }
}
