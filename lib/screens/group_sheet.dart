import 'package:flutter/material.dart';

import '../measure.dart';
import '../models.dart';
import '../theme.dart';
import 'voice_sheet.dart';

class GroupResult {
  const GroupResult.save(Group this.group) : delete = false;
  const GroupResult.remove() : group = null, delete = true;
  final Group? group;
  final bool delete;
}

const presetNames = [
  'Column box',
  'Roof slabs',
  'Foot steps',
  'Lift beam',
  'Beam side',
];

Future<GroupResult?> showGroupSheet(
  BuildContext context, {
  Group? current,
  Group? editing,
}) => showModalBottomSheet<GroupResult>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => _GroupSheet(current: current, editing: editing),
);

class _GroupSheet extends StatefulWidget {
  const _GroupSheet({this.current, this.editing});

  final Group? current;
  final Group? editing;

  @override
  State<_GroupSheet> createState() => _GroupSheetState();
}

class _GroupSheetState extends State<_GroupSheet> {
  late final Group? _from = widget.editing ?? widget.current;
  late Unit _unit = _from?.unit ?? Unit.sqft;
  late bool _deduct = widget.editing?.deduct ?? false;
  late final _name = TextEditingController(text: widget.editing?.name);
  late final _rate = TextEditingController(
    text: _from == null || _from!.rate == 0
        ? ''
        : _from!.rate.toString().replaceAll(RegExp(r'\.0$'), ''),
  );

  @override
  void dispose() {
    _name.dispose();
    _rate.dispose();
    super.dispose();
  }

  void _done(String raw) {
    final name = raw.trim();
    if (name.isEmpty) return;
    final rate = double.tryParse(_rate.text.trim()) ?? 0;
    final old = widget.editing;
    // Changing the unit must not leave rows that no longer make sense.
    if (old != null &&
        old.rows.any((r) => parseMeasurement(r, _unit).value == null)) {
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          content: const Text(
            'Some rows do not fit that unit. Delete them first, or make a '
            'new group.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }
    Navigator.pop(
      context,
      GroupResult.save(
        Group(
          name: name,
          unit: _unit,
          rate: rate < 0 ? 0 : rate,
          deduct: _deduct,
          rows: old?.rows,
        ),
      ),
    );
  }

  Future<void> _delete() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete "${widget.editing!.name}"?'),
        content: const Text('All its measurements are deleted too.'),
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
    if (yes == true && mounted) {
      Navigator.pop(context, const GroupResult.remove());
    }
  }

  Widget _choice(String label, bool selected, VoidCallback onTap) => ChoiceChip(
    label: Text(label),
    selected: selected,
    selectedColor: amber,
    onSelected: (_) => onTap(),
  );

  @override
  Widget build(BuildContext context) {
    final isNew = widget.editing == null;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isNew ? 'New group' : 'Edit group',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  _choice(
                    'Add',
                    !_deduct,
                    () => setState(() => _deduct = false),
                  ),
                  _choice(
                    'Deduct',
                    _deduct,
                    () => setState(() => _deduct = true),
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                children: [
                  for (final u in Unit.values)
                    _choice(
                      u.label,
                      u == _unit,
                      () => setState(() => _unit = u),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _rate,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: 'Rate per ${_unit.short} (optional)',
                  prefixText: '\u20b9 ',
                ),
              ),
              if (isNew) ...[
                const SizedBox(height: 12),
                const Text(
                  'Tap a name to create',
                  style: TextStyle(color: muted, fontWeight: FontWeight.w700),
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final n in presetNames)
                      ActionChip(label: Text(n), onPressed: () => _done(n)),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                controller: _name,
                textCapitalization: TextCapitalization.sentences,
                onSubmitted: _done,
                decoration: InputDecoration(
                  labelText: isNew ? 'Or type a name' : 'Group name',
                  suffixIcon: IconButton(
                    tooltip: 'Say the name',
                    icon: const Icon(Icons.mic),
                    onPressed: () async {
                      final heard = await showNameVoiceSheet(context);
                      if (heard != null && mounted) _name.text = heard;
                    },
                  ),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => _done(_name.text),
                child: Text(isNew ? 'Create' : 'Save'),
              ),
              if (!isNew)
                TextButton(
                  onPressed: _delete,
                  child: const Text(
                    'Delete group',
                    style: TextStyle(color: danger),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
