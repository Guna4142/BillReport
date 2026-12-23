/// Measurement units and the feet-and-inches parser. Pure Dart.
library;

enum Unit {
  sqft('Sqft', 'sqft', ['LENGTH', 'BREADTH', 'NOS'], 2),
  rft('Running ft', 'rft', ['LENGTH', 'NOS'], 1),
  cft('Cubic ft', 'cft', ['LENGTH', 'BREADTH', 'HEIGHT', 'NOS'], 3),
  nos('Numbers', 'nos', ['QTY'], 1);

  const Unit(this.label, this.short, this.columns, this.minFactors);
  final String label;
  final String short;
  final List<String> columns;
  final int minFactors;

  static Unit fromName(String? name) =>
      Unit.values.firstWhere((u) => u.name == name, orElse: () => Unit.sqft);
}

double round2(double v) => (v * 100).round() / 100;

/// Converts typed variants to the one stored form: ' for feet, '' for inches,
/// * for multiply.
String normalizeExpression(String raw) => raw
    .replaceAll(RegExp(r'\s+'), '')
    .replaceAll(RegExp('[\u2018\u2019\u2032]'), "'")
    .replaceAll(RegExp('["\u201c\u201d\u2033]'), "''")
    .replaceAll(RegExp('[xX\u00d7]'), '*');

final _inches = RegExp(r"^(\d*\.?\d+)''$");
final _feet = RegExp(r"^(\d*\.?\d+)'?$");
final _feetInches = RegExp(r"^(\d*\.?\d+)'(\d*\.?\d+)(?:'')?$");

double? parseFactor(String token) {
  var m = _inches.firstMatch(token);
  if (m != null) return double.parse(m[1]!) / 12;
  m = _feet.firstMatch(token);
  if (m != null) return double.parse(m[1]!);
  m = _feetInches.firstMatch(token);
  if (m != null) return double.parse(m[1]!) + double.parse(m[2]!) / 12;
  return null;
}

class Measurement {
  const Measurement(this.expression, this.quantity, this.factors);
  final String expression;
  final double quantity;
  final List<String> factors;
}

class ParseResult {
  const ParseResult.ok(Measurement this.value) : error = null;
  const ParseResult.fail(String this.error) : value = null;
  final Measurement? value;
  final String? error;
}

ParseResult parseMeasurement(String raw, Unit unit) {
  final s = normalizeExpression(raw);
  if (s.isEmpty) return const ParseResult.fail('Type a measurement');
  final parts = s.split('*');
  var product = 1.0;
  for (final part in parts) {
    final v = parseFactor(part);
    if (v == null) return const ParseResult.fail('Keep typing');
    product *= v;
  }
  if (parts.length < unit.minFactors) {
    return ParseResult.fail(
      unit == Unit.cft
          ? 'Need length * breadth * height'
          : 'Need length * breadth',
    );
  }
  if (unit != Unit.nos && parts.length > unit.columns.length) {
    return const ParseResult.fail('Too many * for this unit');
  }
  final q = round2(product);
  if (q <= 0) return const ParseResult.fail('Result is zero');
  return ParseResult.ok(Measurement(s, q, parts));
}

/// Cells for the measurement-book table. A missing last column (NOS) is 1.
List<String> tableCells(String expression, Unit unit) {
  if (unit == Unit.nos) return [expression];
  final parts = expression.split('*');
  return List.generate(
    unit.columns.length,
    (i) => i < parts.length ? parts[i] : '1',
  );
}
