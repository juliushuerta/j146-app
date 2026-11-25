import 'package:flutter_test/flutter_test.dart';
import 'package:joules/models/service_qr.dart';

void main() {
  test('round-trips a service code', () {
    expect(ServiceQr.parse(ServiceQr.encode('abc123')), 'abc123');
  });

  test('rejects anything that is not a Joules service code', () {
    expect(ServiceQr.parse(null), isNull);
    expect(ServiceQr.parse('   '), isNull);
    expect(ServiceQr.parse('Sunday Service'), isNull);
    expect(ServiceQr.parse('https://example.com'), isNull);
    expect(ServiceQr.parse('{"serviceId":"abc"}'), isNull);
    expect(ServiceQr.parse('{"type":"other","serviceId":"abc"}'), isNull);
    expect(ServiceQr.parse('{"type":"joules-service","serviceId":" "}'),
        isNull);
    expect(ServiceQr.parse('[1,2]'), isNull);
  });
}
