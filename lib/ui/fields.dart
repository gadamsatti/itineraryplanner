// Form controls shared by the editors.

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import 'format.dart';
import 'widgets.dart';

/// Header + scrollable body + save button, used by every editor sheet.
class EditorSheet extends StatelessWidget {
  const EditorSheet({
    super.key,
    required this.title,
    required this.children,
    required this.onSave,
    this.onDelete,
    this.saveLabel = 'Save',
    this.formKey,
  });

  final String title;
  final List<Widget> children;
  final VoidCallback onSave;
  final VoidCallback? onDelete;
  final String saveLabel;
  final GlobalKey<FormState>? formKey;

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.92),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 12, 8),
            child: Row(children: [
              Expanded(
                child: Text(title,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
              ),
              if (onDelete != null)
                IconButton(
                  tooltip: 'Delete',
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: onDelete,
                ),
            ]),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              children: [
                for (var i = 0; i < children.length; i++)
                  Entrance(index: i, offset: 14, child: Padding(padding: const EdgeInsets.only(bottom: 14), child: children[i])),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton.icon(
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    onSave();
                  },
                  icon: const Icon(Icons.check_rounded),
                  label: Text(saveLabel, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

String? requiredText(String? v) => (v == null || v.trim().isEmpty) ? 'Required' : null;

String? amountValidator(String? v) => parseAmount(v ?? '') == null ? 'Enter a number' : null;


class AmountField extends StatelessWidget {
  const AmountField({super.key, required this.controller, required this.label, required this.currency, this.autofocus = false});

  final TextEditingController controller;
  final String label;
  final String currency;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      autofocus: autofocus,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      validator: amountValidator,
      decoration: InputDecoration(labelText: label, prefixText: currency.trim().isEmpty ? null : '$currency '),
    );
  }
}

/// A tappable tile that looks like a text field and opens a picker.
class PickerTile extends StatelessWidget {
  const PickerTile({super.key, required this.label, required this.value, required this.icon, required this.onTap, this.onClear});

  final String label;
  final String? value;
  final IconData icon;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Pressable(
      scale: 0.98,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(children: [
          Icon(icon, color: scheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
              const SizedBox(height: 2),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Text(
                  value ?? 'Not set',
                  key: ValueKey(value),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: value == null ? scheme.onSurfaceVariant : scheme.onSurface,
                  ),
                ),
              ),
            ]),
          ),
          if (onClear != null && value != null)
            IconButton(icon: const Icon(Icons.close_rounded, size: 18), onPressed: onClear)
          else
            const SizedBox(height: 40),
        ]),
      ),
    );
  }
}

Future<DateTime?> pickDate(BuildContext context, DateTime initial, {DateTime? first, DateTime? last}) {
  return showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: first ?? DateTime(2000),
    lastDate: last ?? DateTime(2100),
  );
}

Future<int?> pickMinutes(BuildContext context, int? initial) async {
  final t = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(hour: (initial ?? 9 * 60) ~/ 60, minute: (initial ?? 9 * 60) % 60),
  );
  return t == null ? null : t.hour * 60 + t.minute;
}

Future<DateTime?> pickDateTime(BuildContext context, DateTime initial) async {
  final d = await pickDate(context, initial);
  if (d == null || !context.mounted) return null;
  final m = await pickMinutes(context, initial.hour * 60 + initial.minute);
  if (m == null) return null;
  return DateTime(d.year, d.month, d.day, m ~/ 60, m % 60);
}

/// Row of selectable chips for an enum.
class ChoiceChips<T> extends StatelessWidget {
  const ChoiceChips({
    super.key,
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelected,
    this.icon,
    this.color,
  });

  final List<T> values;
  final T selected;
  final String Function(T) label;
  final IconData Function(T)? icon;
  final Color Function(T)? color;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final v in values)
          ChoiceChip(
            selected: v == selected,
            showCheckmark: false,
            avatar: icon == null
                ? null
                : Icon(icon!(v), size: 18, color: v == selected ? Colors.white : color?.call(v)),
            label: Text(label(v)),
            labelStyle: TextStyle(
              color: v == selected ? Colors.white : null,
              fontWeight: v == selected ? FontWeight.w700 : FontWeight.w500,
            ),
            selectedColor: color?.call(v) ?? Theme.of(context).colorScheme.primary,
            onSelected: (_) {
              HapticFeedback.selectionClick();
              onSelected(v);
            },
          ),
      ],
    );
  }
}

/// Picks one day of the trip.
class DayPicker extends StatelessWidget {
  const DayPicker({super.key, required this.trip, required this.selected, required this.onChanged});

  final Trip trip;
  final DateTime selected;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    final days = trip.days;
    return DropdownButtonFormField<DateTime>(
      initialValue: days.contains(selected) ? selected : days.first,
      decoration: const InputDecoration(labelText: 'Day', prefixIcon: Icon(Icons.calendar_today_rounded)),
      items: [
        for (var i = 0; i < days.length; i++)
          DropdownMenuItem(value: days[i], child: Text('Day ${i + 1} · ${fmtDayLong(days[i])}')),
      ],
      onChanged: (d) {
        if (d != null) onChanged(d);
      },
    );
  }
}

/// Estimated cost with a "per person / total" switch and a live group total.
class CostField extends StatefulWidget {
  const CostField({
    super.key,
    required this.controller,
    required this.perPerson,
    required this.onPerPersonChanged,
    required this.people,
    required this.currency,
    this.label = 'Estimated cost',
  });

  final TextEditingController controller;
  final bool perPerson;
  final ValueChanged<bool> onPerPersonChanged;
  final int people;
  final String currency;
  final String label;

  @override
  State<CostField> createState() => _CostFieldState();
}

class _CostFieldState extends State<CostField> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    super.dispose();
  }

  void _changed() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final v = parseAmount(widget.controller.text) ?? 0;
    final n = widget.people < 1 ? 1 : widget.people;
    final hint = widget.perPerson
        ? (v > 0 ? '× $n ${n == 1 ? 'person' : 'people'} = ${widget.currency}${fmtNumber(v * n)} for the group' : 'Multiplied by everyone on the trip')
        : 'One price for the whole group';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      AmountField(controller: widget.controller, label: widget.label, currency: widget.currency),
      const SizedBox(height: 10),
      SegmentedButton<bool>(
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(value: true, icon: Icon(Icons.person_rounded, size: 18), label: Text('Per person')),
          ButtonSegment(value: false, icon: Icon(Icons.groups_rounded, size: 18), label: Text('Whole group')),
        ],
        selected: {widget.perPerson},
        onSelectionChanged: (s) {
          HapticFeedback.selectionClick();
          widget.onPerPersonChanged(s.first);
        },
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: Row(key: ValueKey(hint), children: [
            Icon(widget.perPerson ? Icons.calculate_rounded : Icons.info_outline_rounded,
                size: 15, color: widget.perPerson ? scheme.primary : scheme.onSurfaceVariant),
            const SizedBox(width: 6),
            Expanded(
              child: Text(hint,
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: widget.perPerson ? scheme.primary : scheme.onSurfaceVariant)),
            ),
          ]),
        ),
      ),
    ]);
  }
}
