import 'package:flutter_test/flutter_test.dart';
import 'package:equify/calendar.dart';

void main() {
  test('Alger Monday starts Sunday 23:00 UTC', () {
    expect(algerDay(DateTime.parse('2026-12-13T22:59:59Z')), DateTime.utc(2026,12,13));
    expect(algerDay(DateTime.parse('2026-12-13T23:00:00Z')), DateTime.utc(2026,12,14));
    expect(startOfWeek(algerDay(DateTime.parse('2026-12-13T23:00:00Z'))), DateTime.utc(2026,12,14));
  });
  test('Due date is 22:00 local', () {
    expect(dueInstant(DateTime.utc(2026,12,14)), DateTime.utc(2026,12,14,21));
    expect(dueDay('2026-12-14T21:00:00Z'), DateTime.utc(2026,12,14));
  });
  test('Week formatting across December', () {
    expect(weekLabel(DateTime.utc(2026,12,28)), '28 décembre 2026 – 3 janvier 2027');
  });
}
