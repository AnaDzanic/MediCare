import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:medicare/consts/app_colors.dart';
import 'package:medicare/data/mock_data.dart';
import 'package:medicare/models/appointment.dart';
import 'package:medicare/models/app_user.dart';
import 'package:medicare/models/doctor.dart';
import 'package:medicare/models/record_entry.dart';
import 'package:medicare/models/therapy.dart';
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

  test('Doctor profile maps its asset photo and rating aggregate', () {
    final doctor = Doctor.fromFirestore('doctor-uid', {
      'name': 'Dr Ana Petrović',
      'specialty': 'Kardiolog',
      'clinic': 'MediCare',
      'city': 'Beograd',
      'about': 'Opis lekara',
      'workHours': '09:00–16:00',
      'rating': 4.5,
      'ratingSum': 9,
      'reviews': 2,
      'years': 5,
      'slots': const [],
    });

    expect(doctor.imageAsset, 'assets/images/doctors/ana.jpg');
    expect(doctor.ratingText, '4,5');
    expect(doctor.reviews, 2);
    expect(doctor.toFirestore()['ratingSum'], 9);
  });

  test('Doctor profiles use matching photos when no asset is stored', () {
    const doctorsWithPhotos = {
      'Dr Ana Petrović': 'assets/images/doctors/ana.jpg',
      'Dr Marko Jovanović': 'assets/images/doctors/marko.jpg',
      'Dr Milica Savić': 'assets/images/doctors/milica.jpg',
      'Dr Nikola Ilić': 'assets/images/doctors/nikola.jpg',
      'Dr Jelena Marković': 'assets/images/doctors/jelena.jpg',
    };

    for (final entry in doctorsWithPhotos.entries) {
      final doctor = Doctor.fromFirestore('doctor-uid', {'name': entry.key});
      expect(doctor.imageAsset, entry.value);
    }

    final doctorWithoutPhoto = Doctor.fromFirestore('new-doctor-uid', {
      'name': 'Dr Novi Lekar',
    });
    expect(doctorWithoutPhoto.imageAsset, isEmpty);

    final milicaWithOldAsset = Doctor.fromFirestore('milica-uid', {
      'name': 'Dr Milica Savić',
      'imageAsset': 'assets/images/doctors/ana.jpg',
    });
    expect(milicaWithOldAsset.imageAsset, 'assets/images/doctors/milica.jpg');

    final doctorWithCustomAsset = Doctor.fromFirestore('custom-doctor-uid', {
      'name': 'Dr Novi Lekar',
      'imageAsset': 'assets/images/doctors/custom.jpg',
    });
    expect(
      doctorWithCustomAsset.imageAsset,
      'assets/images/doctors/custom.jpg',
    );
  });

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

  testWidgets('Doctor navigation includes a profile destination', (
    tester,
  ) async {
    var selectedIndex = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: DoctorNavigationBar(
            selectedIndex: selectedIndex,
            onDestinationSelected: (index) => selectedIndex = index,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Moj profil'));

    expect(selectedIndex, 1);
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

  testWidgets('Prescription requires all therapy and follow-up details', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: PrescriptionScreen(patientName: 'Petar Ilić')),
    );

    await tester.ensureVisible(find.text('Sačuvajte nalaz i terapiju'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sačuvajte nalaz i terapiju'));
    await tester.pumpAndSettle();

    expect(find.text('Doza *'), findsOneWidget);
    expect(find.text('Učestalost *'), findsOneWidget);
    expect(find.text('Način primene *'), findsOneWidget);
    expect(find.text('Trajanje terapije (dana) *'), findsOneWidget);
    expect(find.text('Opis terapije *'), findsOneWidget);
    expect(find.text('Specijalnost *'), findsOneWidget);
    expect(find.text('Preporučena kontrola *'), findsOneWidget);
    expect(find.text('Dodatna preporuka *'), findsOneWidget);
    expect(find.textContaining('Popunite obavezna polja:'), findsOneWidget);
  });

  test('Therapy maps its prescription details from Firestore', () {
    final therapy = Therapy.fromFirestore('therapy-1', {
      'name': 'Lek',
      'dose': '1 tableta',
      'frequency': 'Jednom dnevno',
      'administrationRoute': 'Oralno',
      'durationDays': 14,
      'description': 'Uzimati uz obrok',
      'instruction': '1 tableta · Jednom dnevno · Oralno',
      'time': '08:00',
    });

    expect(therapy.dose, '1 tableta');
    expect(therapy.frequency, 'Jednom dnevno');
    expect(therapy.administrationRoute, 'Oralno');
    expect(therapy.durationDays, 14);
    expect(therapy.description, 'Uzimati uz obrok');
  });

  test('Record entry maps follow-up recommendations from Firestore', () {
    final record = RecordEntry.fromFirestore('record-1', {
      'date': '10. DECEMBAR 2026.',
      'doctorName': 'Dr Ana',
      'diagnosis': 'Dijagnoza',
      'note': 'Beleška',
      'followUpSpecialty': 'Kardiologija',
      'followUpAt': Timestamp.fromDate(DateTime(2027, 1, 10)),
      'followUpRecommendation': 'Kontrola po potrebi',
    });

    expect(record.followUpSpecialty, 'Kardiologija');
    expect(record.followUpAt, DateTime(2027, 1, 10));
    expect(record.followUpRecommendation, 'Kontrola po potrebi');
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

  testWidgets('Booked doctor time is hidden from other patients', (
    tester,
  ) async {
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    final doctor = Doctor(
      name: 'Dr Ana Petrović',
      specialty: 'Kardiolog',
      clinic: 'MediCare centar',
      city: 'Beograd',
      about: 'Opis lekara',
      workHours: '09:00–12:00',
      rating: 4.9,
      reviews: 10,
      years: 5,
      slots: const ['09:00', '09:30', '10:00'],
    );
    final bookedAppointment = Appointment(
      scheduledAt: DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 9),
      doctorName: doctor.name,
      title: 'Pregled',
      dateLabel: 'Sutra',
      time: '09:00',
      upcoming: true,
      status: 'Potvrđeno',
    );
    MockData.appointments.add(bookedAppointment);

    await tester.pumpWidget(
      MaterialApp(home: DoctorProfileScreen(doctor: doctor)),
    );
    await tester.tap(find.byType(ChoiceBox).at(1));
    await tester.pumpAndSettle();

    expect(find.text('09:00'), findsNothing);
    expect(find.text('09:30'), findsOneWidget);

    MockData.appointments.remove(bookedAppointment);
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
