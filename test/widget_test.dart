import 'package:flutter_test/flutter_test.dart';
import 'package:block_quest_demo/main.dart';

void main() {
  testWidgets('renders the playable portfolio screen', (tester) async {
    await tester.pumpWidget(const BlockQuestDemo());
    expect(find.text('ARKTECH Block Quest Lab'), findsOneWidget);
    expect(find.text('Puzzle engine showcase'), findsOneWidget);
    expect(find.text('Score'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
