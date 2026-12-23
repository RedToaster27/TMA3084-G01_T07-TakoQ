import 'package:flutter_test/flutter_test.dart';
import 'package:takoq/main.dart';

void main() {
  testWidgets('TakoQ app loads', (WidgetTester tester) async {
    await tester.pumpWidget(const TakoQApp());

    expect(find.text('New Order'), findsWidgets);
  });
}
