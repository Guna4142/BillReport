import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'format.dart';
import 'measure.dart';
import 'models.dart';

Future<Uint8List> buildBillPdf(
  Bill bill,
  String ownerName,
  String ownerPhone,
) async {
  final regular = pw.Font.ttf(
    await rootBundle.load('assets/fonts/NotoSans-Regular.ttf'),
  );
  final bold = pw.Font.ttf(
    await rootBundle.load('assets/fonts/NotoSans-Bold.ttf'),
  );
  final doc = pw.Document(
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
  );
  final boldStyle = pw.TextStyle(fontWeight: pw.FontWeight.bold);
  const headerFill = pw.BoxDecoration(color: PdfColors.grey200);

  String signed(Group g, String s) => g.deduct ? '-$s' : s;

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      maxPages: 100,
      footer: (context) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text(
          'Page ${context.pageNumber} of ${context.pagesCount}',
          style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
        ),
      ),
      build: (context) => [
        if (ownerName.isNotEmpty)
          pw.Text(
            ownerName,
            style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
          ),
        if (ownerPhone.isNotEmpty) pw.Text(ownerPhone),
        pw.Divider(),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(bill.customer, style: boldStyle),
                if (bill.site.isNotEmpty) pw.Text(bill.site),
              ],
            ),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text('Bill ${bill.number}', style: boldStyle),
                pw.Text(shortDate(bill.date)),
              ],
            ),
          ],
        ),
        pw.SizedBox(height: 14),
        pw.TableHelper.fromTextArray(
          headerDecoration: headerFill,
          headerStyle: boldStyle,
          cellAlignments: {
            1: pw.Alignment.centerRight,
            2: pw.Alignment.centerRight,
            3: pw.Alignment.centerRight,
          },
          headers: ['Item', 'Quantity', 'Rate', 'Amount (\u20b9)'],
          data: [
            for (final g in bill.groups)
              [
                g.deduct ? 'Less: ${g.name}' : g.name,
                signed(g, '${g.quantity.toStringAsFixed(2)} ${g.unit.short}'),
                g.rate == 0 ? '-' : money(g.rate, symbol: false),
                money(g.sign * g.amount, symbol: false),
              ],
          ],
        ),
        pw.SizedBox(height: 8),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              bill.quantities.entries
                  .map((e) => '${e.value.toStringAsFixed(2)} ${e.key.short}')
                  .join('   '),
            ),
            pw.Text(
              'Net total: ${money(bill.netAmount)}',
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
            ),
          ],
        ),
        pw.SizedBox(height: 20),
        pw.Text(
          'Measurement details',
          style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
        ),
        for (final g in bill.groups) ...[
          pw.SizedBox(height: 10),
          pw.Text('${g.deduct ? 'Less: ' : ''}${g.name}', style: boldStyle),
          pw.TableHelper.fromTextArray(
            headerDecoration: headerFill,
            headerStyle: boldStyle,
            cellAlignment: pw.Alignment.centerRight,
            headers: ['#', ...g.unit.columns, g.unit.short.toUpperCase()],
            data: [
              for (var i = 0; i < g.rows.length; i++)
                [
                  '${i + 1}',
                  ...tableCells(g.rows[i], g.unit),
                  signed(g, g.rowQuantity(g.rows[i]).toStringAsFixed(2)),
                ],
            ],
          ),
        ],
      ],
    ),
  );
  return doc.save();
}
