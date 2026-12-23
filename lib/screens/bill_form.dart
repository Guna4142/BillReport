import 'package:flutter/material.dart';

import '../format.dart';
import '../models.dart';
import '../storage.dart';

/// New bill, or edit the details of an existing one. Returns the bill.
class BillFormScreen extends StatefulWidget {
  const BillFormScreen({super.key, required this.store, this.bill});

  final Store store;
  final Bill? bill;

  @override
  State<BillFormScreen> createState() => _BillFormScreenState();
}

class _BillFormScreenState extends State<BillFormScreen> {
  late final _customer = TextEditingController(text: widget.bill?.customer);
  late final _site = TextEditingController(text: widget.bill?.site);
  late final _number = TextEditingController(
    text: widget.bill?.number ?? nextBillNumber(widget.store.bills),
  );
  late final _name = TextEditingController(text: widget.store.ownerName);
  late final _phone = TextEditingController(text: widget.store.ownerPhone);
  late DateTime _date = widget.bill?.date ?? DateTime.now();
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_customer, _site, _number, _name, _phone]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final store = widget.store;
    await store.saveOwner(_name.text.trim(), _phone.text.trim());
    var bill = widget.bill;
    if (bill == null) {
      bill = Bill(
        id: '${DateTime.now().microsecondsSinceEpoch}',
        customer: _customer.text.trim(),
        number: _number.text.trim(),
        date: _date,
      );
      store.bills.insert(0, bill);
    }
    bill
      ..customer = _customer.text.trim()
      ..site = _site.text.trim()
      ..number = _number.text.trim()
      ..date = _date;
    await store.save();
    if (mounted) Navigator.pop(context, bill);
  }

  Widget _field(TextEditingController c, String label, {TextInputType? type}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TextField(
          controller: c,
          keyboardType: type,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(labelText: label),
          onChanged: (_) => setState(() {}),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final ready =
        _customer.text.trim().isNotEmpty && _number.text.trim().isNotEmpty;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.bill == null ? 'New bill' : 'Bill details'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            _field(_customer, 'Customer name'),
            _field(_site, 'Site'),
            _field(_number, 'Bill number'),
            OutlinedButton.icon(
              icon: const Icon(Icons.calendar_today, size: 18),
              label: Text('Date: ${shortDate(_date)}'),
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2100),
                );
                if (picked != null && mounted) setState(() => _date = picked);
              },
            ),
            const Padding(
              padding: EdgeInsets.only(top: 22, bottom: 12),
              child: Text(
                'Your letterhead (saved once)',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            _field(_name, 'Your name'),
            _field(_phone, 'Your phone', type: TextInputType.phone),
            FilledButton(
              onPressed: ready && !_saving ? _save : null,
              child: Text(widget.bill == null ? 'Start bill' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }
}
