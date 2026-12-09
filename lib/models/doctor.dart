class Doctor {
  final String? uid;
  final String name;
  final String specialty;
  final String clinic;
  final String city;
  final String about;
  final String workHours;
  final double rating;
  final int reviews;
  final int years;
  final List<String> slots;
  final List<Map<String, dynamic>> availability;

  const Doctor({
    this.uid,
    required this.name,
    required this.specialty,
    required this.clinic,
    required this.city,
    required this.about,
    required this.workHours,
    required this.rating,
    required this.reviews,
    required this.years,
    required this.slots,
    this.availability = const [],
  });

  String get ratingText => rating.toString().replaceAll('.', ',');

  factory Doctor.fromFirestore(String uid, Map<String, dynamic> data) {
    return Doctor(
      uid: uid,
      name: data['name'] as String? ?? '',
      specialty: data['specialty'] as String? ?? '',
      clinic: data['clinic'] as String? ?? '',
      city: data['city'] as String? ?? '',
      about: data['about'] as String? ?? '',
      workHours: data['workHours'] as String? ?? '',
      rating: (data['rating'] as num?)?.toDouble() ?? 0,
      reviews: data['reviews'] as int? ?? 0,
      years: data['years'] as int? ?? 0,
      slots: List<String>.from(data['slots'] as List? ?? const []),
      availability: (data['availability'] as List? ?? const [])
          .whereType<Map>()
          .map((day) => Map<String, dynamic>.from(day))
          .toList(),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'name': name,
    'specialty': specialty,
    'clinic': clinic,
    'city': city,
    'about': about,
    'workHours': workHours,
    'rating': rating,
    'reviews': reviews,
    'years': years,
    'slots': slots,
    'availability': availability,
  };
}
