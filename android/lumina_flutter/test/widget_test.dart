import 'package:flutter_test/flutter_test.dart';
import 'package:lumina_flutter/main.dart';

void main() {
  testWidgets('Lumina Flutter shell renders Neural Nexus', (WidgetTester tester) async {
    await tester.pumpWidget(const LuminaFlutterApp());
    expect(find.textContaining('Neural Nexus'), findsOneWidget);
    expect(find.text('Synapse'), findsOneWidget);
  });
}
