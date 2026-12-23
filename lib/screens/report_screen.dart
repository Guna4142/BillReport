import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../models.dart';
import '../pdf_report.dart';
import '../storage.dart';

class ReportScreen extends StatelessWidget {
  const ReportScreen({super.key, required this.store, required this.bill});

  final Store store;
  final Bill bill;

  String get _fileName {
    final safe = bill.customer.replaceAll(RegExp(r'[\\/:*?"<>|]'), '').trim();
    return 'Bill ${bill.number} $safe.pdf';
  }

  Future<void> _share() async {
    final bytes = await buildBillPdf(bill, store.ownerName, store.ownerPhone);
    await Printing.sharePdf(bytes: bytes, filename: _fileName);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('PDF preview')),
      body: PdfPreview(
        build: (_) => buildBillPdf(bill, store.ownerName, store.ownerPhone),
        pdfFileName: _fileName,
        allowSharing: false,
        canChangePageFormat: false,
        canChangeOrientation: false,
        canDebug: false,
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton.icon(
            icon: const Icon(Icons.share),
            label: const Text('Share on WhatsApp'),
            onPressed: _share,
          ),
        ),
      ),
    );
  }
}
