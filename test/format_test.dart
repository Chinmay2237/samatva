import 'package:flutter_test/flutter_test.dart';
import 'package:samatva/core/format.dart';

void main() {
  group('money', () {
    test('formats whole rupees without decimals in INR locale', () {
      expect(money(18447000), '₹1,84,470');
    });

    test('shows decimals for fractional minor units', () {
      expect(money(184470), '₹1,844.70');
    });

    test('formats other currencies with two decimals when asked', () {
      expect(money(184470, currency: 'USD', showDecimals: true), '\$1,844.70');
    });

    test('compacts large amounts', () {
      final compact = money(18447000, compact: true);
      expect(compact.contains('₹'), isTrue);
      expect(compact.length, lessThan(money(18447000).length));
    });

    test('moneyAbs strips the sign', () {
      expect(moneyAbs(-250000), '₹2,500');
    });

    test('signedMoney marks the direction', () {
      expect(signedMoney(250000), '+₹2,500');
      expect(signedMoney(-250000), '−₹2,500');
      expect(signedMoney(0), '₹0');
    });

    test('balanceLabel describes who owes whom', () {
      expect(balanceLabel(0), 'Settled up');
      expect(balanceLabel(5000), 'You are owed ₹50');
      expect(balanceLabel(-5000), 'You owe ₹50');
    });
  });

  group('parseAmountToCents', () {
    test('parses plain and grouped amounts', () {
      expect(parseAmountToCents('1240'), 124000);
      expect(parseAmountToCents('1,240.50'), 124050);
      expect(parseAmountToCents('₹ 99.9'), 9990);
    });

    test('rounds to the nearest minor unit', () {
      expect(parseAmountToCents('10.005'), 1001);
    });

    test('rejects empty and negative input', () {
      expect(parseAmountToCents(''), isNull);
      expect(parseAmountToCents('   '), isNull);
      expect(parseAmountToCents('-10'), isNull);
      expect(parseAmountToCents('abc'), isNull);
    });
  });

  group('names', () {
    test('initials handles one and many words', () {
      expect(initials('Aarav'), 'AA');
      expect(initials('Aarav Sharma'), 'AS');
      expect(initials('  Meera  Rao  Nair '), 'MN');
      expect(initials(''), '?');
    });

    test('firstName falls back gracefully', () {
      expect(firstName('Aarav Sharma'), 'Aarav');
      expect(firstName('  '), 'there');
    });
  });

  group('sanitizeAmountInput', () {
    test('keeps one dot and two decimals', () {
      expect(sanitizeAmountInput('1a2.3.4'), '12.34');
      expect(sanitizeAmountInput('12.3456'), '12.34');
      expect(sanitizeAmountInput('.5'), '0.5');
      expect(sanitizeAmountInput('abc'), '');
    });
  });

  test('greetingFor follows the clock', () {
    expect(greetingFor(DateTime(2026, 1, 1, 2)), 'Late night,');
    expect(greetingFor(DateTime(2026, 1, 1, 8)), 'Good morning,');
    expect(greetingFor(DateTime(2026, 1, 1, 14)), 'Good afternoon,');
    expect(greetingFor(DateTime(2026, 1, 1, 19)), 'Good evening,');
    expect(greetingFor(DateTime(2026, 1, 1, 23)), 'Good night,');
  });
}
