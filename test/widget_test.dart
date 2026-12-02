import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicare/data/mock_data.dart';
import 'package:medicare/screens/main_shell.dart';

void main() {
  testWidgets('Main screen shows the selected patient', (tester) async {
    MockData.signInPatient('Ana Marić', 'ana.maric@email.com');

    await tester.pumpWidget(const MaterialApp(home: MainShell()));
    await tester.pump();

    expect(find.text('Zdravo, Ana 👋'), findsOneWidget);
  });
}
