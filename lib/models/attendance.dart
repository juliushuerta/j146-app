import 'package:cloud_firestore/cloud_firestore.dart';

class Attendance {
  const Attendance({
    required this.id,
    required this.uid,
    required this.serviceId,
    required this.churchId,
    required this.serviceName,
    required this.serviceStartsAt,
    required this.memberName,
    required this.memberEmail,
    this.memberPhone = '',
    required this.memberChurchId,
    required this.checkedInAt,
  });

  final String id;
  final String uid;
  final String serviceId;

  final String churchId;
  final String serviceName;
  final DateTime serviceStartsAt;
  final String memberName;
  final String memberEmail;
  final String memberPhone;

  final String memberChurchId;
  final DateTime checkedInAt;

  bool get isVisit =>
      memberChurchId.isNotEmpty && churchId.isNotEmpty && churchId != memberChurchId;

  factory Attendance.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return Attendance(
      id: doc.id,
      uid: d['uid'] as String? ?? '',
      serviceId: d['serviceId'] as String? ?? '',
      churchId: d['churchId'] as String? ?? '',
      serviceName: d['serviceName'] as String? ?? '',
      serviceStartsAt:
          (d['serviceStartsAt'] as Timestamp?)?.toDate() ?? DateTime(2000),
      memberName: d['memberName'] as String? ?? '',
      memberEmail: d['memberEmail'] as String? ?? '',
      memberPhone: d['memberPhone'] as String? ?? '',
      memberChurchId: d['memberChurchId'] as String? ?? '',
      checkedInAt: (d['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
