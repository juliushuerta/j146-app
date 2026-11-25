import 'dart:convert';

/// What a service's QR code contains:
/// `{"type":"joules-service","serviceId":"..."}`.
class ServiceQr {
  static const type = 'joules-service';

  static String encode(String serviceId) =>
      jsonEncode({'type': type, 'serviceId': serviceId});

  /// The service ID in a J146 service code, or null for any other QR.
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
      // Not JSON.
    }
    return null;
  }
}
