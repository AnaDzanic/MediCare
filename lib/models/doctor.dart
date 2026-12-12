class Doctor {
  final String? uid;
  final String name;
  final String imageAsset;
  final String specialty;
  final String clinic;
  final String city;
  final String about;
  final String workHours;
  final double rating;
  final double ratingSum;
  final int reviews;
  final int years;
  final List<String> slots;
  final List<Map<String, dynamic>> availability;

  const Doctor({
    this.uid,
    required this.name,
    this.imageAsset = '',
    required this.specialty,
    required this.clinic,
    required this.city,
    required this.about,
    required this.workHours,
    required this.rating,
    double? ratingSum,
    required this.reviews,
    required this.years,
    required this.slots,
    this.availability = const [],
  }) : ratingSum = ratingSum ?? rating * reviews;

  String get ratingText => rating.toStringAsFixed(1).replaceAll('.', ',');

  factory Doctor.fromFirestore(String uid, Map<String, dynamic> data) {
    final name = data['name'] as String? ?? '';
    final storedImageAsset = data['imageAsset'] as String? ?? '';
    final defaultImageAsset = _defaultImageAsset(name);
    return Doctor(
      uid: uid,
      name: name,
      imageAsset: defaultImageAsset.isNotEmpty
          ? defaultImageAsset
          : storedImageAsset.trim().isNotEmpty
          ? storedImageAsset
          : '',
      specialty: data['specialty'] as String? ?? '',
      clinic: data['clinic'] as String? ?? '',
      city: data['city'] as String? ?? '',
      about: data['about'] as String? ?? '',
      workHours: data['workHours'] as String? ?? '',
      rating: (data['rating'] as num?)?.toDouble() ?? 0,
      reviews: data['reviews'] as int? ?? 0,
      ratingSum: (data['ratingSum'] as num?)?.toDouble(),
      years: data['years'] as int? ?? 0,
      slots: List<String>.from(data['slots'] as List? ?? const []),
      availability: (data['availability'] as List? ?? const [])
          .whereType<Map>()
          .map((day) => Map<String, dynamic>.from(day))
          .toList(),
    );
  }

  static String _defaultImageAsset(String doctorName) {
    const doctorImageAssets = {
      'Dr Ana Petrović': 'assets/images/doctors/ana.jpg',
      'Dr Marko Jovanović': 'assets/images/doctors/marko.jpg',
      'Dr Milica Savić': 'assets/images/doctors/milica.jpg',
      'Dr Nikola Ilić': 'assets/images/doctors/nikola.jpg',
      'Dr Jelena Marković': 'assets/images/doctors/jelena.jpg',
    };
    return doctorImageAssets[doctorName] ?? '';
  }

  Map<String, dynamic> toFirestore() => {
    'name': name,
    'imageAsset': imageAsset,
    'specialty': specialty,
    'clinic': clinic,
    'city': city,
    'about': about,
    'workHours': workHours,
    'rating': rating,
    'ratingSum': ratingSum,
    'reviews': reviews,
    'years': years,
    'slots': slots,
    'availability': availability,
  };
}
