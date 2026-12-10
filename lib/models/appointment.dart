import 'package:cloud_firestore/cloud_firestore.dart';

class Appointment {
  final String? id;
  final String? patientUid;
  final String? doctorUid;
  final String? patientName;
  final DateTime? scheduledAt;
  final String doctorName;
  final String title;
  final String dateLabel;
  final String time;
  final bool upcoming;
  final String status;
  final String paymentStatus;
  final String? paymentMethod;
  final DateTime? paidAt;

  const Appointment({
    this.id,
    this.patientUid,
    this.doctorUid,
    this.patientName,
    this.scheduledAt,
    required this.doctorName,
    required this.title,
    required this.dateLabel,
    required this.time,
    required this.upcoming,
    required this.status,
    this.paymentStatus = 'not_recorded',
    this.paymentMethod,
    this.paidAt,
  });

  factory Appointment.fromFirestore(String id, Map<String, dynamic> data) {
    final scheduledAt = data['scheduledAt'];
    final paidAt = data['paidAt'];
    return Appointment(
      id: id,
      patientUid: data['patientUid'] as String?,
      doctorUid: data['doctorUid'] as String?,
      patientName: data['patientName'] as String?,
      scheduledAt: scheduledAt is Timestamp ? scheduledAt.toDate() : null,
      doctorName: data['doctorName'] as String? ?? '',
      title: data['title'] as String? ?? '',
      dateLabel: data['dateLabel'] as String? ?? '',
      time: data['time'] as String? ?? '',
      upcoming: data['upcoming'] as bool? ?? false,
      status: data['status'] as String? ?? '',
      paymentStatus: data['paymentStatus'] as String? ?? 'not_recorded',
      paymentMethod: data['paymentMethod'] as String?,
      paidAt: paidAt is Timestamp ? paidAt.toDate() : null,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'patientUid': patientUid,
    'doctorUid': doctorUid,
    'patientName': patientName,
    'scheduledAt': scheduledAt,
    'doctorName': doctorName,
    'title': title,
    'dateLabel': dateLabel,
    'time': time,
    'upcoming': upcoming,
    'status': status,
    'paymentStatus': paymentStatus,
    'paymentMethod': paymentMethod,
    'paidAt': paidAt,
  };
}
