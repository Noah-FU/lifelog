import 'dart:ui';

import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifelog/core/utils/money.dart';

void main() {
  group('Money', () {
    test('parses decimal strings to integer minor units', () {
      expect(Money.parseMinor('12.34', 'USD'), 1234);
      expect(Money.parseMinor('0.1', 'USD'), 10);
      expect(Money.parseMinor('99.999', 'USD'), 10000);
      expect(Money.parseMinor('1200', 'JPY'), 1200);
      expect(Money.parseMinor('', 'USD'), isNull);
      expect(Money.parseMinor('-1.00', 'USD'), isNull);
      expect(Money.parseMinor('abc', 'USD'), isNull);
    });

    test('multiplies unit price by decimal quantity without float drift', () {
      expect(
        Money.multiplyUnitPrice(199, Decimal.parse('0.5')),
        100,
      );
      expect(
        Money.multiplyUnitPrice(1234, Decimal.parse('3')),
        3702,
      );
      expect(
        Money.multiplyUnitPrice(100, Decimal.parse('0.3')),
        30,
      );
    });

    test('formats minor units with currency symbol', () {
      expect(Money.formatMinor(1234, 'USD'), contains('12.34'));
      expect(Money.formatMinor(1200, 'JPY'), contains('1,200'));
    });

    test('suggests currency from device locale', () {
      expect(Money.currencyFromLocale(const Locale('zh', 'CN')), 'CNY');
      expect(Money.currencyFromLocale(const Locale('en', 'US')), 'USD');
      expect(Money.currencyFromLocale(const Locale('ja', 'JP')), 'JPY');
    });
  });
}
