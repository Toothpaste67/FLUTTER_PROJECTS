import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flutter_application_1/main.dart';

void main() {
  testWidgets('empty fields show validation errors', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    await tester.tap(find.text('Sign Up'));
    await tester.pump();

    expect(find.text('Please enter your full name'), findsOneWidget);
    expect(find.text('Please enter your username'), findsOneWidget);
    expect(find.text('Please enter your password'), findsOneWidget);
    expect(tester.widget<EditableText>(find.byType(EditableText).last).obscureText, isTrue);
  });

  testWidgets('whitespace-only fields are rejected', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    final fields = find.byType(TextFormField);

    await tester.enterText(fields.at(0), '   ');
    await tester.enterText(fields.at(1), '   ');
    await tester.enterText(fields.at(2), '   ');
    await tester.tap(find.text('Sign Up'));
    await tester.pump();

    expect(find.text('Please enter your full name'), findsOneWidget);
    expect(find.text('Please enter your username'), findsOneWidget);
    expect(find.text('Please enter your password'), findsOneWidget);
  });

  testWidgets('valid fields submit successfully', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    final fields = find.byType(TextFormField);

    await tester.enterText(fields.at(0), 'Ada Lovelace');
    await tester.enterText(fields.at(1), 'ada');
    await tester.enterText(fields.at(2), 'password123');
    await tester.tap(find.text('Sign Up'));
    await tester.pump();

    expect(find.text('Sign-up successful!'), findsOneWidget);
  });
}
