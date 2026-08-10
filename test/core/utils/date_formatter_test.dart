import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:fintech_sync_demo/core/utils/date_formatter.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en', null);
  });

  group('DateFormatter & CurrencyFormatter', () {
    final testDate = DateTime(2026, 8, 9, 14, 30);

    test('formatDate formats DateTime according to locale', () {
      final formattedEn = DateFormatter.formatDate(testDate, locale: 'en');
      expect(formattedEn, contains('Aug 9, 2026'));
    });

    test('formatRelative produces relative string', () {
      final now = DateTime.now();
      final recent = now.subtract(const Duration(seconds: 10));
      expect(DateFormatter.formatRelative(recent), 'Just now');

      final minsAgo = now.subtract(const Duration(minutes: 5));
      expect(DateFormatter.formatRelative(minsAgo), '5m ago');

      final hoursAgo = now.subtract(const Duration(hours: 3));
      expect(DateFormatter.formatRelative(hoursAgo), '3h ago');
    });

    test('formatTime formats time only', () {
      final formattedTime = DateFormatter.formatTime(testDate, locale: 'en');
      expect(formattedTime, contains('2:30'));
      expect(formattedTime, contains('PM'));
    });

    test('CurrencyFormatter.format formats NGN correctly', () {
      final formatted = CurrencyFormatter.format(12500.50, currencyCode: 'NGN');
      expect(formatted, contains('₦'));
      expect(formatted, contains('12,500.50'));
    });

    test('CurrencyFormatter.formatCompact formats compact currency', () {
      final compact = CurrencyFormatter.formatCompact(
        1500000.0,
        currencyCode: 'NGN',
      );
      expect(compact, contains('₦'));
      expect(compact, contains('1.5M'));
    });
  });
}
