import 'package:flutter_test/flutter_test.dart';
import 'package:bill_report/format.dart';
import 'package:bill_report/measure.dart';
import 'package:bill_report/models.dart';
import 'package:bill_report/voice.dart';

double? q(String s, [Unit u = Unit.sqft]) =>
    parseMeasurement(s, u).value?.quantity;

void main() {
  test('parser accepts the common ways of typing', () {
    expect(q("1'6''*10'*4"), 60);
    expect(q('1\'6"*10*4'), 60);
    expect(q('1\'6*10*4'), 60);
    expect(q('2x3'), 6);
    expect(q('2 × 3'), 6);
    expect(q('6\'\'*2\''), 1);
    expect(q('1\u20196\u201d*10'), 15);
    expect(q('.5*4'), 2);
  });
  test('parser rejects incomplete or wrong input', () {
    expect(q(''), null);
    expect(q('10'), null);
    expect(q('10*'), null);
    expect(q('a*2'), null);
    expect(q('2*3*4*5'), null);
    expect(q('0*5'), null);
  });
  test('units', () {
    expect(q('20*2', Unit.rft), 40);
    expect(q('10*2*3', Unit.cft), 60);
    expect(q('10*2', Unit.cft), null);
    expect(q('7', Unit.nos), 7);
    expect(tableCells("20'*2", Unit.rft), ["20'", '2']);
    expect(tableCells('10*12', Unit.sqft), ['10', '12', '1']);
  });
  test('totals with a deduction and mixed units', () {
    final bill = Bill(
      id: '1',
      customer: 'K',
      number: '014',
      date: DateTime(2026, 12, 23),
      groups: [
        Group(name: 'Column box', rate: 45, rows: ["1'6''*10'*4", "2'*10'*4"]),
        Group(name: 'Door', rate: 45, deduct: true, rows: ["3'*7'*2"]),
        Group(name: 'Roof', rate: 45, rows: ["12'6''*10'", "14'*11'"]),
        Group(name: 'Parapet', unit: Unit.rft, rate: 120, rows: ["20'*2"]),
      ],
    );
    expect(bill.netAmount, 21765);
    expect(bill.quantities[Unit.sqft], 377);
    expect(bill.quantities[Unit.rft], 40);
    expect(Bill.fromJson(bill.toJson()).netAmount, 21765);
    final copy = bill.copy(
      id: '2',
      number: nextBillNumber([bill]),
      date: DateTime(2027),
    );
    expect(copy.number, '015');
    copy.groups.first.rows.clear();
    expect(bill.groups.first.rows.length, 2);
  });
  test('money uses Indian grouping', () {
    expect(money(21765), '\u20b921,765');
    expect(money(1234567.5), '\u20b912,34,567.50');
    expect(money(-1890), '-\u20b91,890');
    expect(money(0), '\u20b90');
  });
  test('voice', () {
    expect(speechToExpression('பத்து அடி குணிக்கல் பன்னிரண்டு அடி'), "10'*12'");
    expect(
      speechToExpression('ஒன்றரை அடி இன்டு பத்து அடி இன்டு நாலு'),
      "1.5'*10'*4",
    );
    expect(
      speechToExpression('பத்து அடி ஆறு இஞ்ச் பெருக்கல் இரண்டு'),
      "10'6''*2",
    );
    expect(speechToExpression('இருபத்தைந்து அடி பை 2'), "25'*2");
    expect(speechToExpression('இருபத்தி ஒன்று இன்டு மூன்று'), '21*3');
    expect(speechToExpression('10 feet 6 by 12 feet'), "10'6''*12'");
    expect(speechToExpression('twenty five into four'), '25*4');
    expect(speechToExpression('10அடி x 12அடி'), "10'*12'");
    expect(speechToExpression('12.5 feet into 2.'), "12.5'*2");
    expect(speechToExpression('hello there'), null);
    expect(speechToExpression('10 12'), null);
    expect(speechToExpression('feet into 2'), null);
  });
}
