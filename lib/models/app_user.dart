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
  final String phone;

  const AppUser({
    this.uid,
    required this.name,
    required this.email,
    required this.role,
    this.phone = '',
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

    final phone = data['phone'];
    if (phone != null && phone is! String) {
      throw const FormatException('Telefon korisnika nije ispravno podešen.');
    }

    return AppUser(
      uid: uid,
      name: name,
      email: email,
      role: role.first,
      phone: phone as String? ?? '',
    );
  }

  Map<String, dynamic> toFirestore() => {
    'uid': uid,
    'name': name,
    'email': email,
    'role': role.name,
    'phone': phone,
  };
}
