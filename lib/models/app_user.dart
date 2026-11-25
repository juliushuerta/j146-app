import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../utils.dart';

/// A member's profile, stored at `users/{uid}`.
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

  /// Chosen once at sign-up; only an admin can change it afterwards.
  final String churchId;

  /// 'member' or 'admin'. Admins are set in the Firebase console.
  final String role;

  /// Small square JPEG of the profile picture (stored as base64).
  final Uint8List? photo;

  /// "First Last". Also stored as `name` for sorting and older screens.
  String get name => '$firstName $lastName'.trim();

  bool get isAdmin => role == 'admin';

  int? get age =>
      dateOfBirth == null ? null : ageOn(dateOfBirth!, DateTime.now());

  factory AppUser.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    // Accounts made before first/last names were separate only have `name`.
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
