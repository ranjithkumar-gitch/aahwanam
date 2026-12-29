import 'package:flutter/services.dart';

/// Checks for the Host Details form. Each returns an error, or null if valid.

String? validateHostName(String? value) {
  final name = value?.trim() ?? '';
  if (name.isEmpty) return 'Enter the host name';
  // Letters of any language, so Telugu and Hindi names are accepted.
  final letters = RegExp(
    '^[\\p{L}\\p{M}\\u200C\\u200D .\'’-]+\$',
    unicode: true,
  );
  if (!letters.hasMatch(name)) return 'Use letters only, without numbers';
  if (name.length < 2) return 'Enter the full name';
  return null;
}

String? validateAddress(String? value) {
  final address = value?.trim() ?? '';
  if (address.isEmpty) return 'Enter the address';
  if (address.length < 10) return 'Enter the full address';
  return null;
}

String? validateMobile(String? value) {
  final mobile = value ?? '';
  if (mobile.isEmpty) return 'Enter the mobile number';
  if (!RegExp(r'^\d{10}$').hasMatch(mobile)) {
    return 'Mobile number must be 10 digits';
  }
  if (!RegExp('^[6-9]').hasMatch(mobile)) {
    return 'Mobile number must start with 6, 7, 8 or 9';
  }
  return null;
}

/// The second number is optional.
String? validateSecondMobile(String? value, String first) {
  if (value == null || value.isEmpty) return null;
  return validateMobile(value) ??
      (value == first ? 'Enter a different number from Mobile 1' : null);
}

/// The advance is optional, but can't be more than the [total].
String? validateAdvance(String? value, int total) {
  final advance = int.tryParse(value ?? '') ?? 0;
  return advance > total ? 'Advance cannot be more than ₹$total' : null;
}

/// Optional: a rate such as 18 or 18%, or a 15-character GST number.
String? validateGst(String? value) {
  final gst = value?.trim().toUpperCase() ?? '';
  if (gst.isEmpty) return null;
  final rate = RegExp(r'^(\d{1,2}(?:\.\d{1,2})?)\s*%?$').hasMatch(gst);
  final number = RegExp(
    r'^\d{2}[A-Z]{5}\d{4}[A-Z][A-Z\d]Z[A-Z\d]$',
  ).hasMatch(gst);
  return rate || number
      ? null
      : 'Enter a rate like 18%, or a 15-character GST number';
}

/// The GST entry as saved: "18" becomes "18%", and a GST number is in capitals.
String formatGst(String value) {
  final gst = value.trim().toUpperCase();
  return RegExp(r'^[\d.]+$').hasMatch(gst) ? '$gst%' : gst;
}

/// Keeps at most 10 digits, dropping the +91 or 0 from a pasted number.
class MobileInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 12 && digits.startsWith('91')) {
      digits = digits.substring(2);
    } else if (digits.length == 11 && digits.startsWith('0')) {
      digits = digits.substring(1);
    }
    if (digits.length > 10) digits = digits.substring(0, 10);
    if (digits == newValue.text) return newValue;
    return TextEditingValue(
      text: digits,
      selection: TextSelection.collapsed(offset: digits.length),
    );
  }
}
