import 'package:flutter_test/flutter_test.dart';
import 'package:focusflow_web/main.dart';

void main() {
  testWidgets('FocusFlow AI renders correctly', (WidgetTester tester) async {
    await tester.pumpWidget(const FocusFlowApp());
    expect(find.text('FocusFlow AI'), findsWidgets);
  });
}
