/// Formats whole satang as Thai baht: `4500` → `฿45`, `4550` → `฿45.50`,
/// `125000` → `฿1,250`.
///
/// Money is stored and summed as integer satang everywhere; this is the only
/// place it turns into text.
String formatBaht(int satang) {
  final negative = satang < 0;
  final abs = satang.abs();
  final baht = abs ~/ 100;
  final rest = abs % 100;

  final digits = baht.toString();
  final grouped = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) grouped.write(',');
    grouped.write(digits[i]);
  }

  final cents = rest == 0 ? '' : '.${rest.toString().padLeft(2, '0')}';
  return '${negative ? '-' : ''}฿$grouped$cents';
}
