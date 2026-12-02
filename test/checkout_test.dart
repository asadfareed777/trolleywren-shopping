import 'package:trolleywren/core/domain/checkout.dart';
import 'package:trolleywren/ui/checkout/card_formatters.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  group('PaymentValidator', () {
    test('detects the card brand', () {
      expect(PaymentValidator.brandOf('4242 4242 4242 4242'), CardBrand.visa);
      expect(PaymentValidator.brandOf('5555 5555 5555 4444'), CardBrand.mastercard);
      expect(PaymentValidator.brandOf('2223 0031 2200 3222'), CardBrand.mastercard);
      expect(PaymentValidator.brandOf('3782 822463 10005'), CardBrand.amex);
      expect(PaymentValidator.brandOf('6011 1111 1111 1117'), CardBrand.unknown);
      expect(PaymentValidator.brandOf(''), CardBrand.unknown);
    });

    test('Luhn checksum', () {
      expect(PaymentValidator.passesLuhn('4242424242424242'), isTrue);
      expect(PaymentValidator.passesLuhn('4242424242424241'), isFalse);
      expect(PaymentValidator.passesLuhn('378282246310005'), isTrue);
      expect(PaymentValidator.passesLuhn('5555555555554444'), isTrue);
      expect(PaymentValidator.passesLuhn(''), isFalse);
    });

    test('card number messages', () {
      expect(PaymentValidator.validateNumber(''), 'Enter your card number');
      expect(PaymentValidator.validateNumber('4242 4242'), 'Card number is incomplete');
      expect(PaymentValidator.validateNumber('4242 4242 4242 4241'), 'Check your card number');
      expect(PaymentValidator.validateNumber('4242 4242 4242 4242'), isNull);
      expect(PaymentValidator.validateNumber('3782 822463 10005'), isNull);
    });

    test('expiry is valid through the end of its month', () {
      expect(PaymentValidator.validateExpiry('12/26', fixedNow), isNull);
      expect(PaymentValidator.validateExpiry('01/27', fixedNow), isNull);
      expect(PaymentValidator.validateExpiry('11/26', fixedNow), 'This card has expired');
      expect(PaymentValidator.validateExpiry('13/27', fixedNow), 'Invalid month');
      expect(PaymentValidator.validateExpiry('1227', fixedNow), 'Use MM/YY');
    });

    test('CVC length depends on the brand', () {
      expect(PaymentValidator.validateCvc('123', CardBrand.visa), isNull);
      expect(PaymentValidator.validateCvc('12', CardBrand.visa), '3 digits');
      expect(PaymentValidator.validateCvc('1234', CardBrand.amex), isNull);
      expect(PaymentValidator.validateCvc('123', CardBrand.amex), '4 digits');
      expect(PaymentValidator.validateCvc('12a', CardBrand.visa), '3 digits');
    });

    test('display label', () {
      expect(PaymentValidator.label('4242 4242 4242 4242'), 'Card •••• 4242');
    });

    test('card form reports every invalid field', () {
      expect(const CardForm().validate(fixedNow).keys, containsAll(['number', 'expiry', 'cvc', 'holder']));
      const good = CardForm(number: '4242 4242 4242 4242', expiry: '12/29', cvc: '123', holder: 'Alex Morgan');
      expect(good.validate(fixedNow), isEmpty);
    });
  });

  group('Address', () {
    test('demo address is valid, empty address lists every required field', () {
      expect(Address.demo.validate(), isEmpty);
      expect(Address.empty.validate().keys.toSet(), {'fullName', 'line1', 'city', 'postalCode', 'phone'});
      expect(Address.demo.oneLine, '221 Market Street, Apt 4B, San Francisco 94105');
    });
  });

  group('Input formatters', () {
    TextEditingValue run(TextInputFormatter f, String text) =>
        f.formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: text));

    test('card number is grouped in fours and limited to 16 digits', () {
      expect(run(const CardNumberFormatter(), '4242424242424242').text, '4242 4242 4242 4242');
      expect(run(const CardNumberFormatter(), 'ab42-42 42').text, '4242 42');
      expect(run(const CardNumberFormatter(), '42424242424242429999').text, '4242 4242 4242 4242');
      expect(run(const CardNumberFormatter(), '4242 4').selection.baseOffset, 6);
    });

    test('expiry becomes MM/YY', () {
      expect(run(const ExpiryFormatter(), '12').text, '12');
      expect(run(const ExpiryFormatter(), '122').text, '12/2');
      expect(run(const ExpiryFormatter(), '1228').text, '12/28');
      expect(run(const ExpiryFormatter(), '12/2899').text, '12/28');
    });
  });
}
