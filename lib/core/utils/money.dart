import 'dart:ui';

import 'package:decimal/decimal.dart';
import 'package:decimal/intl.dart';
import 'package:intl/intl.dart';

/// Exact money arithmetic on integer minor units (no binary floating point).
class Money {
  const Money._();

  static const Map<String, int> fractionDigitsByCurrency = {
    'CNY': 2,
    'USD': 2,
    'EUR': 2,
    'GBP': 2,
    'HKD': 2,
    'TWD': 2,
    'AUD': 2,
    'CAD': 2,
    'JPY': 0,
    'KRW': 0,
  };

  static int fractionDigits(String currency) =>
      fractionDigitsByCurrency[currency.toUpperCase()] ?? 2;

  static Decimal _scale(String currency) {
    var scale = Decimal.one;
    for (var i = 0; i < fractionDigits(currency); i++) {
      scale *= Decimal.fromInt(10);
    }
    return scale;
  }

  /// Converts a textual amount to integer minor units; returns null when invalid.
  static int? parseMinor(String? input, String currency) {
    if (input == null) return null;
    final text = input.trim();
    if (text.isEmpty) return null;
    final value = Decimal.tryParse(text);
    if (value == null || value < Decimal.zero) return null;
    return int.parse((value * _scale(currency)).toStringAsFixed(0));
  }

  /// unit price in minor units x quantity (exact decimal), rounded to minor unit.
  static int multiplyUnitPrice(int unitPriceMinor, Decimal quantity) {
    if (quantity <= Decimal.zero) return 0;
    return int.parse((Decimal.fromInt(unitPriceMinor) * quantity).toStringAsFixed(0));
  }

  static String formatMinor(
    int minor,
    String currency, {
    String locale = 'en_US',
  }) {
    final digits = fractionDigits(currency);
    final amount = (Decimal.fromInt(minor) / _scale(currency)).toDecimal();
    final formatter = DecimalFormatter(
      NumberFormat.currency(
        locale: locale,
        name: currency,
        decimalDigits: digits,
      ),
    );
    return formatter.format(amount);
  }

  static String formatMajor(
    Decimal amount,
    String currency, {
    String locale = 'en_US',
  }) {
    final formatter = DecimalFormatter(
      NumberFormat.currency(
        locale: locale,
        name: currency,
        decimalDigits: fractionDigits(currency),
      ),
    );
    return formatter.format(amount);
  }

  static String formatQuantity(Decimal quantity, {String locale = 'en_US'}) =>
      DecimalFormatter(NumberFormat.decimalPattern(locale)).format(quantity);

  /// Suggests a default currency from the device locale (PRD §8.1).
  static String currencyFromLocale(Locale locale) {
    switch (locale.countryCode?.toUpperCase()) {
      case 'CN':
        return 'CNY';
      case 'JP':
        return 'JPY';
      case 'KR':
        return 'KRW';
      case 'GB':
        return 'GBP';
      case 'HK':
        return 'HKD';
      case 'TW':
        return 'TWD';
      case 'AU':
        return 'AUD';
      case 'CA':
        return 'CAD';
      case 'DE':
      case 'FR':
      case 'IT':
      case 'ES':
      case 'NL':
      case 'IE':
      case 'PT':
      case 'FI':
      case 'AT':
      case 'BE':
        return 'EUR';
      default:
        return 'USD';
    }
  }
}
