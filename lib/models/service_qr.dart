import 'dart:convert';

class ServiceQr {
  static const type = 'joules-service';

  static String encode(String serviceId) =>
      jsonEncode({'type': type, 'serviceId': serviceId});

  static String? parse(String? raw) {
    final text = raw?.trim() ?? '';
    if (text.isEmpty) return null;
    try {
      final data = jsonDecode(text);
      if (data is Map && data['type'] == type && data['serviceId'] is String) {
        final id = (data['serviceId'] as String).trim();
        return id.isEmpty ? null : id;
      }
    } on FormatException {
    }
    return null;
  }
}
