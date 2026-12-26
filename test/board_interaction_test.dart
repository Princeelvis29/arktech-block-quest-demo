import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:block_quest_demo/main.dart';
import 'package:block_quest_demo/game/block_puzzle.dart';

void main() {
  testWidgets('board renders and supports placement and undo', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1000, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const BlockQuestDemo());
    await tester.pumpAndSettle();

    const emptyColor = Color(0xFF344A5D);
    final origin = find.byKey(const ValueKey('cell-0-0'));
    expect(origin, findsOneWidget);
    expect(find.byKey(const ValueKey('cell-7-7')), findsOneWidget);

    final piece = BlockPuzzle(seed: 42).rack.first!;
    final tile = piece.shape.tiles.first;
    final filledCell = find.byKey(ValueKey('cell-${tile.row}-${tile.col}'));

    expect(tester.widget<Material>(filledCell).color, emptyColor);

    await tester.tap(origin);
    await tester.pumpAndSettle();

    expect(tester.widget<Material>(filledCell).color, isNot(emptyColor));
    expect(find.text('Used'), findsOneWidget);

    await tester.ensureVisible(find.text('Undo'));
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();

    expect(tester.widget<Material>(filledCell).color, emptyColor);
    expect(find.text('Previous placement restored.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}