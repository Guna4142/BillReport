import 'package:flutter/material.dart';

import '../format.dart';
import '../models.dart';
import '../storage.dart';
import '../theme.dart';
import 'bill_form.dart';
import 'measure_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.store});

  final Store store;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _query = '';

  Store get store => widget.store;

  void _refresh() {
    if (mounted) setState(() {});
  }

  Future<void> _open(Bill bill) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => MeasureScreen(store: store, bill: bill),
      ),
    );
    _refresh();
  }

  Future<void> _newBill() async {
    final bill = await Navigator.push<Bill>(
      context,
      MaterialPageRoute(builder: (_) => BillFormScreen(store: store)),
    );
    if (bill != null && mounted) await _open(bill);
    _refresh();
  }

  Future<void> _actions(Bill bill) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final item in const [
              ('edit', Icons.edit_outlined, 'Edit details'),
              ('copy', Icons.copy_outlined, 'Duplicate'),
              ('delete', Icons.delete_outline, 'Delete'),
            ])
              ListTile(
                leading: Icon(item.$2),
                title: Text(item.$3),
                onTap: () => Navigator.pop(context, item.$1),
              ),
          ],
        ),
      ),
    );
    if (action == null || !mounted) return;
    if (action == 'edit') {
      await Navigator.push(
        context,
        MaterialPageRoute<Bill>(
          builder: (_) => BillFormScreen(store: store, bill: bill),
        ),
      );
    } else if (action == 'copy') {
      store.bills.insert(
        0,
        bill.copy(
          id: '${DateTime.now().microsecondsSinceEpoch}',
          number: nextBillNumber(store.bills),
          date: DateTime.now(),
        ),
      );
      await store.save();
    } else {
      final yes = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Delete this bill?'),
          content: Text(
            '${bill.customer}, bill ${bill.number}. '
            'This cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Keep it'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete'),
            ),
          ],
        ),
      );
      if (yes != true) return;
      store.bills.remove(bill);
      await store.save();
    }
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final month = store.bills
        .where((b) => b.date.year == now.year && b.date.month == now.month)
        .toList();
    final total = month.fold(0.0, (s, b) => s + b.netAmount);
    final q = _query.trim().toLowerCase();
    final shown = store.bills
        .where(
          (b) =>
              '${b.customer} ${b.site} ${b.number}'.toLowerCase().contains(q),
        )
        .toList();
    const tints = [amber, sky, Color(0xFFA78BFA)];

    return Scaffold(
      backgroundColor: ink,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Bill Report',
                    style: TextStyle(color: Colors.white70, fontSize: 15),
                  ),
                  FittedBox(
                    child: Text(
                      money(total),
                      style: const TextStyle(
                        color: amber,
                        fontSize: 44,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    'billed this month · ${month.length} '
                    '${month.length == 1 ? 'bill' : 'bills'}',
                    style: const TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Container(
                decoration: const BoxDecoration(
                  color: paper,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                ),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Column(
                  children: [
                    if (store.damaged)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 10),
                        child: Text(
                          'Saved bills could not be read. A copy of the old '
                          'data has been kept on this phone.',
                          style: TextStyle(color: danger),
                        ),
                      ),
                    TextField(
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.search),
                        hintText: 'Search customer, site or bill number',
                        isDense: true,
                      ),
                      onChanged: (v) => setState(() => _query = v),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: shown.isEmpty
                          ? Center(
                              child: Text(
                                store.bills.isEmpty
                                    ? 'No bills yet. Tap "New bill".'
                                    : 'Nothing matches.',
                                style: const TextStyle(color: muted),
                              ),
                            )
                          : ListView.builder(
                              itemCount: shown.length,
                              itemBuilder: (context, i) {
                                final b = shown[i];
                                return Card(
                                  color: Colors.white,
                                  child: ListTile(
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 6,
                                    ),
                                    leading: CircleAvatar(
                                      backgroundColor: tints[i % tints.length],
                                      foregroundColor: ink,
                                      child: Text(
                                        b.customer.characters.first
                                            .toUpperCase(),
                                      ),
                                    ),
                                    title: Text(
                                      b.customer,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    subtitle: Text(
                                      '${b.number} · ${shortDate(b.date)}'
                                      '${b.site.isEmpty ? '' : '\n${b.site}'}',
                                    ),
                                    trailing: Text(
                                      money(b.netAmount),
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    onTap: () => _open(b),
                                    onLongPress: () => _actions(b),
                                  ),
                                );
                              },
                            ),
                    ),
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: _newBill,
                            child: const Text('+ New bill'),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
