import 'package:cloud_firestore/cloud_firestore.dart';

/// A service (or event) at one church, stored at `services/{id}`.
/// Each service has its own QR code.
class ChurchService {
  const ChurchService({
    required this.id,
    required this.churchId,
    required this.name,
    required this.startsAt,
    required this.active,
  });

  final String id;
  final String churchId;
  final String name;
  final DateTime startsAt;

  /// Members can check in only while this is true.
  final bool active;

  factory ChurchService.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return ChurchService(
      id: doc.id,
      churchId: d['churchId'] as String? ?? '',
      name: d['name'] as String? ?? '',
      startsAt: (d['startsAt'] as Timestamp?)?.toDate() ?? DateTime(2000),
      active: d['active'] as bool? ?? false,
    );
  }
}
