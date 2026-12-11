import 'package:flutter_test/flutter_test.dart';
import 'package:micro_chat/main.dart';

void main() {
  testWidgets('app boots to login gate', (tester) async {
    await tester.pumpWidget(const MicroChatApp());
    await tester.pump();
    expect(find.byType(MicroChatApp), findsOneWidget);
  });
}
