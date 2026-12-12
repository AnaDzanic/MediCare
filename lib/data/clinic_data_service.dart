import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/appointment.dart';
import '../models/app_user.dart';
import '../models/doctor.dart';
import '../models/record_entry.dart';
import '../models/therapy.dart';
import 'mock_data.dart';

class ClinicDataService {
  ClinicDataService({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  static final ClinicDataService instance = ClinicDataService();

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  String get currentUid {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('Korisnik nije prijavljen.');
    return uid;
  }

  CollectionReference<Map<String, dynamic>> get _appointments =>
      _firestore.collection('appointments');

  DocumentReference<Map<String, dynamic>> _doctorSlot(
    String doctorUid,
    DateTime scheduledAt,
  ) => _firestore
      .collection('doctors')
      .doc(doctorUid)
      .collection('bookedSlots')
      .doc(slotIdFor(scheduledAt));

  static String slotIdFor(DateTime scheduledAt) =>
      scheduledAt.millisecondsSinceEpoch.toString();

  CollectionReference<Map<String, dynamic>> _records(String patientUid) =>
      _firestore.collection('users').doc(patientUid).collection('records');

  CollectionReference<Map<String, dynamic>> _therapies(String patientUid) =>
      _firestore.collection('users').doc(patientUid).collection('therapies');

  Stream<List<Doctor>> watchDoctors() {
    return _firestore
        .collection('doctors')
        .orderBy('name')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => Doctor.fromFirestore(doc.id, doc.data()))
              .toList(),
        );
  }

  Stream<Set<String>> watchDoctorBookedSlots(String doctorUid) {
    return _firestore
        .collection('doctors')
        .doc(doctorUid)
        .collection('bookedSlots')
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.id).toSet());
  }

  Stream<List<Appointment>> watchPatientAppointments() {
    return _appointments
        .where('patientUid', isEqualTo: currentUid)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs
                  .map((doc) => Appointment.fromFirestore(doc.id, doc.data()))
                  .toList()
                ..sort((a, b) {
                  final first = a.scheduledAt;
                  final second = b.scheduledAt;
                  if (first == null || second == null) return 0;
                  return first.compareTo(second);
                }),
        );
  }

  Stream<List<Appointment>> watchDoctorAppointments() {
    return _appointments
        .where('doctorUid', isEqualTo: currentUid)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs
                  .map((doc) => Appointment.fromFirestore(doc.id, doc.data()))
                  .toList()
                ..sort((a, b) {
                  final first = a.scheduledAt;
                  final second = b.scheduledAt;
                  if (first == null || second == null) return 0;
                  return first.compareTo(second);
                }),
        );
  }

  Stream<List<Appointment>> watchAllAppointments() {
    return _appointments.snapshots().map(
      (snapshot) =>
          snapshot.docs
              .map((doc) => Appointment.fromFirestore(doc.id, doc.data()))
              .toList()
            ..sort((first, second) {
              if (first.paymentStatus != second.paymentStatus) {
                return first.paymentStatus == 'not_recorded' ? -1 : 1;
              }
              final firstDate = first.scheduledAt;
              final secondDate = second.scheduledAt;
              if (firstDate == null || secondDate == null) return 0;
              return secondDate.compareTo(firstDate);
            }),
    );
  }

  Future<String> bookAppointment({
    required Doctor doctor,
    required Appointment appointment,
    required String patientName,
  }) async {
    final patientUid = currentUid;
    final doctorUid = doctor.uid;
    if (doctorUid == null || doctorUid.isEmpty) {
      throw StateError('Ovaj lekar još nema povezan Firebase nalog.');
    }
    final scheduledAt = appointment.scheduledAt;
    if (scheduledAt == null) {
      throw StateError('Termin nema definisan datum i vreme.');
    }

    final appointmentRef = _appointments.doc();
    final slotRef = _doctorSlot(doctorUid, scheduledAt);
    final careTeamRef = _firestore
        .collection('users')
        .doc(patientUid)
        .collection('careTeam')
        .doc(doctorUid);
    await _firestore.runTransaction((transaction) async {
      final slotSnapshot = await transaction.get(slotRef);
      if (slotSnapshot.exists) {
        throw StateError(
          'Ovaj termin je upravo zakazan. Izaberite drugi termin.',
        );
      }

      final careTeamSnapshot = await transaction.get(careTeamRef);
      if (careTeamSnapshot.exists) {
        final linkedDoctorUid = careTeamSnapshot.data()?['doctorUid'];
        if (linkedDoctorUid != doctorUid) {
          throw StateError('Veza sa izabranim lekarom nije ispravno podešena.');
        }
      } else {
        transaction.set(careTeamRef, {
          'doctorUid': doctorUid,
          'grantedAt': FieldValue.serverTimestamp(),
        });
      }

      transaction.set(appointmentRef, {
        ...appointment.toFirestore(),
        'patientUid': patientUid,
        'doctorUid': doctorUid,
        'patientName': patientName,
        'scheduledAt': appointment.scheduledAt,
        'createdAt': FieldValue.serverTimestamp(),
      });
      transaction.set(slotRef, {
        'appointmentId': appointmentRef.id,
        'scheduledAt': scheduledAt,
      });
    });
    return appointmentRef.id;
  }

  Future<void> cancelAppointment(Appointment appointment) async {
    final id = appointment.id;
    if (id == null) throw StateError('Termin nema Firebase identifikator.');
    final appointmentRef = _appointments.doc(id);
    await _firestore.runTransaction((transaction) async {
      final appointmentSnapshot = await transaction.get(appointmentRef);
      final data = appointmentSnapshot.data();
      if (!appointmentSnapshot.exists || data == null) {
        throw StateError('Termin više nije dostupan za otkazivanje.');
      }

      final doctorUid = data['doctorUid'];
      final scheduledAt = data['scheduledAt'];
      DocumentReference<Map<String, dynamic>>? slotRef;
      DocumentSnapshot<Map<String, dynamic>>? slotSnapshot;
      if (doctorUid is String && scheduledAt is Timestamp) {
        slotRef = _doctorSlot(doctorUid, scheduledAt.toDate());
        slotSnapshot = await transaction.get(slotRef);
      }

      transaction.update(appointmentRef, {
        'status': 'Otkazano',
        'upcoming': false,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (slotRef != null && slotSnapshot?.data()?['appointmentId'] == id) {
        transaction.delete(slotRef);
      }
    });
  }

  Future<void> recordAppointmentPayment({
    required Appointment appointment,
    required String method,
  }) async {
    final id = appointment.id;
    if (id == null) {
      throw StateError('Termin nema Firebase identifikator.');
    }
    if (method != 'cash' && method != 'card') {
      throw ArgumentError.value(method, 'method', 'Nepoznat način plaćanja.');
    }

    await _appointments.doc(id).update({
      'paymentStatus': 'paid',
      'paymentMethod': method,
      'paidAt': FieldValue.serverTimestamp(),
      'paymentRecordedByUid': currentUid,
    });
  }

  Stream<List<RecordEntry>> watchRecords(String patientUid) {
    return _records(patientUid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => RecordEntry.fromFirestore(doc.id, doc.data()))
              .toList(),
        );
  }

  Stream<List<Therapy>> watchTherapies(String patientUid) {
    return _therapies(patientUid)
        .orderBy('name')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => Therapy.fromFirestore(doc.id, doc.data()))
              .toList(),
        );
  }

  Stream<Map<String, int>> watchDoseCounts({
    required String patientUid,
    required DateTime start,
    required DateTime end,
  }) {
    return _firestore
        .collection('users')
        .doc(patientUid)
        .collection('doseLogs')
        .where('scheduledAt', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('scheduledAt', isLessThan: Timestamp.fromDate(end))
        .snapshots()
        .map((snapshot) {
          final counts = <String, int>{};
          for (final doc in snapshot.docs) {
            final data = doc.data();
            if (data['taken'] != true) continue;
            final scheduledAt = data['scheduledAt'];
            if (scheduledAt is! Timestamp) continue;
            final date = scheduledAt.toDate();
            final key =
                '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
            counts.update(key, (value) => value + 1, ifAbsent: () => 1);
          }
          return counts;
        });
  }

  Future<void> saveRecord({
    required String patientUid,
    required String doctorName,
    required String diagnosis,
    required String note,
  }) async {
    final now = DateTime.now();
    final date =
        '${now.day}. ${_monthName(now.month).toUpperCase()} ${now.year}.';
    await _records(patientUid).add({
      'doctorUid': currentUid,
      'doctorName': doctorName,
      'diagnosis': diagnosis.trim(),
      'note': note.trim(),
      'date': date,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> savePrescription({
    required String patientUid,
    required String doctorName,
    required String diagnosis,
    required String note,
    required String therapyName,
    required String dose,
    required String frequency,
    required String administrationRoute,
    required int durationDays,
    required String therapyDescription,
    required String time,
    required String followUpSpecialty,
    required DateTime followUpAt,
    required String followUpRecommendation,
  }) async {
    final requiredFields = {
      'Dijagnoza': diagnosis,
      'Naziv leka': therapyName,
      'Doza': dose,
      'Učestalost': frequency,
      'Način primene': administrationRoute,
      'Opis terapije': therapyDescription,
      'Specijalnost za kontrolu': followUpSpecialty,
      'Dodatna preporuka': followUpRecommendation,
    };
    final missingFields = requiredFields.entries
        .where((entry) => entry.value.trim().isEmpty)
        .map((entry) => entry.key)
        .toList();
    if (missingFields.isNotEmpty || durationDays < 1) {
      throw ArgumentError(
        'Nedostaju obavezni podaci: '
        '${[...missingFields, if (durationDays < 1) 'Trajanje terapije'].join(', ')}.',
      );
    }

    final now = DateTime.now();
    final startAt = DateTime(now.year, now.month, now.day);
    final normalizedFollowUpAt = DateTime(
      followUpAt.year,
      followUpAt.month,
      followUpAt.day,
    );
    final recordRef = _records(patientUid).doc();
    final therapyRef = _therapies(patientUid).doc();
    final batch = _firestore.batch();

    batch.set(recordRef, {
      'doctorUid': currentUid,
      'doctorName': doctorName,
      'diagnosis': diagnosis.trim(),
      'note': note.trim(),
      'followUpSpecialty': followUpSpecialty.trim(),
      'followUpAt': Timestamp.fromDate(normalizedFollowUpAt),
      'followUpRecommendation': followUpRecommendation.trim(),
      'date': '${now.day}. ${_monthName(now.month).toUpperCase()} ${now.year}.',
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.set(therapyRef, {
      'prescribedByUid': currentUid,
      'name': therapyName.trim(),
      'dose': dose.trim(),
      'frequency': frequency.trim(),
      'administrationRoute': administrationRoute.trim(),
      'durationDays': durationDays,
      'description': therapyDescription.trim(),
      'instruction':
          '${dose.trim()} · ${frequency.trim()} · ${administrationRoute.trim()}',
      'time': time,
      'startAt': Timestamp.fromDate(startAt),
      'endAt': Timestamp.fromDate(startAt.add(Duration(days: durationDays))),
      'taken': false,
      'takenAt': null,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  Future<void> prescribeTherapy({
    required String patientUid,
    required String name,
    required String instruction,
    required String time,
    required int durationDays,
  }) async {
    final now = DateTime.now();
    final startAt = DateTime(now.year, now.month, now.day);
    await _therapies(patientUid).add({
      'prescribedByUid': currentUid,
      'name': name.trim(),
      'instruction': instruction.trim(),
      'time': time,
      'startAt': Timestamp.fromDate(startAt),
      'endAt': Timestamp.fromDate(startAt.add(Duration(days: durationDays))),
      'taken': false,
      'takenAt': null,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<int> backfillBookedAppointmentSlots() async {
    final snapshot = await _appointments.get();
    var createdCount = 0;

    for (final appointmentDoc in snapshot.docs) {
      final initialData = appointmentDoc.data();
      final doctorUid = initialData['doctorUid'];
      final scheduledAt = initialData['scheduledAt'];
      if (initialData['upcoming'] != true ||
          initialData['status'] == 'Otkazano' ||
          doctorUid is! String ||
          scheduledAt is! Timestamp) {
        continue;
      }

      final slotRef = _doctorSlot(doctorUid, scheduledAt.toDate());
      final created = await _firestore.runTransaction((transaction) async {
        final slotSnapshot = await transaction.get(slotRef);
        if (slotSnapshot.exists) return false;

        final currentAppointment = await transaction.get(
          appointmentDoc.reference,
        );
        final currentData = currentAppointment.data();
        if (!currentAppointment.exists ||
            currentData == null ||
            currentData['upcoming'] != true ||
            currentData['status'] == 'Otkazano' ||
            currentData['doctorUid'] != doctorUid ||
            currentData['scheduledAt'] != scheduledAt) {
          return false;
        }

        transaction.set(slotRef, {
          'appointmentId': appointmentDoc.id,
          'scheduledAt': scheduledAt,
        });
        return true;
      });
      if (created) createdCount++;
    }

    return createdCount;
  }

  Future<void> updateTherapyTaken({
    required String patientUid,
    required Therapy therapy,
    required bool taken,
    String? takenAt,
  }) async {
    final id = therapy.id;
    if (id == null) throw StateError('Terapija nema Firebase identifikator.');
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dateKey =
        '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    final doseRef = _firestore
        .collection('users')
        .doc(patientUid)
        .collection('doseLogs')
        .doc('${id}_$dateKey');
    final batch = _firestore.batch();
    batch.update(_therapies(patientUid).doc(id), {
      'taken': taken,
      'takenAt': taken ? takenAt : null,
    });
    batch.set(doseRef, {
      'therapyId': id,
      'scheduledAt': Timestamp.fromDate(today),
      'taken': taken,
      'takenAt': taken ? Timestamp.fromDate(now) : null,
    });
    await batch.commit();
  }

  Future<void> saveDoctorProfile(Doctor doctor) async {
    final uid = currentUid;
    await _firestore.collection('doctors').doc(uid).update({
      'imageAsset': doctor.imageAsset.trim(),
      'specialty': doctor.specialty.trim(),
      'clinic': doctor.clinic.trim(),
      'city': doctor.city.trim(),
      'about': doctor.about.trim(),
      'years': doctor.years,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<Map<String, dynamic>?> readDoctorProfile() async {
    final snapshot = await _firestore
        .collection('doctors')
        .doc(currentUid)
        .get();
    return snapshot.data();
  }

  Stream<int?> watchPatientDoctorRating(String doctorUid) {
    return _firestore
        .collection('doctors')
        .doc(doctorUid)
        .collection('ratings')
        .doc(currentUid)
        .snapshots()
        .map((snapshot) => snapshot.data()?['stars'] as int?);
  }

  Future<void> rateDoctor({
    required String doctorUid,
    required String appointmentId,
    required int stars,
  }) async {
    if (stars < 1 || stars > 5) {
      throw ArgumentError.value(stars, 'stars', 'Ocena mora biti od 1 do 5.');
    }

    final patientUid = currentUid;
    final appointmentRef = _appointments.doc(appointmentId);
    final doctorRef = _firestore.collection('doctors').doc(doctorUid);
    final ratingRef = doctorRef.collection('ratings').doc(patientUid);

    await _firestore.runTransaction((transaction) async {
      final appointmentSnapshot = await transaction.get(appointmentRef);
      final doctorSnapshot = await transaction.get(doctorRef);
      final ratingSnapshot = await transaction.get(ratingRef);
      final appointmentData = appointmentSnapshot.data();
      final doctorData = doctorSnapshot.data();

      if (!appointmentSnapshot.exists ||
          appointmentData == null ||
          appointmentData['patientUid'] != patientUid ||
          appointmentData['doctorUid'] != doctorUid ||
          appointmentData['status'] == 'Otkazano') {
        throw StateError('Ocena nije povezana sa vašim pregledom.');
      }

      final scheduledAt = appointmentData['scheduledAt'];
      if (scheduledAt is! Timestamp ||
          !scheduledAt.toDate().isBefore(DateTime.now())) {
        throw StateError('Lekara možete oceniti nakon obavljenog pregleda.');
      }
      if (!doctorSnapshot.exists || doctorData == null) {
        throw StateError('Profil lekara nije pronađen.');
      }

      final previousStars =
          (ratingSnapshot.data()?['stars'] as num?)?.toDouble() ?? 0;
      final reviews = (doctorData['reviews'] as num?)?.toInt() ?? 0;
      final ratingSum =
          (doctorData['ratingSum'] as num?)?.toDouble() ??
          ((doctorData['rating'] as num?)?.toDouble() ?? 0) * reviews;
      final nextReviews = reviews + (ratingSnapshot.exists ? 0 : 1);
      final nextRatingSum = ratingSum + stars - previousStars;

      transaction.set(ratingRef, {
        'patientUid': patientUid,
        'appointmentId': appointmentId,
        'stars': stars,
        'ratedAt': FieldValue.serverTimestamp(),
      });
      transaction.update(doctorRef, {
        'ratingSum': nextRatingSum,
        'reviews': nextReviews,
        'rating': nextRatingSum / nextReviews,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<Map<String, dynamic>?> readDoctorAvailability() async {
    final snapshot = await _firestore
        .collection('doctors')
        .doc(currentUid)
        .get();
    return snapshot.data();
  }

  Future<void> saveDoctorAvailability(
    List<Map<String, dynamic>> availability,
  ) async {
    final enabledDays = availability.where((day) => day['enabled'] == true);
    final workHours = enabledDays
        .map((day) => '${day['day']}: ${day['start']}–${day['end']}')
        .join(', ');
    await _firestore.collection('doctors').doc(currentUid).set({
      'uid': currentUid,
      'availability': availability,
      'workHours': workHours.isEmpty
          ? 'Nema definisanog radnog vremena'
          : workHours,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<int> migrateDemoData(List<AppUser> firebaseUsers) async {
    final patients = firebaseUsers
        .where((user) => user.role == UserRole.patient)
        .toList();
    final doctors = firebaseUsers
        .where((user) => user.role == UserRole.doctor)
        .toList();
    final demoPatient = patients.where(
      (user) => user.email.toLowerCase() == MockData.demoEmail,
    );
    if (demoPatient.isEmpty || demoPatient.first.uid == null) {
      throw StateError(
        'Prvo dodajte pacijenta ${MockData.demoEmail} u Firebase Authentication i Firestore.',
      );
    }
    final requiredDoctors = MockData.demoAppointments
        .map((appointment) => appointment.doctorName)
        .toSet();
    final missingDoctors = requiredDoctors.where(
      (name) => !doctors.any((user) => user.name == name && user.uid != null),
    );
    if (missingDoctors.isNotEmpty) {
      throw StateError(
        'Prvo dodajte Firebase naloge i profile za lekare: ${missingDoctors.join(', ')}.',
      );
    }
    final writes =
        <
          ({
            DocumentReference<Map<String, dynamic>> ref,
            Map<String, dynamic> data,
          })
        >[];

    for (final patient in patients) {
      final uid = patient.uid;
      if (uid == null) continue;

      final demoRecords = MockData.recordsForPatient(patient.name);
      for (var index = 0; index < demoRecords.length; index++) {
        final record = demoRecords[index];
        writes.add((
          ref: _records(uid).doc('demo_record_$index'),
          data: {
            ...record.toFirestore(),
            'createdAt': FieldValue.serverTimestamp(),
            'migratedDemo': true,
          },
        ));
      }

      final demoTherapies = MockData.therapiesForPatient(patient.name);
      for (var index = 0; index < demoTherapies.length; index++) {
        final therapy = demoTherapies[index];
        writes.add((
          ref: _therapies(uid).doc('demo_therapy_$index'),
          data: {
            ...therapy.toFirestore(),
            'startAt': Timestamp.fromDate(DateTime(2026, 11, 5)),
            'endAt': Timestamp.fromDate(DateTime(2026, 11, 19)),
            'migratedDemo': true,
          },
        ));
      }

      if (patient.email.toLowerCase() == MockData.demoEmail) {
        for (
          var dayIndex = 0;
          dayIndex < MockData.demoWeekDoses.length;
          dayIndex++
        ) {
          final date = DateTime(2026, 11, 5 + dayIndex);
          final count = MockData.demoWeekDoses[dayIndex];
          for (
            var therapyIndex = 0;
            therapyIndex < demoTherapies.length;
            therapyIndex++
          ) {
            final taken = therapyIndex < count;
            writes.add((
              ref: _firestore
                  .collection('users')
                  .doc(uid)
                  .collection('doseLogs')
                  .doc('demo_dose_${date.day}_$therapyIndex'),
              data: {
                'therapyId': 'demo_therapy_$therapyIndex',
                'scheduledAt': Timestamp.fromDate(date),
                'taken': taken,
                'takenAt': taken
                    ? Timestamp.fromDate(date.add(const Duration(hours: 8)))
                    : null,
                'migratedDemo': true,
              },
            ));
          }
        }

        for (var index = 0; index < MockData.demoAppointments.length; index++) {
          final appointment = MockData.demoAppointments[index];
          final doctor = doctors.where(
            (user) => user.name == appointment.doctorName,
          );
          final scheduledAt = _parseDemoAppointmentDate(appointment.dateLabel);
          final upcoming = scheduledAt.isAfter(DateTime.now());
          writes.add((
            ref: _appointments.doc('demo_appointment_${uid}_$index'),
            data: {
              ...appointment.toFirestore(),
              'patientUid': uid,
              'patientName': patient.name,
              'doctorUid': doctor.first.uid,
              'scheduledAt': Timestamp.fromDate(scheduledAt),
              'upcoming': upcoming,
              'status': upcoming ? 'Potvrđeno' : 'Završeno',
              'migratedDemo': true,
            },
          ));
          if (doctor.isNotEmpty && doctor.first.uid != null) {
            writes.add((
              ref: _firestore
                  .collection('users')
                  .doc(uid)
                  .collection('careTeam')
                  .doc(doctor.first.uid),
              data: {
                'doctorUid': doctor.first.uid,
                'grantedAt': FieldValue.serverTimestamp(),
                'migratedDemo': true,
              },
            ));
          }
        }
      }
    }

    for (final doctorUser in doctors) {
      final doctor = MockData.doctors.where(
        (item) => item.name == doctorUser.name,
      );
      if (doctor.isEmpty || doctorUser.uid == null) continue;
      writes.add((
        ref: _firestore.collection('doctors').doc(doctorUser.uid),
        data: {
          ...doctor.first.toFirestore(),
          'uid': doctorUser.uid,
          'migratedDemo': true,
        },
      ));
    }

    final marker = _firestore.collection('migrations').doc('demo_data_v1');
    final existingMarker = await marker.get();
    if (existingMarker.exists) {
      throw StateError('Demo podaci su već prebačeni u Firebase.');
    }

    for (var offset = 0; offset < writes.length; offset += 400) {
      final batch = _firestore.batch();
      for (final write in writes.skip(offset).take(400)) {
        batch.set(write.ref, write.data, SetOptions(merge: true));
      }
      await batch.commit();
    }

    await marker.set({
      'migratedByUid': currentUid,
      'migratedAt': FieldValue.serverTimestamp(),
      'writeCount': writes.length,
    });
    return writes.length;
  }

  String _monthName(int month) => const [
    'januar',
    'februar',
    'mart',
    'april',
    'maj',
    'jun',
    'jul',
    'avgust',
    'septembar',
    'oktobar',
    'novembar',
    'decembar',
  ][month - 1];

  DateTime _parseDemoAppointmentDate(String label) {
    final parts = label
        .replaceAll('.', '')
        .trim()
        .toLowerCase()
        .split(RegExp(r'\s+'));
    if (parts.length != 2) {
      throw FormatException('Nepoznat datum demo termina: $label');
    }
    final day = int.tryParse(parts[0]);
    final month = const {
      'januar': 1,
      'februar': 2,
      'mart': 3,
      'april': 4,
      'maj': 5,
      'jun': 6,
      'jul': 7,
      'avgust': 8,
      'septembar': 9,
      'oktobar': 10,
      'novembar': 11,
      'decembar': 12,
    }[parts[1]];
    if (day == null || month == null) {
      throw FormatException('Nepoznat datum demo termina: $label');
    }
    final timeParts = MockData.demoAppointments
        .firstWhere((appointment) => appointment.dateLabel == label)
        .time
        .split(':');
    return DateTime(
      2026,
      month,
      day,
      int.parse(timeParts[0]),
      int.parse(timeParts[1]),
    );
  }
}
