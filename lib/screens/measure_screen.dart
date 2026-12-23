import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../format.dart';
import '../measure.dart';
import '../models.dart';
import '../storage.dart';
import '../theme.dart';
import 'group_sheet.dart';
import 'report_screen.dart';
import 'voice_sheet.dart';

class MeasureScreen extends StatefulWidget {
  const MeasureScreen({super.key, required this.store, required this.bill});

  final Store store;
  final Bill bill;

  @override
  State<MeasureScreen> createState() => _MeasureScreenState();
}

class _MeasureScreenState extends State<MeasureScreen> {
  int _index = 0;
  String _typed = '';
  int? _editing;
  (Group, int, String)? _deleted;

  Bill get bill => widget.bill;
  Group? get group => bill.groups.isEmpty ? null : bill.groups[_index];

  void _change(VoidCallback f) {
    setState(f);
    widget.store.save();
  }

  void _select(int i) => setState(() {
    _index = i;
    _typed = '';
    _editing = null;
    _deleted = null;
  });

  void _key(String k) {
    if (_typed.length >= 30) return;
    HapticFeedback.selectionClick();
    setState(() => _typed += k);
  }

  void _backspace() {
    if (_typed.isEmpty) return;
    setState(
      () => _typed = _typed.substring(
        0,
        _typed.length - (_typed.endsWith("''") ? 2 : 1),
      ),
    );
  }

  void _commit() {
    final g = group!;
    final parsed = parseMeasurement(_typed, g.unit).value;
    if (parsed == null) return;
    _change(() {
      if (_editing != null) {
        g.rows[_editing!] = parsed.expression;
      } else {
        g.rows.add(parsed.expression);
      }
      _typed = '';
      _editing = null;
      _deleted = null;
    });
  }

  void _removeRow(int i) {
    final g = group!;
    _change(() {
      _deleted = (g, i, g.rows.removeAt(i));
      _editing = null;
      _typed = '';
    });
  }

  void _undo() {
    final (g, i, row) = _deleted!;
    _change(() {
      g.rows.insert(i, row);
      _deleted = null;
    });
  }

  Future<void> _newGroup() async {
    final result = await showGroupSheet(context, current: group);
    final created = result?.group;
    if (created == null || !mounted) return;
    _change(() => bill.groups.add(created));
    _select(bill.groups.length - 1);
  }

  Future<void> _editGroup(int i) async {
    final old = bill.groups[i];
    final result = await showGroupSheet(context, editing: old);
    if (result == null || !mounted) return;
    if (result.delete) {
      _change(() {
        bill.groups.removeAt(i);
        _index = 0;
        _typed = '';
        _editing = null;
        _deleted = null;
      });
    } else {
      _change(() => bill.groups[i] = result.group!);
      _select(i);
    }
  }

  Future<void> _voice() async {
    final expression = await showVoiceSheet(context, group!.unit);
    if (expression == null || !mounted) return;
    // The sheet only returns expressions that parse for this unit.
    setState(() => _typed = expression);
    _commit();
  }

  @override
  Widget build(BuildContext context) {
    final g = group;
    return PopScope(
      canPop: _editing == null,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          setState(() {
            _editing = null;
            _typed = '';
          });
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          titleSpacing: 0,
          toolbarHeight: 72,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                bill.customer,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 15),
              ),
              FittedBox(
                child: Text(
                  money(bill.netAmount),
                  style: const TextStyle(
                    color: amber,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'PDF and share',
              icon: const Icon(Icons.picture_as_pdf),
              onPressed: bill.groups.isEmpty
                  ? null
                  : () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            ReportScreen(store: widget.store, bill: bill),
                      ),
                    ),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              _tabs(),
              if (g == null)
                const Expanded(
                  child: Center(
                    child: Text(
                      'Tap "+ Group" to start measuring.',
                      style: TextStyle(color: muted),
                    ),
                  ),
                )
              else ...[
                _header(g.unit),
                Expanded(child: _rows(g)),
                if (_deleted != null)
                  Container(
                    color: ink,
                    padding: const EdgeInsets.only(left: 14),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Row deleted',
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                        TextButton(
                          onPressed: _undo,
                          child: const Text(
                            'UNDO',
                            style: TextStyle(color: amber),
                          ),
                        ),
                      ],
                    ),
                  ),
                _groupTotal(g),
                _pad(g),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _tabs() => Container(
    color: const Color(0xFFF1F5F9),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    child: Row(
      children: [
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < bill.groups.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Material(
                      color: i == _index ? ink : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => _select(i),
                        onLongPress: () => _editGroup(i),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 44),
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Text(
                            '${bill.groups[i].deduct ? '− ' : ''}'
                            '${bill.groups[i].name}',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: i == _index
                                  ? Colors.white
                                  : bill.groups[i].deduct
                                  ? danger
                                  : ink,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 6),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            textStyle: const TextStyle(fontWeight: FontWeight.w800),
          ),
          onPressed: _newGroup,
          child: const Text('+ Group'),
        ),
      ],
    ),
  );

  Widget _cells(List<Widget> cells, Widget last) => Row(
    children: [
      for (final c in cells)
        Expanded(
          child: Align(alignment: Alignment.centerRight, child: c),
        ),
      SizedBox(width: 44, child: last),
    ],
  );

  Widget _header(Unit unit) {
    const style = TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      color: muted,
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 4, 6),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: ink, width: 2)),
      ),
      child: _cells([
        for (final c in unit.columns) Text(c, style: style),
        Text(unit.short.toUpperCase(), style: style),
      ], const SizedBox()),
    );
  }

  Widget _rows(Group g) {
    if (g.rows.isEmpty) {
      return const Center(
        child: Text('No measurements yet.', style: TextStyle(color: muted)),
      );
    }
    // Newest row stays in view while typing.
    return Align(
      alignment: Alignment.topCenter,
      child: ListView.builder(
        reverse: true,
        shrinkWrap: true,
        itemCount: g.rows.length,
        itemBuilder: (context, reversed) {
          final i = g.rows.length - 1 - reversed;
          final expression = g.rows[i];
          return InkWell(
            onTap: () => setState(() {
              _editing = i;
              _typed = expression;
              _deleted = null;
            }),
            child: Container(
              padding: const EdgeInsets.only(left: 8, right: 4),
              decoration: BoxDecoration(
                color: _editing == i ? amberSoft : null,
                border: const Border(bottom: BorderSide(color: line)),
              ),
              child: _cells(
                [
                  for (final cell in tableCells(expression, g.unit))
                    FittedBox(
                      child: Text(cell, style: const TextStyle(fontSize: 17)),
                    ),
                  FittedBox(
                    child: Text(
                      '${g.deduct ? '−' : ''}'
                      '${g.rowQuantity(expression).toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: g.deduct ? danger : ink,
                      ),
                    ),
                  ),
                ],
                IconButton(
                  tooltip: 'Delete row',
                  icon: const Icon(Icons.close, size: 18, color: muted),
                  onPressed: () => _removeRow(i),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _groupTotal(Group g) {
    final style = TextStyle(
      fontWeight: FontWeight.w700,
      color: g.deduct ? danger : ink,
    );
    return Container(
      color: g.deduct ? dangerSoft : amberSoft,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${g.quantity.toStringAsFixed(2)} ${g.unit.short} × '
              '${money(g.rate)}',
              style: style,
            ),
          ),
          Text(money(g.sign * g.amount), style: style),
        ],
      ),
    );
  }

  Widget _pad(Group g) {
    final result = parseMeasurement(_typed, g.unit);
    final value = result.value;
    final keyHeight = (MediaQuery.sizeOf(context).height * 0.062).clamp(
      42.0,
      56.0,
    );

    Widget key(
      Widget child,
      VoidCallback? onTap, {
      Color color = const Color(0xFF1E293B),
      String? label,
      VoidCallback? onLong,
    }) => Expanded(
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: Semantics(
          button: true,
          label: label,
          child: Material(
            color: color,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: onTap,
              onLongPress: onLong,
              child: SizedBox(
                height: keyHeight,
                child: Center(child: child),
              ),
            ),
          ),
        ),
      ),
    );

    Widget text(String s, [Color c = Colors.white]) => Text(
      s,
      style: TextStyle(color: c, fontSize: 22, fontWeight: FontWeight.w700),
    );

    Widget digit(String d) => key(text(d), () => _key(d));
    Widget mark(String s, String label) => key(
      text(s, amber),
      () => _key(s),
      color: const Color(0xFF334155),
      label: label,
    );

    return Container(
      color: ink,
      padding: const EdgeInsets.fromLTRB(7, 7, 7, 9),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(3),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        SizedBox(
                          height: 34,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              _typed,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        Text(
                          value != null
                              ? '= ${value.quantity.toStringAsFixed(2)} '
                                    '${g.unit.short}'
                              : result.error!,
                          style: const TextStyle(fontSize: 12, color: muted),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  tooltip: 'Speak measurement',
                  style: IconButton.styleFrom(
                    backgroundColor: sky,
                    foregroundColor: ink,
                    minimumSize: const Size(56, 56),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.mic, size: 28),
                  onPressed: _voice,
                ),
              ],
            ),
          ),
          Row(
            children: [digit('7'), digit('8'), digit('9'), mark("'", 'Feet')],
          ),
          Row(
            children: [
              digit('4'),
              digit('5'),
              digit('6'),
              mark("''", 'Inches'),
            ],
          ),
          Row(
            children: [
              digit('1'),
              digit('2'),
              digit('3'),
              mark('*', 'Multiply'),
            ],
          ),
          Row(
            children: [
              digit('.'),
              digit('0'),
              key(
                const Icon(Icons.backspace_outlined, color: Color(0xFFFCA5A5)),
                _backspace,
                color: const Color(0xFF334155),
                label: 'Delete. Hold to clear',
                onLong: () => setState(() => _typed = ''),
              ),
              key(
                Text(
                  _editing == null ? 'Add' : 'Save',
                  style: const TextStyle(
                    color: ink,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                value == null ? null : _commit,
                color: value == null ? const Color(0xFF8A6A2A) : amber,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
