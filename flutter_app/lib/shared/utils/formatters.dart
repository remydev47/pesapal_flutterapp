import 'package:intl/intl.dart';

/// Format amount as KES with commas
String formatKes(double amount) {
  final formatter = NumberFormat('#,##0.00', 'en_US');
  return 'KES ${formatter.format(amount)}';
}

/// Format date as "Feb 18, 2026 · 14:30"
String formatDate(DateTime date) {
  return DateFormat('MMM d, yyyy · HH:mm').format(date);
}

/// Format date as "February 18, 2026 · 14:30"
String formatDateLong(DateTime date) {
  return DateFormat('MMMM d, yyyy · HH:mm').format(date);
}

/// Mask card number showing only last 4 digits
String maskCardNumber(String number) {
  final clean = number.replaceAll(' ', '');
  if (clean.length < 4) return clean;
  return '•••• •••• •••• ${clean.substring(clean.length - 4)}';
}

/// Format card number with spaces every 4 digits
String formatCardNumber(String input) {
  final clean = input.replaceAll(RegExp(r'\D'), '');
  final buffer = StringBuffer();
  for (int i = 0; i < clean.length && i < 16; i++) {
    if (i > 0 && i % 4 == 0) buffer.write(' ');
    buffer.write(clean[i]);
  }
  return buffer.toString();
}
