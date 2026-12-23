/// Formats amounts in Indian Rupees (INR / ₹) using the Indian numbering system.
///
/// Example: 15000000 paise (150000.00 INR) -> "₹1,50,000.00"
class CurrencyFormatter {
  CurrencyFormatter._();

  static const String symbol = '₹';
  static const String code = 'INR';

  /// Converts rupees (double) to exact integer paise.
  static int rupeesToPaise(double rupees) => (rupees * 100).round();

  /// Converts integer paise to rupees (double).
  static double paiseToRupees(int paise) => paise / 100.0;

  /// Parses user rupee string (e.g. "1,50,000.50") to exact paise, or null if invalid.
  static int? tryParseToPaise(String raw) {
    final cleaned = raw.replaceAll('₹', '').replaceAll(',', '').trim();
    if (cleaned.isEmpty) return null;
    final parsed = double.tryParse(cleaned);
    if (parsed == null || parsed.isNaN || parsed.isInfinite) return null;
    return rupeesToPaise(parsed);
  }

  /// Formats integer paise in Indian numbering system, e.g., ₹1,50,000.00.
  static String formatPaise(
    int paise, {
    bool showDecimal = true,
    bool showPlusSign = false,
  }) {
    final isNegative = paise < 0;
    final absPaise = paise.abs();
    final integerPart = absPaise ~/ 100;
    final remainderPaise = absPaise % 100;

    final formattedInt = _formatIndianInteger(integerPart);
    final decimalPart =
        showDecimal ? '.${remainderPaise.toString().padLeft(2, '0')}' : '';

    final prefix = isNegative
        ? '-$symbol'
        : (showPlusSign && absPaise > 0 ? '+$symbol' : symbol);

    return '$prefix$formattedInt$decimalPart';
  }

  /// Formats double rupees in Indian numbering system, e.g., ₹1,50,000.00.
  static String formatRupees(
    double rupees, {
    bool showDecimal = true,
    bool showPlusSign = false,
  }) {
    return formatPaise(
      rupeesToPaise(rupees),
      showDecimal: showDecimal,
      showPlusSign: showPlusSign,
    );
  }

  /// Compact Indian formatting for charts (e.g. ₹1.5L, ₹25K, ₹850).
  static String formatCompactPaise(int paise) {
    final absRupees = paise.abs() / 100.0;
    final sign = paise < 0 ? '-' : '';
    if (absRupees >= 10000000) {
      return '$sign$symbol${(absRupees / 10000000).toStringAsFixed(1)}Cr';
    }
    if (absRupees >= 100000) {
      return '$sign$symbol${(absRupees / 100000).toStringAsFixed(1)}L';
    }
    if (absRupees >= 1000) {
      return '$sign$symbol${(absRupees / 1000).toStringAsFixed(1)}K';
    }
    return '$sign$symbol${absRupees.toStringAsFixed(0)}';
  }

  static String _formatIndianInteger(int value) {
    final digits = value.toString();
    if (digits.length <= 3) return digits;

    final lastThree = digits.substring(digits.length - 3);
    final rest = digits.substring(0, digits.length - 3);
    final buffer = StringBuffer();

    for (int i = 0; i < rest.length; i++) {
      buffer.write(rest[i]);
      final remainingFromEnd = rest.length - 1 - i;
      if (remainingFromEnd > 0 && remainingFromEnd.isEven) {
        buffer.write(',');
      }
    }
    buffer.write(',');
    buffer.write(lastThree);
    return buffer.toString();
  }
}
