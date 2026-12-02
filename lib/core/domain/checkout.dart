enum CardBrand {
  visa('Card'),
  mastercard('Card'),
  amex('Card'),
  unknown('Card');

  const CardBrand(this.label);
  final String label;

  int get numberLength => this == CardBrand.amex ? 15 : 16;
  int get cvcLength => this == CardBrand.amex ? 4 : 3;
}

class Address {
  const Address({
    required this.fullName,
    required this.line1,
    this.line2 = '',
    required this.city,
    required this.postalCode,
    required this.phone,
  });

  static const empty = Address(fullName: '', line1: '', city: '', postalCode: '', phone: '');

  /// Pre-filled so the demo flow is quick; every field is still editable and validated.
  static const demo = Address(
    fullName: 'Alex Morgan',
    line1: '221 Market Street',
    line2: 'Apt 4B',
    city: 'San Francisco',
    postalCode: '94105',
    phone: '+1 415 555 0134',
  );

  final String fullName;
  final String line1;
  final String line2;
  final String city;
  final String postalCode;
  final String phone;

  String get oneLine => [line1, if (line2.trim().isNotEmpty) line2, '$city $postalCode'].join(', ');

  /// Field name → error message. Empty when the address is valid.
  Map<String, String> validate() {
    final errors = <String, String>{};
    if (fullName.trim().length < 2) errors['fullName'] = 'Enter your full name';
    if (line1.trim().isEmpty) errors['line1'] = 'Enter a street address';
    if (city.trim().isEmpty) errors['city'] = 'Enter a city';
    if (!RegExp(r'^[A-Za-z0-9 \-]{3,10}$').hasMatch(postalCode.trim())) {
      errors['postalCode'] = 'Enter a valid postal code';
    }
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 7 || digits.length > 15) errors['phone'] = 'Enter a valid phone number';
    return errors;
  }
}

/// Raw card form input as typed by the shopper.
class CardForm {
  const CardForm({this.number = '', this.expiry = '', this.cvc = '', this.holder = ''});

  final String number;
  final String expiry;
  final String cvc;
  final String holder;

  CardBrand get brand => PaymentValidator.brandOf(number);

  CardForm copyWith({String? number, String? expiry, String? cvc, String? holder}) => CardForm(
        number: number ?? this.number,
        expiry: expiry ?? this.expiry,
        cvc: cvc ?? this.cvc,
        holder: holder ?? this.holder,
      );

  /// Field name → error message. Empty when the card can be charged.
  Map<String, String> validate(DateTime now) {
    final errors = <String, String>{};
    final numberError = PaymentValidator.validateNumber(number);
    final expiryError = PaymentValidator.validateExpiry(expiry, now);
    final cvcError = PaymentValidator.validateCvc(cvc, brand);
    if (numberError != null) errors['number'] = numberError;
    if (expiryError != null) errors['expiry'] = expiryError;
    if (cvcError != null) errors['cvc'] = cvcError;
    if (holder.trim().length < 2) errors['holder'] = 'Enter the name on the card';
    return errors;
  }
}

/// Client-side card checks. A real app would hand the card to a payment provider's SDK;
/// these checks catch typos before that round trip.
class PaymentValidator {
  const PaymentValidator._();

  static String digitsOf(String input) => input.replaceAll(RegExp(r'\D'), '');

  static CardBrand brandOf(String number) {
    final d = digitsOf(number);
    if (d.startsWith('4')) return CardBrand.visa;
    if (d.startsWith('34') || d.startsWith('37')) return CardBrand.amex;
    if (d.length >= 2) {
      final two = int.parse(d.substring(0, 2));
      if (two >= 51 && two <= 55) return CardBrand.mastercard;
    }
    if (d.length >= 4) {
      final four = int.parse(d.substring(0, 4));
      if (four >= 2221 && four <= 2720) return CardBrand.mastercard;
    }
    return CardBrand.unknown;
  }

  /// Luhn (mod 10) checksum used by every major card network.
  static bool passesLuhn(String number) {
    final d = digitsOf(number);
    if (d.isEmpty) return false;
    var sum = 0;
    var doubleIt = false;
    for (var i = d.length - 1; i >= 0; i--) {
      var n = d.codeUnitAt(i) - 48;
      if (doubleIt) {
        n *= 2;
        if (n > 9) n -= 9;
      }
      sum += n;
      doubleIt = !doubleIt;
    }
    return sum % 10 == 0;
  }

  static String? validateNumber(String number) {
    final d = digitsOf(number);
    if (d.isEmpty) return 'Enter your card number';
    if (d.length < brandOf(d).numberLength) return 'Card number is incomplete';
    if (!passesLuhn(d)) return 'Check your card number';
    return null;
  }

  /// [expiry] is `MM/YY`. A card is valid until the end of its expiry month.
  static String? validateExpiry(String expiry, DateTime now) {
    final match = RegExp(r'^(\d{2})/(\d{2})$').firstMatch(expiry.trim());
    if (match == null) return 'Use MM/YY';
    final month = int.parse(match.group(1)!);
    final year = 2000 + int.parse(match.group(2)!);
    if (month < 1 || month > 12) return 'Invalid month';
    if (year < now.year || (year == now.year && month < now.month)) return 'This card has expired';
    return null;
  }

  static String? validateCvc(String cvc, CardBrand brand) {
    final d = digitsOf(cvc);
    if (d.length != brand.cvcLength || d.length != cvc.trim().length) {
      return '${brand.cvcLength} digits';
    }
    return null;
  }

  /// `Card •••• 4242`
  static String label(String number) {
    final d = digitsOf(number);
    final last4 = d.length >= 4 ? d.substring(d.length - 4) : d;
    return '${brandOf(d).label} •••• $last4';
  }
}
