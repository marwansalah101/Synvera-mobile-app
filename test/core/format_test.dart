import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synvera_mobile/core/format.dart';
import 'package:synvera_mobile/core/i18n.dart';

void main() {
  const en = L10n(arabic: false);
  const ar = L10n(arabic: true);

  group('numbers and money', () {
    test('group thousands and drop trailing zeros', () {
      expect(formatNumber(0), '0');
      expect(formatNumber(100), '100');
      expect(formatNumber(1240), '1,240');
      expect(formatNumber(1234567.5), '1,234,567.5');
      expect(formatNumber(1000.10), '1,000.1');
      expect(formatNumber(12.345), '12.35');
      expect(formatNumber(-1200), '-1,200');
      expect(formatNumber(-0.001), '0');
    });

    test('show the currency in each language, with Western digits', () {
      expect(en.money(1240), '1,240 EGP');
      expect(ar.money(1240), '1,240 ج.م');
      expect(en.money(18450.75), '18,450.75 EGP');
    });
  });

  group('times', () {
    test('turn the API 24-hour time into a 12-hour clock', () {
      expect(en.clock('09:30'), '9:30 AM');
      expect(en.clock('00:05:00'), '12:05 AM');
      expect(en.clock('12:00'), '12:00 PM');
      expect(en.clock('13:00:00'), '1:00 PM');
      expect(ar.clock('09:30'), '9:30 ص');
      expect(ar.clock('21:15'), '9:15 م');
    });

    test('give nothing for a missing or broken time', () {
      expect(en.clock(null), '');
      expect(en.clock('25:00'), '');
      expect(en.clock('9'), '');
      expect(parseClock('07:45'), 7 * 60 + 45);
    });

    test('count time ago from the given moment', () {
      final now = DateTime.utc(2026, 3, 10, 12);
      expect(en.ago(now.subtract(const Duration(seconds: 20)), now: now), 'now');
      expect(en.ago(now.subtract(const Duration(minutes: 5)), now: now), '5 min ago');
      expect(ar.ago(now.subtract(const Duration(hours: 3)), now: now), 'منذ 3 ساعة');
    });
  });

  group('days', () {
    final now = DateTime.utc(2026, 3, 10);

    test('name nearby days in words', () {
      expect(en.dayShort(DateTime.utc(2026, 3, 10), now: now), 'Today');
      expect(en.dayShort(DateTime.utc(2026, 3, 11), now: now), 'Tomorrow');
      expect(ar.dayShort(DateTime.utc(2026, 3, 9), now: now), 'أمس');
    });

    test('add the year only when it is not this year', () {
      expect(en.dayShort(DateTime.utc(2026, 3, 20), now: now), 'Fri 20 Mar');
      expect(en.dayShort(DateTime.utc(2025, 12, 31), now: now), 'Wed 31 Dec 2025');
      expect(ar.day(DateTime.utc(2026, 11, 12)), '12 نوفمبر 2026');
    });

    test('read and write API dates', () {
      expect(isoDay(DateTime.utc(2026, 1, 5)), '2026-01-05');
      expect(parseDay('2026-01-05T10:00:00Z'), DateTime.utc(2026, 1, 5));
      expect(parseDay('bad'), isNull);
      expect(en.dayIso(null), '');
    });
  });

  group('clinic time', () {
    test('is two hours ahead of UTC in winter', () {
      expect(toCairo(DateTime.utc(2026, 1, 15, 10)).hour, 12);
    });

    test('is three hours ahead from the last Friday of April', () {
      // 2026: summer time runs from Friday 24 April to Thursday 29 October.
      expect(toCairo(DateTime.utc(2026, 4, 23, 21, 59)).hour, 23);
      expect(toCairo(DateTime.utc(2026, 4, 23, 22)).day, 24);
      expect(toCairo(DateTime.utc(2026, 4, 23, 22)).hour, 1);
      expect(toCairo(DateTime.utc(2026, 7, 15, 10)).hour, 13);
    });

    test('goes back to two hours at the end of the last Thursday of October', () {
      expect(toCairo(DateTime.utc(2026, 10, 29, 20, 59)).hour, 23);
      expect(toCairo(DateTime.utc(2026, 10, 29, 21)).hour, 23);
      expect(toCairo(DateTime.utc(2026, 10, 29, 21)).day, 29);
    });
  });

  test('typed text reads in the direction of its first letter', () {
    expect(typedDirection('Prefers morning appointments.'), TextDirection.ltr);
    expect(typedDirection('500 mg twice a day'), TextDirection.ltr);
    expect(typedDirection('يفضل المواعيد الصباحية.'), TextDirection.rtl);
    expect(typedDirection('12/5 - حساسية من البنسلين'), TextDirection.rtl);
    expect(typedDirection('12/5'), isNull);
  });
}
