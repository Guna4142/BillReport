/// Indian-style money and date text. Pure Dart.
library;

String money(double value, {bool symbol = true}) {
  final negative = value < -0.004;
  final fixed = value.abs().toStringAsFixed(2).split('.');
  var whole = fixed[0];
  if (whole.length > 3) {
    var head = whole.substring(0, whole.length - 3);
    final groups = <String>[];
    while (head.length > 2) {
      groups.insert(0, head.substring(head.length - 2));
      head = head.substring(0, head.length - 2);
    }
    groups.insert(0, head);
    whole = '${groups.join(',')},${whole.substring(whole.length - 3)}';
  }
  final paise = fixed[1] == '00' ? '' : '.${fixed[1]}';
  return '${negative ? '-' : ''}${symbol ? '\u20b9' : ''}$whole$paise';
}

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String shortDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';
