import 'package:intl/intl.dart';

int ageOn(DateTime dateOfBirth, DateTime today) {
  var age = today.year - dateOfBirth.year;
  final hadBirthday = today.month > dateOfBirth.month ||
      (today.month == dateOfBirth.month && today.day >= dateOfBirth.day);
  return hadBirthday ? age : age - 1;
}

String dateKey(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

DateTime? parseDateKey(String? s) {
  if (s == null || s.isEmpty) return null;
  final d = DateTime.tryParse(s);
  return d == null ? null : DateTime(d.year, d.month, d.day);
}

String normalizePhone(String s) => s.replaceAll(RegExp(r'[\s\-().]'), '');

bool isValidPhone(String s) =>
    RegExp(r'^\+?\d{10,15}$').hasMatch(normalizePhone(s));

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

final dateFormat = DateFormat('MMM d, y');
final timeFormat = DateFormat('h:mm a');
final dateTimeFormat = DateFormat('EEE, MMM d, y · h:mm a');

String csvCell(String v) =>
    RegExp(r'[",\n\r]').hasMatch(v) ? '"${v.replaceAll('"', '""')}"' : v;
