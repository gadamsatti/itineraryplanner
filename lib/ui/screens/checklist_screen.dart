import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../meta.dart';
import '../widgets.dart';
import 'people_screen.dart';

class ChecklistScreen extends StatefulWidget {
  const ChecklistScreen({super.key, required this.tripId});
  final String tripId;

  @override
  State<ChecklistScreen> createState() => _ChecklistScreenState();
}

class _ChecklistScreenState extends State<ChecklistScreen> {
  final _input = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _add(Trip trip, String text) {
    final t = text.trim();
    if (t.isEmpty) return;
    trip.checklist.add(ChecklistItem(text: t));
    TripScope.read(context).touch(trip);
    _input.clear();
    HapticFeedback.lightImpact();
  }

  void _toggle(Trip trip, ChecklistItem item) {
    item.done = !item.done;
    TripScope.read(context).touch(trip);
    if (item.done) {
      HapticFeedback.lightImpact();
      if (trip.checklist.every((c) => c.done)) {
        showConfetti(context);
        toast(context, 'Everything ticked off. Ready to go! 🧳');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final trip = TripScope.of(context).byId(widget.tripId);
    if (trip == null) return const Scaffold();
    final done = trip.checklist.where((c) => c.done).length;
    final total = trip.checklist.length;
    final suggestions = checklistSuggestions
        .where((s) => !trip.checklist.any((c) => c.text.toLowerCase() == s.toLowerCase()))
        .toList();
    final ordered = [...trip.checklist.where((c) => !c.done), ...trip.checklist.where((c) => c.done)];
    return TripThemed(
      trip: trip,
      child: Builder(builder: (context) {
        final scheme = Theme.of(context).colorScheme;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Packing & to-dos'),
            actions: [
              if (done > 0)
                TextButton(
                  onPressed: () {
                    final removed = trip.checklist.where((c) => c.done).toList();
                    trip.checklist.removeWhere((c) => c.done);
                    final store = TripScope.read(context)..touch(trip);
                    toast(context, 'Cleared $done done item${done == 1 ? '' : 's'}', action: SnackBarAction(label: 'Undo', onPressed: () {
                      trip.checklist.addAll(removed);
                      store.touch(trip);
                    }));
                  },
                  child: const Text('Clear done'),
                ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(children: [
                    ProgressRing(
                      value: total == 0 ? 0 : done / total,
                      size: 72,
                      stroke: 8,
                      child: Text(total == 0 ? '0%' : '${(done / total * 100).round()}%',
                          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(total == 0 ? 'Start your list' : '$done of $total done',
                            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
                        Text(
                          total == 0
                              ? 'Packing, bookings to make, things to buy…'
                              : done == total
                                  ? 'All set. Have a great trip!'
                                  : '${total - done} to go',
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                      ]),
                    ),
                  ]),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _input,
                focusNode: _focus,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                onSubmitted: (v) {
                  _add(trip, v);
                  _focus.requestFocus();
                },
                decoration: InputDecoration(
                  hintText: 'Add an item',
                  prefixIcon: const Icon(Icons.add_task_rounded),
                  suffixIcon: IconButton(icon: const Icon(Icons.send_rounded), onPressed: () => _add(trip, _input.text)),
                ),
              ),
              if (suggestions.isNotEmpty) ...[
                const SizedBox(height: 10),
                SizedBox(
                  height: 40,
                  child: ListView(scrollDirection: Axis.horizontal, children: [
                    for (final s in suggestions)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ActionChip(avatar: const Icon(Icons.add_rounded, size: 16), label: Text(s), onPressed: () => _add(trip, s)),
                      ),
                  ]),
                ),
              ],
              const SizedBox(height: 10),
              for (final (i, item) in ordered.indexed)
                Entrance(
                  key: ValueKey(item.id),
                  index: i,
                  child: Dismissible(
                    key: ValueKey('dismiss-${item.id}'),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      child: const Icon(Icons.delete_rounded, color: Colors.redAccent),
                    ),
                    onDismissed: (_) {
                      final idx = trip.checklist.indexOf(item);
                      trip.checklist.remove(item);
                      final store = TripScope.read(context)..touch(trip);
                      toast(context, 'Removed “${item.text}”', action: SnackBarAction(label: 'Undo', onPressed: () {
                        trip.checklist.insert(idx.clamp(0, trip.checklist.length), item);
                        store.touch(trip);
                      }));
                    },
                    child: Pressable(
                      scale: 0.98,
                      onTap: () => _toggle(trip, item),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: item.done ? scheme.surfaceContainerLowest : scheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(children: [
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 300),
                            transitionBuilder: (c, a) => ScaleTransition(scale: CurvedAnimation(parent: a, curve: Curves.elasticOut), child: c),
                            child: Icon(
                              item.done ? Icons.check_circle_rounded : Icons.circle_outlined,
                              key: ValueKey(item.done),
                              color: item.done ? scheme.primary : scheme.outline,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 300),
                              style: TextStyle(
                                fontSize: 16,
                                color: item.done ? scheme.onSurfaceVariant : scheme.onSurface,
                                decoration: item.done ? TextDecoration.lineThrough : TextDecoration.none,
                              ),
                              child: Text(item.text),
                            ),
                          ),
                        ]),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }
}
