import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../utils.dart';

class AppUser {
  const AppUser({
    required this.uid,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
    required this.dateOfBirth,
    required this.churchId,
    this.role = 'member',
    this.photo,
  });

  final String uid;
  final String firstName;
  final String lastName;
  final String email;
  final String phone;
  final DateTime? dateOfBirth;

  final String churchId;

  final String role;

  final Uint8List? photo;

  String get name => '$firstName $lastName'.trim();

  bool get isAdmin => role == 'admin';

  int? get age =>
      dateOfBirth == null ? null : ageOn(dateOfBirth!, DateTime.now());

  factory AppUser.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    final full = (d['name'] as String? ?? '').trim();
    final space = full.indexOf(' ');
    final first = d['firstName'] as String? ??
        (space == -1 ? full : full.substring(0, space));
    final last = d['lastName'] as String? ??
        (space == -1 ? '' : full.substring(space + 1).trim());
    return AppUser(
      uid: doc.id,
      firstName: first,
      lastName: last,
      email: d['email'] as String? ?? '',
      phone: d['phone'] as String? ?? '',
      dateOfBirth: parseDateKey(d['dateOfBirth'] as String?),
      churchId: d['churchId'] as String? ?? '',
      role: d['role'] as String? ?? 'member',
      photo: _decode(d['photo']),
    );
  }

  static Uint8List? _decode(Object? v) {
    if (v is! String || v.isEmpty) return null;
    try {
      return base64Decode(v);
    } on FormatException {
      return null;
    }
  }
}
