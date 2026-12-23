/// Bill data and totals. Pure Dart.
library;

import 'measure.dart';

class Group {
  Group({
    required this.name,
    this.unit = Unit.sqft,
    this.rate = 0,
    this.deduct = false,
    List<String>? rows,
  }) : rows = rows ?? [];

  String name;
  Unit unit;
  double rate;
  bool deduct;
  List<String> rows;

  double rowQuantity(String expression) =>
      parseMeasurement(expression, unit).value?.quantity ?? 0;

  double get quantity =>
      round2(rows.fold(0.0, (sum, r) => sum + rowQuantity(r)));
  double get amount => round2(quantity * rate);
  int get sign => deduct ? -1 : 1;

  Map<String, dynamic> toJson() => {
    'name': name,
    'unit': unit.name,
    'rate': rate,
    'deduct': deduct,
    'rows': rows,
  };

  factory Group.fromJson(Map<String, dynamic> j) => Group(
    name: j['name'] as String,
    unit: Unit.fromName(j['unit'] as String?),
    rate: (j['rate'] as num).toDouble(),
    deduct: j['deduct'] as bool,
    rows: List<String>.from(j['rows'] as List),
  );
}

class Bill {
  Bill({
    required this.id,
    required this.customer,
    this.site = '',
    required this.number,
    required this.date,
    List<Group>? groups,
  }) : groups = groups ?? [];

  final String id;
  String customer;
  String site;
  String number;
  DateTime date;
  List<Group> groups;

  double get netAmount =>
      round2(groups.fold(0.0, (s, g) => s + g.sign * g.amount));

  /// Net quantity for each unit. Different units are never added together.
  Map<Unit, double> get quantities {
    final out = <Unit, double>{};
    for (final g in groups) {
      out[g.unit] = round2((out[g.unit] ?? 0) + g.sign * g.quantity);
    }
    return out;
  }

  Bill copy({
    required String id,
    required String number,
    required DateTime date,
  }) {
    final json = toJson()
      ..['id'] = id
      ..['number'] = number
      ..['date'] = date.toIso8601String();
    return Bill.fromJson(json);
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'customer': customer,
    'site': site,
    'number': number,
    'date': date.toIso8601String(),
    'groups': [for (final g in groups) g.toJson()],
  };

  factory Bill.fromJson(Map<String, dynamic> j) => Bill(
    id: j['id'] as String,
    customer: j['customer'] as String,
    site: j['site'] as String? ?? '',
    number: j['number'] as String,
    date: DateTime.parse(j['date'] as String),
    groups: [
      for (final g in j['groups'] as List)
        Group.fromJson(Map<String, dynamic>.from(g as Map)),
    ],
  );
}

String nextBillNumber(Iterable<Bill> bills) {
  var max = 0;
  for (final b in bills) {
    final n = int.tryParse(b.number) ?? 0;
    if (n > max) max = n;
  }
  return '${max + 1}'.padLeft(3, '0');
}
