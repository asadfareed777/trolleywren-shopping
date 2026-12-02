/// Money is kept in integer cents everywhere so totals never drift.
extension MoneyFormat on int {
  /// `318010` → `$3,180.10`, `-3180` → `-$31.80`.
  String get money {
    final negative = this < 0;
    final absolute = abs();
    final dollars = (absolute ~/ 100).toString();
    final cents = (absolute % 100).toString().padLeft(2, '0');
    final grouped = StringBuffer();
    for (var i = 0; i < dollars.length; i++) {
      if (i > 0 && (dollars.length - i) % 3 == 0) grouped.write(',');
      grouped.write(dollars[i]);
    }
    return '${negative ? '-' : ''}\$$grouped.$cents';
  }
}

/// [percent] of [cents], rounded half away from zero to the nearest cent.
int percentOf(int cents, num percent) => (cents * percent / 100).round();

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// `Tue, 1 Dec`
String shortDate(DateTime d) => '${_weekdays[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]}';
