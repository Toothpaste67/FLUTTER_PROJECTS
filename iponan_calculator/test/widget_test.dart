import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iponan_calculator/main.dart';

void main() {
  testWidgets('Iponan Calculator smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: IponanCalculatorApp()));
    expect(find.text('Iponan Calculator'), findsOneWidget);
  });
}