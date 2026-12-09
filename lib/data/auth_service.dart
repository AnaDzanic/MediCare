import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_user.dart';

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
