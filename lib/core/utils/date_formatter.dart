import 'package:intl/intl.dart';

/// Locale-aware date and currency formatting utilities.
///
/// [Interview note]: Using `intl` for formatting ensures that dates,
/// currencies, and numbers are displayed according to the user's locale.
/// For example, ₦1,000.00 in Nigeria vs 1 000,00 ₦ in France.
class DateFormatter {
  DateFormatter._();

  /// Format a DateTime as a human-readable date string.
  /// e.g., "Aug 9, 2026" (en) or "9 août 2026" (fr).
  static String formatDate(DateTime date, {String locale = 'en'}) {
    return DateFormat.yMMMd(locale).format(date);
  }

  /// Format a DateTime as a relative time string.
  /// e.g., "2 hours ago", "just now".
  static String formatRelative(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return DateFormat.yMMMd().format(date);
  }

  /// Format a DateTime as time only. e.g., "2:30 PM".
  static String formatTime(DateTime date, {String locale = 'en'}) {
    return DateFormat.jm(locale).format(date);
  }

  /// Format a DateTime as full date + time.
  static String formatFull(DateTime date, {String locale = 'en'}) {
    return DateFormat.yMMMd(locale).add_jm().format(date);
  }
}

class CurrencyFormatter {
  CurrencyFormatter._();

  /// Format an amount with the correct currency symbol and locale.
  ///
  /// [Interview note]: Naira (₦) formatting for Nigeria, Euro (€) for
  /// France, etc. The `intl` package handles grouping separators and
  /// decimal conventions per locale.
  static String format(
    double amount, {
    String currencyCode = 'NGN',
    String locale = 'en_NG',
  }) {
    final formatter = NumberFormat.currency(
      locale: locale,
      symbol: _currencySymbol(currencyCode),
      decimalDigits: 2,
    );
    return formatter.format(amount);
  }

  /// Format amount with compact notation for large numbers.
  /// e.g., ₦1.5M, ₦2.3K.
  static String formatCompact(
    double amount, {
    String currencyCode = 'NGN',
    String locale = 'en_NG',
  }) {
    final formatter = NumberFormat.compactCurrency(
      locale: locale,
      symbol: _currencySymbol(currencyCode),
      decimalDigits: 1,
    );
    return formatter.format(amount);
  }

  static String _currencySymbol(String code) {
    switch (code) {
      case 'NGN':
        return '₦';
      case 'USD':
        return '\$';
      case 'EUR':
        return '€';
      case 'GBP':
        return '£';
      default:
        return code;
    }
  }
}
