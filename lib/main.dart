import 'package:flutter/material.dart';
import 'game/block_puzzle.dart';

void main() => runApp(const BlockQuestDemo());

class BlockQuestDemo extends StatelessWidget {
  const BlockQuestDemo({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Block Quest Lab',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF087F8C)),
      useMaterial3: true,
    ),
    home: const PuzzleScreen(),
  );
}

class PuzzleScreen extends StatefulWidget {
  const PuzzleScreen({super.key});
  @override
  State<PuzzleScreen> createState() => _PuzzleScreenState();
}

class _PuzzleScreenState extends State<PuzzleScreen> {
  BlockPuzzle game = BlockPuzzle(seed: 42);
  int? selected = 0;
  String message = 'Choose a piece, then tap its destination on the board.';
  static const palette = [
    Color(0xFF087F8C), Color(0xFFE28B45), Color(0xFF7264C9),
    Color(0xFFCE5267), Color(0xFF3E9669), Color(0xFF3F75CE),
  ];

  void place(int row, int col) {
    setState(() {
      final index = selected;
      if (index == null || game.rack[index] == null) {
        message = 'Select an available piece first.';
        return;
      }
      final result = game.place(index, row, col);
      if (result == null) {
        message = 'That placement is unavailable. Try another cell.';
        return;
      }
      final next = game.rack.indexWhere((piece) => piece != null);
      selected = next < 0 ? null : next;
      message = game.gameOver ? 'No legal placements remain. Start again or undo.'
        : result.linesCleared > 0
          ? '+${result.scoreEarned} points · ${result.linesCleared} line(s) cleared.'
          : '+${result.scoreEarned} points.';
    });
  }

  void reset() => setState(() {
    game = BlockPuzzle(seed: 42); selected = 0;
    message = 'New puzzle. Choose a piece and tap the board.';
  });

  void rotate() => setState(() {
    final index = selected;
    if (index != null && game.rotatePiece(index)) message = 'Piece rotated.';
  });

  void undo() => setState(() {
    if (game.undoPreviousMove()) {
      final next = game.rack.indexWhere((piece) => piece != null);
      selected = next < 0 ? null : next;
      message = 'Previous placement restored.';
    }
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FA),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('ARKTECH Block Quest Lab'),
        actions: [TextButton.icon(onPressed: reset, icon: const Icon(Icons.refresh), label: const Text('Reset'))],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('Puzzle engine showcase', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                const Text('Offline rules, validated placements, scoring and undo.'),
                const SizedBox(height: 16),
                Row(children: [
                  metric('Score', game.score),
                  const SizedBox(width: 8),
                  metric('Moves', game.moves),
                  const SizedBox(width: 8),
                  metric('Lines', game.linesCleared),
                ]),
                const SizedBox(height: 16),
                Semantics(label: 'Eight by eight puzzle board',
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Container(
                      decoration: BoxDecoration(color: const Color(0xFF172B3C), borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.all(8),
                      child: GridView.builder(
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: BlockPuzzle.boardSize, mainAxisSpacing: 4, crossAxisSpacing: 4,
                        ),
                        itemCount: BlockPuzzle.boardSize * BlockPuzzle.boardSize,
                        itemBuilder: (context, i) {
                          final r = i ~/ BlockPuzzle.boardSize;
                          final c = i % BlockPuzzle.boardSize;
                          final value = game.board[r][c];
                          return Semantics(
                            button: true, label: 'Row ${r+1}, column ${c+1}, ${value == null ? 'empty' : 'filled'}',
                            child: Material(
                              key: ValueKey('cell-$r-$c'),
                              color: value == null ? const Color(0xFF344A5D) : palette[value],
                              borderRadius: BorderRadius.circular(5),
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                onTap: () => place(r,c),
                                child: const SizedBox.expand(),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text('Available pieces', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Row(children: List.generate(3, (i) {
                  final piece = game.rack[i];
                  final isSelected = i == selected;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: i < 2 ? 8 : 0),
                      child: Semantics(
                        button: true, selected: isSelected,
                        label: 'Piece ${i+1}: ${piece?.shapeId ?? 'used'}',
                        child: Material(
                          color: isSelected ? scheme.primaryContainer : Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          child: InkWell(
                            onTap: piece == null ? null : () => setState(() { selected=i; message='Piece ${i+1} selected.'; }),
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              height: 88,
                              decoration: BoxDecoration(border: Border.all(color: isSelected ? scheme.primary : const Color(0xFFDCE2E8), width: isSelected ? 2 : 1), borderRadius: BorderRadius.circular(10)),
                              alignment: Alignment.center,
                              child: piece == null ? const Text('Used') : piecePreview(piece),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                })),
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  OutlinedButton.icon(onPressed: selected == null || game.rack[selected!] == null ? null : rotate, icon: const Icon(Icons.rotate_right), label: const Text('Rotate')),
                  OutlinedButton.icon(onPressed: game.canUndoPreviousMove ? undo : null, icon: const Icon(Icons.undo), label: const Text('Undo')),
                ]),
                const SizedBox(height: 12),
                Semantics(liveRegion: true, child: Text(message)),
                const SizedBox(height: 12),
                Text('Portfolio edition · no advertising, network requests, signing keys or commercial audio assets.', style: Theme.of(context).textTheme.bodySmall),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget metric(String label, int value) => Expanded(
    child: Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label), Text('$value', style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold)),
        ]),
      ),
    ),
  );

  Widget piecePreview(PuzzlePiece piece) {
    final shape = piece.shape;
    const size = 12.0;
    const step = size + 2;
    return SizedBox(
      width: step * shape.cols,
      height: step * shape.rows,
      child: Stack(children: [
        for (final tile in shape.tiles)
          Positioned(
            left: step * tile.col, top: step * tile.row,
            child: Container(width: size, height: size, decoration: BoxDecoration(color: palette[piece.color], borderRadius: BorderRadius.circular(2))),
          ),
      ]),
    );
  }
}
