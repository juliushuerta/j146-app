import 'package:flutter_test/flutter_test.dart';
import 'package:joules/utils.dart';

void main() {
  group('ageOn', () {
    final dob = DateTime(2000, 6, 15);

    test('day before birthday', () {
      expect(ageOn(dob, DateTime(2026, 6, 14)), 25);
    });

    test('on birthday', () {
      expect(ageOn(dob, DateTime(2026, 6, 15)), 26);
    });

    test('earlier month', () {
      expect(ageOn(dob, DateTime(2026, 1, 1)), 25);
    });
  });

  test('dateKey round-trips', () {
    final d = DateTime(1999, 3, 7);
    expect(dateKey(d), '1999-03-07');
    expect(parseDateKey('1999-03-07'), d);
    expect(parseDateKey(''), isNull);
    expect(parseDateKey('nope'), isNull);
  });

  test('phone numbers', () {
    expect(isValidPhone('0917 123 4567'), isTrue);
    expect(isValidPhone('+63 917-123-4567'), isTrue);
    expect(isValidPhone('(02) 8123 4567'), isTrue);
    expect(isValidPhone('12345'), isFalse);
    expect(isValidPhone('0917abc4567'), isFalse);
    expect(normalizePhone('+63 (917) 123-4567'), '+639171234567');
  });

  test('csvCell quotes only when needed', () {
    expect(csvCell('Ana'), 'Ana');
    expect(csvCell('Cruz, Ana'), '"Cruz, Ana"');
    expect(csvCell('say "hi"'), '"say ""hi"""');
  });
}
