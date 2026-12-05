import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicare/data/mock_data.dart';
import 'package:medicare/screens/login_screen.dart';
import 'package:medicare/screens/main_shell.dart';
import 'package:medicare/screens/profile_screen.dart';

void main() {
  testWidgets('Main screen shows the selected patient', (tester) async {
    MockData.signInPatient('Ana Marić', 'ana.maric@email.com');

    await tester.pumpWidget(const MaterialApp(home: MainShell()));
    await tester.pump();

    expect(find.text('Zdravo, Ana 👋'), findsOneWidget);
  });

  testWidgets('Home shortcut opens the patient record', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: MainShell()));

    await tester.tap(find.text('Moj\nkarton'));
    await tester.pumpAndSettle();

    expect(find.text('Moj zdravstveni karton'), findsOneWidget);
  });

  testWidgets('Profile opens the patient record screen', (tester) async {
    MockData.signInPatient('Ana Marić', 'ana.maric@email.com');

    await tester.pumpWidget(const MaterialApp(home: ProfileScreen()));
    await tester.tap(find.text('Moj karton'));
    await tester.pumpAndSettle();

    expect(find.text('Moj zdravstveni karton'), findsOneWidget);
    expect(find.text('Ana Marić'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Moj profil'), findsOneWidget);
  });

  testWidgets('Unregistered patient cannot log in', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    await tester.enterText(find.byType(TextField).at(0), 'unknown@email.com');
    await tester.tap(find.text('Prijavite se'));
    await tester.pumpAndSettle();

    expect(
      find.text('Nalog nije pronađen. Registrujte se pre prijave.'),
      findsOneWidget,
    );
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(MainShell), findsNothing);
  });

  testWidgets('Registered patient can log in', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    await tester.enterText(find.byType(TextField).at(0), MockData.demoEmail);
    await tester.tap(find.text('Prijavite se'));
    await tester.pumpAndSettle();

    expect(find.byType(MainShell), findsOneWidget);
    expect(find.text('Zdravo, Milena 👋'), findsOneWidget);
  });
}
