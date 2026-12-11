import 'package:cloud_firestore/cloud_firestore.dart';

class Therapy {
  final String? id;
  final String? prescribedByUid;
  final String name;
  final String dose;
  final String frequency;
  final String administrationRoute;
  final int? durationDays;
  final String description;
  final String instruction;
  final String time;
  final DateTime? startAt;
  final DateTime? endAt;
  bool taken;
  String? takenAt;

  Therapy({
    this.id,
    this.prescribedByUid,
    required this.name,
    this.dose = '',
    this.frequency = '',
    this.administrationRoute = '',
    this.durationDays,
    this.description = '',
    required this.instruction,
    required this.time,
    this.startAt,
    this.endAt,
    this.taken = false,
    this.takenAt,
  });

  factory Therapy.fromFirestore(String id, Map<String, dynamic> data) {
    final startAt = data['startAt'];
    final endAt = data['endAt'];
    final takenAt = data['takenAt'];
    return Therapy(
      id: id,
      prescribedByUid: data['prescribedByUid'] as String?,
      name: data['name'] as String? ?? '',
      dose: data['dose'] as String? ?? '',
      frequency: data['frequency'] as String? ?? '',
      administrationRoute: data['administrationRoute'] as String? ?? '',
      durationDays: (data['durationDays'] as num?)?.toInt(),
      description: data['description'] as String? ?? '',
      instruction: data['instruction'] as String? ?? '',
      time: data['time'] as String? ?? '',
      startAt: startAt is Timestamp ? startAt.toDate() : null,
      endAt: endAt is Timestamp ? endAt.toDate() : null,
      taken: data['taken'] as bool? ?? false,
      takenAt: takenAt is Timestamp
          ? '${takenAt.toDate().hour.toString().padLeft(2, '0')}:${takenAt.toDate().minute.toString().padLeft(2, '0')}'
          : takenAt as String?,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'prescribedByUid': prescribedByUid,
    'name': name,
    'dose': dose,
    'frequency': frequency,
    'administrationRoute': administrationRoute,
    'durationDays': durationDays,
    'description': description,
    'instruction': instruction,
    'time': time,
    'startAt': startAt,
    'endAt': endAt,
    'taken': taken,
    'takenAt': takenAt,
  };
}
