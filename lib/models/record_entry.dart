import 'package:cloud_firestore/cloud_firestore.dart';

class RecordEntry {
  final String? id;
  final String? doctorUid;
  final DateTime? createdAt;
  final String date;
  final String doctorName;
  final String diagnosis;
  final String note;
  final String followUpSpecialty;
  final DateTime? followUpAt;
  final String followUpRecommendation;

  const RecordEntry({
    this.id,
    this.doctorUid,
    this.createdAt,
    required this.date,
    required this.doctorName,
    required this.diagnosis,
    required this.note,
    this.followUpSpecialty = '',
    this.followUpAt,
    this.followUpRecommendation = '',
  });

  factory RecordEntry.fromFirestore(String id, Map<String, dynamic> data) {
    final createdAt = data['createdAt'];
    final followUpAt = data['followUpAt'];
    return RecordEntry(
      id: id,
      doctorUid: data['doctorUid'] as String?,
      createdAt: createdAt is Timestamp ? createdAt.toDate() : null,
      date: data['date'] as String? ?? '',
      doctorName: data['doctorName'] as String? ?? '',
      diagnosis: data['diagnosis'] as String? ?? '',
      note: data['note'] as String? ?? '',
      followUpSpecialty: data['followUpSpecialty'] as String? ?? '',
      followUpAt: followUpAt is Timestamp ? followUpAt.toDate() : null,
      followUpRecommendation: data['followUpRecommendation'] as String? ?? '',
    );
  }

  Map<String, dynamic> toFirestore() => {
    'doctorUid': doctorUid,
    'createdAt': createdAt,
    'date': date,
    'doctorName': doctorName,
    'diagnosis': diagnosis,
    'note': note,
    'followUpSpecialty': followUpSpecialty,
    'followUpAt': followUpAt,
    'followUpRecommendation': followUpRecommendation,
  };
}
