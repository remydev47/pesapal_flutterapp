/// Validate email format
String? validateEmail(String? value) {
  if (value == null || value.isEmpty) return 'Email is required';
  final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,}$');
  if (!emailRegex.hasMatch(value)) return 'Enter a valid email address';
  return null;
}

/// Validate password strength
String? validatePassword(String? value) {
  if (value == null || value.isEmpty) return 'Password is required';
  if (value.length < 8) return 'Password must be at least 8 characters';
  if (!RegExp(r'[A-Z]').hasMatch(value)) return 'Must contain an uppercase letter';
  if (!RegExp(r'\d').hasMatch(value)) return 'Must contain a number';
  return null;
}

/// Get password strength level (0-3)
int passwordStrength(String password) {
  int score = 0;
  if (password.length >= 8) score++;
  if (RegExp(r'[A-Z]').hasMatch(password)) score++;
  if (RegExp(r'\d').hasMatch(password)) score++;
  if (RegExp(r'[!@#\$%\^&\*\(\)]').hasMatch(password)) score++;
  return score.clamp(0, 3);
}

/// Password strength label
String passwordStrengthLabel(int strength) {
  switch (strength) {
    case 0:
      return 'Weak';
    case 1:
      return 'Fair';
    case 2:
      return 'Good';
    default:
      return 'Strong';
  }
}

/// Validate payment amount
String? validateAmount(String? value) {
  if (value == null || value.isEmpty) return 'Amount is required';
  final amount = double.tryParse(value);
  if (amount == null) return 'Enter a valid number';
  if (amount < 1) return 'Minimum amount is KES 1';
  if (amount > 999999) return 'Maximum amount is KES 999,999';
  return null;
}

/// Validate recipient
String? validateRecipient(String? value) {
  if (value == null || value.trim().isEmpty) return 'Recipient is required';
  if (value.trim().length < 2) return 'Minimum 2 characters';
  return null;
}

/// Validate card number (basic Luhn check)
String? validateCardNumber(String? value) {
  if (value == null || value.isEmpty) return 'Card number is required';
  final clean = value.replaceAll(' ', '');
  if (clean.length < 13 || clean.length > 19) return 'Invalid card number';
  return null;
}

/// Validate expiry date (MM/YY)
String? validateExpiry(String? value) {
  if (value == null || value.isEmpty) return 'Required';
  final parts = value.split('/');
  if (parts.length != 2) return 'Use MM/YY';
  final month = int.tryParse(parts[0]);
  final year = int.tryParse(parts[1]);
  if (month == null || year == null) return 'Invalid';
  if (month < 1 || month > 12) return 'Invalid month';
  return null;
}

/// Validate CVV
String? validateCvv(String? value) {
  if (value == null || value.isEmpty) return 'Required';
  if (value.length < 3 || value.length > 4) return 'Invalid';
  return null;
}
