import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicare/consts/app_colors.dart';
import 'package:medicare/data/mock_data.dart';
import 'package:medicare/models/appointment.dart';
import 'package:medicare/models/app_user.dart';
import 'package:medicare/models/doctor.dart';
import 'package:medicare/main.dart';
import 'package:medicare/screens/admin_screen.dart';
import 'package:medicare/screens/doctor_dashboard_screen.dart';
import 'package:medicare/screens/doctor_profile_screen.dart';
import 'package:medicare/screens/home_screen.dart';
import 'package:medicare/screens/login_screen.dart';
import 'package:medicare/screens/main_shell.dart';
import 'package:medicare/screens/onboarding_screen.dart';
import 'package:medicare/screens/profile_screen.dart';
import 'package:medicare/screens/prescription_screen.dart';
import 'package:medicare/screens/therapies_screen.dart';
import 'package:medicare/widgets/choice_box.dart';
import 'package:medicare/widgets/app_backdrop.dart';
import 'package:medicare/widgets/doctor_illustration.dart';
import 'package:medicare/widgets/progress_ring.dart';

bool _hasContainerColor(Widget widget, Color color) {
  if (widget is! Container) return false;
  final decoration = widget.decoration;
  return decoration is BoxDecoration && decoration.color == color;
}

void main() {
  testWidgets('Patient therapy progress ring is centered above its text', (
    tester,
  ) async {
    await tester.pumpWidget(MaterialApp(home: HomeScreen(onGoTo: (_) {})));

    final ringRect = tester.getRect(find.byType(ProgressRing));
    final progressTextRect = tester.getRect(find.textContaining(' doze'));

    expect(ringRect.width, greaterThan(100));
    expect(progressTextRect.center.dx, closeTo(ringRect.center.dx, 1));
    expect(progressTextRect.top, greaterThanOrEqualTo(ringRect.bottom));
  });

  testWidgets('App screens use the shared decorative background', (
    tester,
  ) async {
    await tester.pumpWidget(const MediCareApp());

    expect(find.byType(AppBackdrop), findsOneWidget);
    final theme = Theme.of(tester.element(find.byType(Scaffold).first));
    expect(theme.scaffoldBackgroundColor, Colors.transparent);
    expect(theme.navigationBarTheme.backgroundColor, Colors.transparent);
  });

  testWidgets('Doctor illustration appears on the doctor onboarding slide', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: OnboardingScreen()));

    expect(find.byType(DoctorIllustration), findsNothing);

    await tester.drag(find.byType(PageView), const Offset(-500, 0));
    await tester.pumpAndSettle();

    expect(find.byType(DoctorIllustration), findsOneWidget);
  });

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

  testWidgets('Login validates required fields before contacting Firebase', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    await tester.tap(find.text('Prijavite se'));
    await tester.pumpAndSettle();

    expect(find.text('Unesite e-adresu i lozinku.'), findsOneWidget);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(MainShell), findsNothing);
  });

  test('Firestore user profile maps role without storing a password', () {
    final user = AppUser.fromFirestore('test-uid', {
      'uid': 'test-uid',
      'name': 'Ana Marić',
      'email': 'ana@email.com',
      'role': 'doctor',
    });

    expect(user.uid, 'test-uid');
    expect(user.name, 'Ana Marić');
    expect(user.role, UserRole.doctor);
    expect(user.toFirestore().containsKey('password'), isFalse);
  });

  test(
    'Appointment payment fields default to unrecorded and map from Firestore',
    () {
      final unrecorded = Appointment.fromFirestore('appointment-1', {
        'doctorName': 'Dr Ana Petrović',
        'title': 'Pregled',
        'dateLabel': '10. decembar',
        'time': '10:00',
        'upcoming': true,
        'status': 'Potvrđeno',
      });
      final paid = Appointment.fromFirestore('appointment-2', {
        'doctorName': 'Dr Ana Petrović',
        'title': 'Pregled',
        'dateLabel': '10. decembar',
        'time': '10:00',
        'upcoming': false,
        'status': 'Završeno',
        'paymentStatus': 'paid',
        'paymentMethod': 'cash',
      });

      expect(unrecorded.paymentStatus, 'not_recorded');
      expect(paid.paymentStatus, 'paid');
      expect(paid.paymentMethod, 'cash');
    },
  );

  testWidgets('Admin screen displays Firestore users and filters doctors', (
    tester,
  ) async {
    final users = [
      const AppUser(
        uid: 'patient-uid',
        name: 'Ana Marić',
        email: 'ana@email.com',
        role: UserRole.patient,
      ),
      const AppUser(
        uid: 'doctor-uid',
        name: 'Dr Marko Jovanović',
        email: 'marko@medicare.rs',
        role: UserRole.doctor,
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(home: AdminScreen(usersStream: Stream.value(users))),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ana Marić'), findsOneWidget);
    expect(find.text('Dr Marko Jovanović'), findsOneWidget);

    await tester.tap(find.text('Lekari'));
    await tester.pumpAndSettle();

    expect(find.text('Dr Marko Jovanović'), findsOneWidget);
    expect(find.text('Ana Marić'), findsNothing);
  });

  testWidgets('Admin can view offline appointment payment status', (
    tester,
  ) async {
    final users = [
      const AppUser(
        uid: 'admin-uid',
        name: 'Administrator',
        email: 'admin@medicare.rs',
        role: UserRole.admin,
      ),
    ];
    final appointments = [
      const Appointment(
        id: 'unpaid-appointment',
        patientName: 'Ana Marić',
        doctorName: 'Dr Ana Petrović',
        title: 'Pregled',
        dateLabel: '10. decembar',
        time: '10:00',
        upcoming: true,
        status: 'Potvrđeno',
      ),
      const Appointment(
        id: 'paid-appointment',
        patientName: 'Petar Ilić',
        doctorName: 'Dr Marko Jovanović',
        title: 'Pregled',
        dateLabel: '9. decembar',
        time: '09:00',
        upcoming: false,
        status: 'Završeno',
        paymentStatus: 'paid',
        paymentMethod: 'cash',
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: AdminScreen(
          usersStream: Stream.value(users),
          appointmentsStream: Stream.value(appointments),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Plaćanja'));
    await tester.pumpAndSettle();

    expect(find.text('Ana Marić'), findsOneWidget);
    expect(find.text('Uplata nije evidentirana'), findsOneWidget);
    expect(find.text('Evidentiraj uplatu u ordinaciji'), findsOneWidget);
    expect(find.text('Plaćeno · Gotovina'), findsOneWidget);
    expect(
      find.textContaining('novac se ne naplaćuje kroz aplikaciju'),
      findsOneWidget,
    );
  });

  testWidgets('Doctor can see a patient illness and therapy history', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: DoctorDashboardScreen()));
    await tester.tap(find.text('Milena Nikolić'));
    await tester.pumpAndSettle();

    expect(find.text('Prethodna istorija pacijenta'), findsOneWidget);
    expect(find.text('I10 · Esencijalna hipertenzija'), findsOneWidget);
    expect(find.text('Vitamin D · 1000 IJ'), findsOneWidget);
  });

  testWidgets('Doctor sees an empty state when patient has no history', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: PrescriptionScreen(patientName: 'Petar Ilić')),
    );

    expect(
      find.text(
        'Za ovog pacijenta još nema evidentirane istorije bolesti ni terapije.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('Doctor booking times respect saved working hours', (
    tester,
  ) async {
    const dayNames = [
      'Ponedeljak',
      'Utorak',
      'Sreda',
      'Četvrtak',
      'Petak',
      'Subota',
      'Nedelja',
    ];
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    final doctor = Doctor(
      name: 'Dr Ana Petrović',
      specialty: 'Kardiolog',
      clinic: 'MediCare centar',
      city: 'Beograd',
      about: 'Opis lekara',
      workHours: '10:00–12:00',
      rating: 4.9,
      reviews: 10,
      years: 5,
      slots: const ['09:00', '10:00', '11:30', '15:00'],
      availability: [
        {
          'day': dayNames[tomorrow.weekday - 1],
          'enabled': true,
          'start': '10:00',
          'end': '12:00',
        },
      ],
    );

    await tester.pumpWidget(
      MaterialApp(home: DoctorProfileScreen(doctor: doctor)),
    );
    await tester.tap(find.byType(ChoiceBox).at(1));
    await tester.pumpAndSettle();

    expect(find.text('10:00'), findsOneWidget);
    expect(find.text('11:30'), findsOneWidget);
    expect(find.text('09:00'), findsNothing);
    expect(find.text('15:00'), findsNothing);
  });

  testWidgets('Patient without therapy sees no missed doses or red chart', (
    tester,
  ) async {
    MockData.signInPatient('Novi Pacijent', 'novi@email.com');

    await tester.pumpWidget(const MaterialApp(home: TherapiesScreen()));

    expect(find.text('Terapija nije dodeljena'), findsOneWidget);
    expect(find.textContaining('Propuštena doza'), findsNothing);
    expect(
      find.byWidgetPredicate(
        (widget) => _hasContainerColor(widget, AppColors.warning),
      ),
      findsNothing,
    );
  });

  testWidgets('Home does not say all doses are taken when none are assigned', (
    tester,
  ) async {
    MockData.signInPatient('Novi Pacijent', 'novi@email.com');

    await tester.pumpWidget(const MaterialApp(home: MainShell()));

    expect(find.text('Terapija nije dodeljena.'), findsOneWidget);
    expect(find.text('Sve doze su uzete. Bravo! ✓'), findsNothing);
  });

  testWidgets('Assigned therapies show current dates and taken-dose colors', (
    tester,
  ) async {
    MockData.signInPatient('Milena Nikolić', MockData.demoEmail);

    await tester.pumpWidget(const MaterialApp(home: TherapiesScreen()));

    expect(find.textContaining(DateTime.now().year.toString()), findsOneWidget);
    expect(find.textContaining('planiranih doza'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) => _hasContainerColor(widget, AppColors.success),
      ),
      findsWidgets,
    );
    expect(
      find.byWidgetPredicate(
        (widget) => _hasContainerColor(widget, AppColors.warning),
      ),
      findsWidgets,
    );
  });
}
