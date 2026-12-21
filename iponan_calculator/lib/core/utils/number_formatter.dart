import 'dart:math' as math;

class NumberFormatter {
  static String format(double value, {int decimals = 6}) {
    if (value.isNaN) return 'NaN';
    if (value.isInfinite) return value.isNegative ? '-∞' : '∞';
    if (value.abs() < 1e-12) return '0';
    if (value == value.truncateToDouble() && value.abs() < 1e12) {
      return value.toInt().toString();
    }
    if (value.abs() >= 1e12 || value.abs() < 1e-5) {
      return value
          .toStringAsExponential(decimals)
          .replaceAll(RegExp(r'\.?0+e'), 'e');
    }
    final factor = math.pow(10, decimals);
    final rounded = (value * factor).round() / factor;
    return rounded
        .toStringAsFixed(decimals)
        .replaceAllMapped(RegExp(r'(\.\d*?[1-9])0+$'), (m) => m[1]!)
        .replaceAll(RegExp(r'\.0+$'), '');
  }
}