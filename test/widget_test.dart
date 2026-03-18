import 'package:flutter_test/flutter_test.dart';
import 'package:music_fragment_editor/main.dart';

void main() {
  testWidgets('App starts with splash screen', (WidgetTester tester) async {
    await tester.pumpWidget(const MusicEditorApp());
    expect(find.text('Music Editor'), findsOneWidget);
  });
}
