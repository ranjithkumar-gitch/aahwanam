import 'package:aahwanam/models/amount_in_words.dart';
import 'package:aahwanam/models/host_validation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('mobile numbers need 10 digits starting 6 to 9', () {
    expect(validateMobile('9876543210'), isNull);
    expect(validateMobile('6000000000'), isNull);
    expect(validateMobile(''), 'Enter the mobile number');
    for (final short in ['987654321', '98765432101', '98765abcde']) {
      expect(validateMobile(short), 'Mobile number must be 10 digits');
    }
    expect(validateMobile('1234567890'), contains('start with'));
  });

  test('second mobile is optional but must differ', () {
    expect(validateSecondMobile('', '9876543210'), isNull);
    expect(validateSecondMobile('9876543211', '9876543210'), isNull);
    expect(validateSecondMobile('98', '9876543210'), contains('10 digits'));
    expect(
      validateSecondMobile('9876543210', '9876543210'),
      contains('different'),
    );
  });

  test('names take letters of any language', () {
    for (final name in ['Srinivas Rao', "K. O'Brien-Das", 'శ్రీనివాస్ రావు']) {
      expect(validateHostName(name), isNull, reason: name);
    }
    for (final name in ['', '  ', 'A', 'Ravi 9', '@@@']) {
      expect(validateHostName(name), isNotNull, reason: name);
    }
  });

  test('mobile input keeps 10 digits and drops the country code', () {
    String type(String text) => MobileInputFormatter()
        .formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: text))
        .text;
    expect(type('+91 98765 43210'), '9876543210');
    expect(type('09876543210'), '9876543210');
    expect(type('98765432109'), '9876543210');
    expect(type('98a7'), '987');
  });

  test('advance cannot exceed the total', () {
    expect(validateAdvance('', 1000), isNull);
    expect(validateAdvance('1000', 1000), isNull);
    expect(validateAdvance('1001', 1000), contains('₹1000'));
  });

  test('GST is a rate or a GST number', () {
    for (final gst in ['', '18', '18%', '2.5 %', '36abcde1234f1z5']) {
      expect(validateGst(gst), isNull, reason: gst);
    }
    for (final gst in ['abc', '180', '36ABCDE1234F1Z']) {
      expect(validateGst(gst), isNotNull, reason: gst);
    }
    expect(formatGst('18'), '18%');
    expect(formatGst('36abcde1234f1z5'), '36ABCDE1234F1Z5');
    expect(formatGst(''), '');
  });

  test('amounts are written in Indian words', () {
    expect(amountInWords(0), '');
    expect(amountInWords(20000), 'Rupees Twenty Thousand Only');
    expect(
      amountInWords(123456),
      'Rupees One Lakh Twenty Three Thousand Four Hundred Fifty Six Only',
    );
    expect(amountInWords(10000000), 'Rupees One Crore Only');
    expect(amountInWords(115), 'Rupees One Hundred Fifteen Only');
  });
}
