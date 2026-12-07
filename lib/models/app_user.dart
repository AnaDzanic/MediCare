enum UserRole { patient, doctor, admin }

extension UserRoleLabel on UserRole {
  String get label {
    if (this == UserRole.patient) return 'Pacijent';
    if (this == UserRole.doctor) return 'Lekar';
    return 'Administrator';
  }
}

class AppUser {
  final String? uid;
  final String name;
  final String email;
  final UserRole role;

  const AppUser({
    this.uid,
    required this.name,
    required this.email,
    required this.role,
  });

  factory AppUser.fromFirestore(String uid, Map<String, dynamic> data) {
    final name = data['name'];
    final email = data['email'];
    final roleName = data['role'];
    final role = UserRole.values.where((value) => value.name == roleName);

    if (data['uid'] != uid ||
        name is! String ||
        email is! String ||
        name.trim().isEmpty ||
        email.trim().isEmpty ||
        role.isEmpty) {
      throw const FormatException('Profil korisnika nije ispravno podešen.');
    }

    return AppUser(uid: uid, name: name, email: email, role: role.first);
  }

  Map<String, dynamic> toFirestore() => {
    'uid': uid,
    'name': name,
    'email': email,
    'role': role.name,
  };
}
