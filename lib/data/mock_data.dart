import '../models/app_user.dart';
import '../models/appointment.dart';
import '../models/doctor.dart';
import '../models/record_entry.dart';
import '../models/schedule_item.dart';
import '../models/therapy.dart';

class MockData {
  static const String demoEmail = 'milena.nikolic@email.com';

  static String patientName = 'Milena Nikolić';
  static String patientEmail = demoEmail;
  static const String doctorName = 'Dr Ana Petrović';

  static const List<String> specialties = [
    'Svi',
    'Kardiolog',
    'Internista',
    'Dermatolog',
    'Neurolog',
    'Pedijatar',
    'Ortoped',
    'Ginekolog',
  ];

  static final List<Doctor> doctors = [
    const Doctor(
      name: 'Dr Ana Petrović',
      imageAsset: 'assets/images/doctors/ana.jpg',
      specialty: 'Kardiolog',
      clinic: 'MediCare centar',
      city: 'Beograd',
      about: 'Dr Ana Petrović se bavi prevencijom, dijagnostikom i praćenjem bolesti srca. Pregled obuhvata razgovor, EKG i savet.',
      workHours: 'Ponedeljak – petak, 08:00 – 16:00',
      rating: 4.9,
      reviews: 124,
      years: 12,
      slots: ['09:00', '10:30', '11:00', '12:00', '13:30', '15:00'],
    ),
    const Doctor(
      name: 'Dr Marko Jovanović',
      imageAsset: 'assets/images/doctors/marko.jpg',
      specialty: 'Internista',
      clinic: 'MediCare centar',
      city: 'Beograd',
      about: 'Internista sa dugogodišnjim iskustvom u opštim pregledima, kontroli pritiska i praćenju hroničnih bolesti.',
      workHours: 'Ponedeljak – petak, 09:00 – 17:00',
      rating: 4.8,
      reviews: 98,
      years: 15,
      slots: ['09:00', '10:00', '11:30', '14:00', '16:00'],
    ),
    const Doctor(
      name: 'Dr Milica Savić',
      imageAsset: 'assets/images/doctors/milica.jpg',
      specialty: 'Dermatolog',
      clinic: 'MediCare centar',
      city: 'Beograd',
      about: 'Dermatolog koji se bavi pregledom i lečenjem kožnih promena, alergija i preventivnim pregledima mladeža.',
      workHours: 'Utorak – subota, 10:00 – 18:00',
      rating: 4.9,
      reviews: 86,
      years: 9,
      slots: ['10:00', '11:30', '13:00', '15:30', '17:00'],
    ),
    const Doctor(
      name: 'Dr Nikola Ilić',
      imageAsset: 'assets/images/doctors/nikola.jpg',
      specialty: 'Neurolog',
      clinic: 'MediCare centar',
      city: 'Novi Sad',
      about: 'Neurolog koji se bavi glavoboljama, vrtoglavicama i poremećajima sna. Pregled obuhvata detaljan razgovor i neurološki pregled.',
      workHours: 'Ponedeljak – petak, 10:00 – 18:00',
      rating: 4.7,
      reviews: 73,
      years: 11,
      slots: ['10:00', '11:00', '12:30', '14:00', '16:30'],
    ),
    const Doctor(
      name: 'Dr Jelena Marković',
      imageAsset: 'assets/images/doctors/jelena.jpg',
      specialty: 'Pedijatar',
      clinic: 'MediCare centar',
      city: 'Novi Sad',
      about: 'Pedijatar sa iskustvom u praćenju rasta i razvoja dece, vakcinaciji i lečenju čestih dečjih bolesti.',
      workHours: 'Ponedeljak – petak, 08:00 – 15:00',
      rating: 5.0,
      reviews: 141,
      years: 14,
      slots: ['08:30', '09:30', '10:30', '12:00', '13:30'],
    ),
    const Doctor(
      name: 'Dr Stefan Đorđević',
      specialty: 'Ortoped',
      clinic: 'MediCare centar',
      city: 'Beograd',
      about: 'Ortoped koji se bavi povredama kostiju i zglobova, bolovima u leđima i rehabilitacijom posle povreda.',
      workHours: 'Utorak – petak, 11:00 – 19:00',
      rating: 4.8,
      reviews: 64,
      years: 8,
      slots: ['11:00', '12:30', '14:00', '16:00', '18:00'],
    ),
    const Doctor(
      name: 'Dr Tamara Pavlović',
      specialty: 'Ginekolog',
      clinic: 'MediCare centar',
      city: 'Beograd',
      about: 'Ginekolog sa fokusom na redovne preventivne preglede, trudnoću i žensko zdravlje u svakom životnom dobu.',
      workHours: 'Ponedeljak – četvrtak, 09:00 – 17:00',
      rating: 4.9,
      reviews: 109,
      years: 13,
      slots: ['09:00', '10:30', '12:00', '14:30', '16:00'],
    ),
  ];

  static final List<Appointment> _demoAppointments = [
    const Appointment(
      doctorName: 'Dr Ana Petrović',
      title: 'Kardiološki pregled',
      dateLabel: '18. novembar',
      time: '10:30',
      upcoming: true,
      status: 'Potvrđeno',
    ),
    const Appointment(
      doctorName: 'Dr Ana Petrović',
      title: 'Kontrolni pregled',
      dateLabel: '5. novembar',
      time: '09:00',
      upcoming: false,
      status: 'Završeno',
    ),
    const Appointment(
      doctorName: 'Dr Marko Jovanović',
      title: 'Opšti pregled',
      dateLabel: '20. oktobar',
      time: '11:00',
      upcoming: false,
      status: 'Završeno',
    ),
  ];

  static final List<Therapy> _demoTherapies = [
    Therapy(
      name: 'Vitamin D · 1000 IJ',
      instruction: '1 tableta · uz doručak',
      time: '08:00',
      taken: true,
      takenAt: '08:02',
    ),
    Therapy(
      name: 'Amoksicilin · 500 mg',
      instruction: '1 kapsula · posle obroka',
      time: '14:00',
    ),
  ];

  static const List<int> _demoWeekDoses = [2, 2, 1, 2, 2, 2, 1];
  static List<int> get demoWeekDoses => List.unmodifiable(_demoWeekDoses);

  static final Map<String, List<Appointment>> _appointmentsByUser = {
    demoEmail: _demoAppointments,
  };
  static final Map<String, List<Therapy>> _therapiesByUser = {
    demoEmail: _demoTherapies,
  };
  static final Map<String, List<RecordEntry>> _recordsByUser = {
    demoEmail: _demoRecords,
  };

  static List<Appointment> get appointments =>
      _appointmentsByUser.putIfAbsent(patientEmail, () => []);
  static List<Therapy> get therapies =>
      _therapiesByUser.putIfAbsent(patientEmail, () => []);
  static List<RecordEntry> get records =>
      _recordsByUser.putIfAbsent(patientEmail, () => []);
  static List<Appointment> get demoAppointments =>
      List.unmodifiable(_demoAppointments);
  static List<Therapy> get demoTherapies => List.unmodifiable(_demoTherapies);
  static List<RecordEntry> get demoRecords => List.unmodifiable(_demoRecords);

  static List<int> get weekDoses {
    final therapies = MockData.therapies;
    if (therapies.isEmpty) return List.filled(7, 0);

    final previousDays = patientEmail == demoEmail
        ? _demoWeekDoses.take(6).toList()
        : List<int>.filled(6, 0);
    final takenToday = therapies.where((therapy) => therapy.taken).length;
    return [...previousDays, takenToday];
  }

  static AppUser? findPatient(String email) {
    return findUser(email, UserRole.patient);
  }

  static AppUser? findPatientByName(String name) {
    final wanted = name.trim().toLowerCase();
    for (final user in users) {
      if (user.role == UserRole.patient &&
          user.name.trim().toLowerCase() == wanted) {
        return user;
      }
    }
    return null;
  }

  static List<RecordEntry> recordsForPatient(String name) {
    final patient = findPatientByName(name);
    if (patient == null) return [];
    return _recordsByUser[patient.email.toLowerCase()] ?? [];
  }

  static List<Therapy> therapiesForPatient(String name) {
    final patient = findPatientByName(name);
    if (patient == null) return [];
    return _therapiesByUser[patient.email.toLowerCase()] ?? [];
  }

  static AppUser? findUser(String email, UserRole role) {
    final wanted = email.trim().toLowerCase();
    for (final user in users) {
      if (user.role == role && user.email.toLowerCase() == wanted) {
        return user;
      }
    }
    return null;
  }

  static void signInPatient(String name, String email) {
    patientName = name;
    patientEmail = email.trim().toLowerCase();
  }

  static final List<RecordEntry> _demoRecords = [
    const RecordEntry(
      date: '5. NOVEMBAR 2026.',
      doctorName: 'Dr Ana Petrović',
      diagnosis: 'I10 · Esencijalna hipertenzija',
      note:
          'Pritisak stabilan. Nastaviti terapiju i pratiti vrednosti kod kuće.',
    ),
    const RecordEntry(
      date: '20. OKTOBAR 2026.',
      doctorName: 'Dr Marko Jovanović',
      diagnosis: 'Z00.0 · Opšti zdravstveni pregled',
      note: 'Laboratorijski nalazi uredni. Preporučena redovna fizička aktivnost.',
    ),
  ];

  static const List<ScheduleItem> schedule = [
    ScheduleItem(
      time: '09:00',
      patient: 'Milena Nikolić',
      reason: 'Kontrolni pregled',
    ),
    ScheduleItem(time: '10:30', patient: 'Petar Ilić', reason: 'Prvi pregled'),
    ScheduleItem(
      time: '11:30',
      patient: 'Jelena Marković',
      reason: 'Kontrola pritiska',
    ),
  ];

  static final List<AppUser> users = [
    const AppUser(
      name: 'Milena Nikolić',
      email: 'milena.nikolic@email.com',
      role: UserRole.patient,
    ),
    const AppUser(
      name: 'Petar Ilić',
      email: 'petar.ilic@email.com',
      role: UserRole.patient,
    ),
    const AppUser(
      name: 'Jovana Popović',
      email: 'jovana.popovic@email.com',
      role: UserRole.patient,
    ),
    const AppUser(
      name: 'Dr Ana Petrović',
      email: 'ana.petrovic@medicare.rs',
      role: UserRole.doctor,
    ),
    const AppUser(
      name: 'Dr Marko Jovanović',
      email: 'marko.jovanovic@medicare.rs',
      role: UserRole.doctor,
    ),
    const AppUser(
      name: 'Administrator MediCare',
      email: 'admin@medicare.rs',
      role: UserRole.admin,
    ),
  ];
}
