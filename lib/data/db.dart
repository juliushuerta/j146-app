import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/announcement.dart';
import '../models/app_user.dart';
import '../models/attendance.dart';
import '../models/church_service.dart';
import '../utils.dart';

class Db {
  static final _fs = FirebaseFirestore.instance;

  static CollectionReference<Map<String, dynamic>> get _users =>
      _fs.collection('users');
  static CollectionReference<Map<String, dynamic>> get _services =>
      _fs.collection('services');
  static CollectionReference<Map<String, dynamic>> get _attendance =>
      _fs.collection('attendance');

  static Stream<AppUser?> watchUser(String uid) => _users
      .doc(uid)
      .snapshots()
      .map((d) => d.exists ? AppUser.fromDoc(d) : null);

  static Future<void> createProfile({
    required String uid,
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
    required DateTime dateOfBirth,
    required String churchId,
    required Uint8List photo,
  }) =>
      _users.doc(uid).set({
        'firstName': firstName.trim(),
        'lastName': lastName.trim(),
        'name': '${firstName.trim()} ${lastName.trim()}',
        'phone': normalizePhone(phone),
        'email': email.trim().toLowerCase(),
        'dateOfBirth': dateKey(dateOfBirth),
        'churchId': churchId,
        'photo': base64Encode(photo),
        'role': 'member',
        'createdAt': FieldValue.serverTimestamp(),
      });

  static Future<void> updateProfile({
    required String uid,
    required String firstName,
    required String lastName,
    required String phone,
    required DateTime dateOfBirth,
    Uint8List? newPhoto,
  }) =>
      _users.doc(uid).update({
        'firstName': firstName.trim(),
        'lastName': lastName.trim(),
        'name': '${firstName.trim()} ${lastName.trim()}',
        'phone': normalizePhone(phone),
        'dateOfBirth': dateKey(dateOfBirth),
        if (newPhoto != null) 'photo': base64Encode(newPhoto),
      });

  static Future<void> setUserChurch(String uid, String churchId) =>
      _users.doc(uid).update({'churchId': churchId});

  static Stream<List<AppUser>> watchAllUsers() => _users
      .orderBy('name')
      .snapshots()
      .map((s) => s.docs.map(AppUser.fromDoc).toList());

  static Stream<List<ChurchService>> watchServices() => _services
      .orderBy('startsAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(ChurchService.fromDoc).toList());

  static Stream<ChurchService?> watchService(String id) => _services
      .doc(id)
      .snapshots()
      .map((d) => d.exists ? ChurchService.fromDoc(d) : null);

  static Future<ChurchService?> getService(String id) async {
    final d = await _services.doc(id).get();
    return d.exists ? ChurchService.fromDoc(d) : null;
  }

  static Future<String> createService({
    required String churchId,
    required String name,
    required DateTime startsAt,
  }) async {
    final ref = await _services.add({
      'churchId': churchId,
      'name': name.trim(),
      'startsAt': Timestamp.fromDate(startsAt),
      'active': true,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  static Future<void> setServiceActive(String id, bool active) =>
      _services.doc(id).update({'active': active});

  static CollectionReference<Map<String, dynamic>> get _announcements =>
      _fs.collection('announcements');

  static Stream<List<Announcement>> watchAnnouncements() => _announcements
      .orderBy('createdAt', descending: true)
      .limit(200)
      .snapshots()
      .map((s) => s.docs.map(Announcement.fromDoc).toList()
        ..sort((a, b) {
          if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
          return b.createdAt.compareTo(a.createdAt);
        }));

  static Future<void> saveAnnouncement(String? id, Announcement a,
      {bool notify = false}) {
    if (id == null) {
      return _announcements.add({
        ...a.toData(),
        'notify': notify,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    return _announcements.doc(id).update(a.toData());
  }

  static Future<void> setPinned(String id, bool pinned) =>
      _announcements.doc(id).update({'pinned': pinned});

  static Future<void> deleteAnnouncement(String id) =>
      _announcements.doc(id).delete();

  static String _attendanceId(String serviceId, String uid) =>
      '${serviceId}_$uid';

  static Future<bool> hasCheckedIn(String serviceId, String uid) async =>
      (await _attendance.doc(_attendanceId(serviceId, uid)).get()).exists;

  static Future<void> checkIn(ChurchService service, AppUser user) =>
      _attendance.doc(_attendanceId(service.id, user.uid)).set({
        'uid': user.uid,
        'serviceId': service.id,
        'churchId': service.churchId,
        'serviceName': service.name,
        'serviceStartsAt': Timestamp.fromDate(service.startsAt),
        'memberName': user.name,
        'memberEmail': user.email,
        'memberPhone': user.phone,
        'memberChurchId': user.churchId,
        'timestamp': FieldValue.serverTimestamp(),
      });

  static Stream<List<Attendance>> watchForMember(String uid) => _attendance
      .where('uid', isEqualTo: uid)
      .snapshots()
      .map((s) => s.docs.map(Attendance.fromDoc).toList()
        ..sort((a, b) => b.checkedInAt.compareTo(a.checkedInAt)));

  static Stream<List<Attendance>> watchForService(String serviceId) =>
      _attendance
          .where('serviceId', isEqualTo: serviceId)
          .snapshots()
          .map((s) => s.docs.map(Attendance.fromDoc).toList()
            ..sort((a, b) => a.checkedInAt.compareTo(b.checkedInAt)));

  static Future<int> countForService(String serviceId) async {
    final snap = await _attendance
        .where('serviceId', isEqualTo: serviceId)
        .count()
        .get();
    return snap.count ?? 0;
  }
}
