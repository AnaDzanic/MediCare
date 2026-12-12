import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../models/app_user.dart';
import '../models/doctor.dart';

class AuthService {
  AuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  static final AuthService instance = AuthService();

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  Future<AppUser> registerPatient({
    required String name,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final firebaseUser = credential.user;
    if (firebaseUser == null) {
      throw StateError('Firebase nije vratio kreirani korisnički nalog.');
    }

    final user = AppUser(
      uid: firebaseUser.uid,
      name: name.trim(),
      email: (firebaseUser.email ?? email.trim()).toLowerCase(),
      role: UserRole.patient,
    );

    try {
      await _users.doc(firebaseUser.uid).set({
        ...user.toFirestore(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException {
      await firebaseUser.delete();
      rethrow;
    }

    return user;
  }

  Future<AppUser> registerDoctor({
    required String name,
    required String email,
    required String password,
    required String specialty,
    required String clinic,
    required String city,
    required String about,
    required String workHours,
    String phone = '',
    String imageAsset = '',
  }) async {
    const registrationAppName = 'medicareDoctorRegistration';
    FirebaseApp registrationApp;
    if (Firebase.apps.any((app) => app.name == registrationAppName)) {
      registrationApp = Firebase.app(registrationAppName);
    } else {
      registrationApp = await Firebase.initializeApp(
        name: registrationAppName,
        options: Firebase.app().options,
      );
    }
    final registrationAuth = FirebaseAuth.instanceFor(app: registrationApp);

    final credential = await registrationAuth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final firebaseUser = credential.user;
    if (firebaseUser == null) {
      throw StateError('Firebase nije vratio kreirani nalog lekara.');
    }

    final normalizedName = name.trim().startsWith('Dr ')
        ? name.trim()
        : 'Dr ${name.trim()}';
    final user = AppUser(
      uid: firebaseUser.uid,
      name: normalizedName,
      email: (firebaseUser.email ?? email.trim()).toLowerCase(),
      role: UserRole.doctor,
      phone: phone.trim(),
    );
    final doctor = Doctor(
      uid: firebaseUser.uid,
      name: normalizedName,
      imageAsset: imageAsset.trim(),
      specialty: specialty.trim(),
      clinic: clinic.trim(),
      city: city.trim(),
      about: about.trim(),
      workHours: workHours.trim(),
      rating: 0,
      reviews: 0,
      years: 0,
      slots: const [
        '09:00',
        '09:30',
        '10:00',
        '10:30',
        '11:00',
        '11:30',
        '12:00',
        '12:30',
        '13:00',
        '13:30',
        '14:00',
        '14:30',
        '15:00',
        '15:30',
        '16:00',
      ],
    );

    final batch = _firestore.batch();
    batch.set(_users.doc(firebaseUser.uid), {
      ...user.toFirestore(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.set(_firestore.collection('doctors').doc(firebaseUser.uid), {
      ...doctor.toFirestore(),
      'uid': firebaseUser.uid,
      'createdAt': FieldValue.serverTimestamp(),
    });

    try {
      await batch.commit();
    } on FirebaseException {
      await firebaseUser.delete();
      rethrow;
    } finally {
      await registrationAuth.signOut();
    }

    return user;
  }

  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final firebaseUser = credential.user;
    if (firebaseUser == null) {
      throw StateError('Firebase nije vratio prijavljenog korisnika.');
    }

    try {
      final snapshot = await _users.doc(firebaseUser.uid).get();
      if (!snapshot.exists) {
        await _auth.signOut();
        throw const UserProfileMissingException();
      }

      final data = snapshot.data();
      if (data == null) {
        await _auth.signOut();
        throw const FormatException('Profil korisnika nije pronađen.');
      }
      return AppUser.fromFirestore(firebaseUser.uid, data);
    } on FirebaseException {
      await _auth.signOut();
      rethrow;
    } on FormatException {
      await _auth.signOut();
      rethrow;
    }
  }

  Future<AppUser> getCurrentProfile() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('Korisnik nije prijavljen.');
    final snapshot = await _users.doc(uid).get();
    if (!snapshot.exists || snapshot.data() == null) {
      throw const UserProfileMissingException();
    }
    return AppUser.fromFirestore(uid, snapshot.data()!);
  }

  Stream<List<AppUser>> watchUsers() {
    return _users
        .orderBy('name')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (document) =>
                    AppUser.fromFirestore(document.id, document.data()),
              )
              .toList(),
        );
  }

  Future<void> updatePatientName(String name) async {
    final firebaseUser = _auth.currentUser;
    if (firebaseUser == null) {
      throw StateError('Korisnik nije prijavljen.');
    }

    await _users.doc(firebaseUser.uid).update({'name': name.trim()});
  }

  Future<void> updatePatientProfile({
    required String name,
    required String phone,
  }) async {
    final firebaseUser = _auth.currentUser;
    if (firebaseUser == null) {
      throw StateError('Korisnik nije prijavljen.');
    }

    await _users.doc(firebaseUser.uid).update({
      'name': name.trim(),
      'phone': phone.trim(),
    });
  }

  Future<void> sendPasswordResetEmail(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());

  Future<void> signOut() => _auth.signOut();
}

class UserProfileMissingException implements Exception {
  const UserProfileMissingException();
}

String authErrorMessage(FirebaseAuthException error) {
  switch (error.code) {
    case 'email-already-in-use':
      return 'Nalog sa ovom e-adresom već postoji.';
    case 'invalid-email':
      return 'Unesite ispravnu e-adresu.';
    case 'weak-password':
      return 'Lozinka mora imati bar 6 znakova.';
    case 'user-not-found':
    case 'wrong-password':
    case 'invalid-credential':
      return 'E-adresa ili lozinka nisu ispravni.';
    case 'user-disabled':
      return 'Ovaj nalog je deaktiviran.';
    case 'too-many-requests':
      return 'Previše pokušaja. Pokušajte ponovo kasnije.';
    case 'network-request-failed':
      return 'Nema internet veze. Provjerite vezu i pokušajte ponovo.';
    case 'operation-not-allowed':
      return 'Prijava e-adresom i lozinkom nije omogućena u Firebaseu.';
    default:
      return error.message ?? 'Došlo je do greške pri radu sa nalogom.';
  }
}
