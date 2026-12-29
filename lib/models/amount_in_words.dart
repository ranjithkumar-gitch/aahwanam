const _ones = [
  '', 'One', 'Two', 'Three', 'Four', 'Five', 'Six', 'Seven', 'Eight', 'Nine', //
  'Ten', 'Eleven', 'Twelve', 'Thirteen', 'Fourteen', 'Fifteen', 'Sixteen',
  'Seventeen', 'Eighteen', 'Nineteen',
];
const _tens = [
  '', '', 'Twenty', 'Thirty', 'Forty', 'Fifty', 'Sixty', 'Seventy', //
  'Eighty', 'Ninety',
];

/// [amount] in Indian words, e.g. "Rupees One Lakh Twenty Thousand Only".
/// Empty for zero.
String amountInWords(int amount) =>
    amount <= 0 ? '' : 'Rupees ${_words(amount)} Only';

String _words(int n) {
  if (n < 20) return _ones[n];
  if (n < 100) return '${_tens[n ~/ 10]} ${_ones[n % 10]}'.trim();
  final (unit, name) = switch (n) {
    >= 10000000 => (10000000, 'Crore'),
    >= 100000 => (100000, 'Lakh'),
    >= 1000 => (1000, 'Thousand'),
    _ => (100, 'Hundred'),
  };
  return '${_words(n ~/ unit)} $name ${_words(n % unit)}'.trim();
}
