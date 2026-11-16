/// Formats a count with thousands separators, e.g. "262,144".
String formatCount(int value) {
  final digits = value.abs().toString();
  final buffer = StringBuffer(value < 0 ? '-' : '');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

/// Formats a large count compactly, e.g. "7.0M" or "12.3K".
///
/// The unit is picked after rounding, so 999,960 reads "1.0M", not
/// "1000.0K".
String formatCompactCount(int value) {
  if (value < 1000) return '$value';
  final tenthsOfK = (value / 100).round();
  if (tenthsOfK < 10000) return _tenths(tenthsOfK, 'K');
  return _tenths((value / 100000).round(), 'M');
}

String _tenths(int tenths, String unit) =>
    '${tenths ~/ 10}.${tenths % 10}$unit';
