import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../../logic/money.dart';
import '../editors.dart';
import '../format.dart';
import '../theme.dart';
import '../widgets.dart';

/// Gives pushed screens the trip's colour, like the trip screen itself.
class TripThemed extends StatelessWidget {
  const TripThemed({super.key, required this.trip, required this.child});
  final Trip trip;
  final Widget child;

  @override
  Widget build(BuildContext context) => Theme(data: tripTheme(context, trip.color), child: child);
}

class PeopleScreen extends StatelessWidget {
  const PeopleScreen({super.key, required this.tripId});
  final String tripId;

  @override
  Widget build(BuildContext context) {
    final trip = TripScope.of(context).byId(tripId);
    if (trip == null) return const Scaffold();
    final bal = balances(trip);

    return TripThemed(
      trip: trip,
      child: Scaffold(
        appBar: AppBar(title: Text('People · ${trip.people.length}')),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => editPerson(context, trip),
          icon: const Icon(Icons.person_add_alt_1_rounded),
          label: const Text('Add person'),
        ),
        body: trip.people.isEmpty
            ? EmptyState(
                emoji: '👫',
                title: 'Who is coming?',
                message: 'Add your travel buddies to track who paid for what and split costs fairly.',
                action: FilledButton.icon(
                  onPressed: () => editPerson(context, trip),
                  icon: const Icon(Icons.person_add_alt_1_rounded),
                  label: const Text('Add someone'),
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
                children: [
                  for (final (i, p) in trip.people.indexed)
                    Entrance(
                      key: ValueKey(p.id),
                      index: i,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Pressable(
                          scale: 0.98,
                          onTap: () => editPerson(context, trip, person: p),
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Row(children: [
                                Hero(tag: 'person-${p.id}', child: PersonAvatar(person: p, size: 48)),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Text(p.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                                    Text(
                                      'Paid ${money(trip, bal[p.id]?.paid ?? 0)} · share ${money(trip, bal[p.id]?.share ?? 0)}',
                                      style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 13),
                                    ),
                                  ]),
                                ),
                                const Icon(Icons.edit_rounded, size: 18),
                              ]),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}
