import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../../data/sample.dart';
import '../../data/store.dart';
import '../../logic/money.dart';
import '../decor.dart';
import '../editors.dart';
import '../format.dart';
import '../theme.dart';
import '../transfer.dart';
import '../widgets.dart';
import 'trip_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = TripScope.of(context);
    final trips = store.trips;

    return Scaffold(
      floatingActionButton: trips.isEmpty
          ? null
          : FloatingActionButton.extended(
              heroTag: 'home-fab',
              onPressed: () => _newTrip(context),
              icon: const Icon(Icons.add_rounded),
              label: const Text('New trip'),
            ),
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: CustomScrollView(slivers: [
          SliverToBoxAdapter(child: _Banner(trips: trips, onSample: () => _addSample(context))),
          if (!store.loaded)
            const SliverFillRemaining(child: Center(child: CircularProgressIndicator()))
          else if (trips.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                emoji: '🧳',
                title: 'Plan your first adventure',
                message: 'Build day-by-day plans, keep hotels and tickets together, save photos and bills, '
                    'and split costs with friends. Everything stays on this device.',
                action: Column(children: [
                  FilledButton.icon(
                    onPressed: () => _newTrip(context),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Plan a trip'),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () => _addSample(context),
                    icon: const Icon(Icons.auto_awesome_rounded),
                    label: const Text('Explore a sample trip'),
                  ),
                ]),
              ),
            )
          else ...[
            ..._sections(trips),
            const SliverToBoxAdapter(child: SizedBox(height: 110)),
          ],
        ]),
      ),
    );
  }

  List<Widget> _sections(List<Trip> trips) {
    final today = dayOf(DateTime.now());
    final ongoing = trips.where((t) => !today.isBefore(t.startDate) && !today.isAfter(t.endDate)).toList();
    final upcoming = trips.where((t) => today.isBefore(t.startDate)).toList();
    final past = trips.where((t) => today.isAfter(t.endDate)).toList();
    var index = 0;
    List<Widget> group(String title, List<Trip> list) {
      final start = index;
      index += list.length;
      return [
        SliverToBoxAdapter(
          child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: SectionTitle('$title · ${list.length}')),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverList.separated(
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: 16),
            itemBuilder: (context, i) => Entrance(key: ValueKey(list[i].id), index: start + i, child: TripCard(trip: list[i])),
          ),
        ),
      ];
    }

    return [
      if (ongoing.isNotEmpty) ...group('Happening now', ongoing),
      if (upcoming.isNotEmpty) ...group('Upcoming', upcoming),
      if (past.isNotEmpty) SliverToBoxAdapter(child: _CompletedSection(trips: past)),
    ];
  }

  Future<void> _newTrip(BuildContext context) async {
    final t = await editTrip(context);
    if (t != null && context.mounted) {
      showConfetti(context);
      openTrip(context, t);
    }
  }

  void _addSample(BuildContext context) {
    final t = sampleTrip();
    TripScope.read(context).add(t);
    showConfetti(context);
    toast(context, 'Added “${t.name}”. Have a look around!');
  }
}

// ---------------------------------------------------------------------------
// Banner
// ---------------------------------------------------------------------------

class _Banner extends StatelessWidget {
  const _Banner({required this.trips, required this.onSample});
  final List<Trip> trips;
  final VoidCallback onSample;

  String _greeting() {
    final h = DateTime.now().hour;
    return h < 12 ? 'Good morning' : (h < 17 ? 'Good afternoon' : 'Good evening');
  }

  String _headline() {
    final today = dayOf(DateTime.now());
    final current = trips.where((t) => !today.isBefore(t.startDate) && !today.isAfter(t.endDate));
    if (current.isNotEmpty) {
      final t = current.first;
      return 'Enjoy ${t.destination.isEmpty ? t.name : t.destination}! ${t.emoji}';
    }
    final next = trips.where((t) => t.startDate.isAfter(today)).toList();
    if (next.isNotEmpty) {
      final n = next.first.startDate.difference(today).inDays;
      return '$n day${n == 1 ? '' : 's'} until ${next.first.name} ${next.first.emoji}';
    }
    return 'Where to next? ✨';
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
      child: TravelBackdrop(
        color: seed,
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, top + 8, 12, 22),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.travel_explore_rounded, color: Colors.white, size: 22),
              const SizedBox(width: 8),
              const Text('Itinerary', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 17)),
              const Spacer(),
              GlassButton(
                icon: Icons.download_rounded,
                tooltip: 'Import a trip',
                onPressed: () async {
                  final t = await importTripDialog(context);
                  if (t != null && context.mounted) openTrip(context, t);
                },
              ),
              GlassButton(icon: Icons.auto_awesome_rounded, tooltip: 'Add a sample trip', onPressed: onSample),
            ]),
            const SizedBox(height: 22),
            Text(_greeting(), style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            Text(_headline(),
                style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.6, height: 1.15)),
            if (trips.isNotEmpty) ...[
              const SizedBox(height: 18),
              _StatsStrip(trips: trips),
            ],
          ]),
        ),
      ),
    );
  }
}

/// Totals across every trip, as glass tiles on the banner.
class _StatsStrip extends StatelessWidget {
  const _StatsStrip({required this.trips});
  final List<Trip> trips;

  @override
  Widget build(BuildContext context) {
    final today = dayOf(DateTime.now());
    final completed = trips.where((t) => today.isAfter(t.endDate)).toList();
    var days = 0;
    for (final t in trips) {
      if (today.isBefore(t.startDate)) continue;
      final end = today.isAfter(t.endDate) ? t.endDate : today;
      days += end.difference(t.startDate).inDays + 1;
    }
    final memories = trips.fold<int>(0, (n, t) => n + t.allAttachments.where((x) => x.$1.isVisual).length);
    final items = [
      ('🏁', completed.length, 'trips done'),
      ('🗓️', days, 'days away'),
      ('🧭', trips.where((t) => today.isBefore(t.startDate)).length, 'upcoming'),
      ('📸', memories, 'memories'),
    ];
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Row(children: [
        for (final (i, (emoji, value, label)) in items.indexed) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Entrance(
              index: i,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                ),
                child: Column(children: [
                  Text(emoji, style: const TextStyle(fontSize: 16)),
                  AnimatedNumber(
                    value: value.toDouble(),
                    format: (v) => v.round().toString(),
                    style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                  Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 10.5, fontWeight: FontWeight.w600)),
                ]),
              ),
            ),
          ),
        ],
      ]),
    );
  }
}

/// Finished trips, folded away by default.
class _CompletedSection extends StatefulWidget {
  const _CompletedSection({required this.trips});
  final List<Trip> trips;

  @override
  State<_CompletedSection> createState() => _CompletedSectionState();
}

class _CompletedSectionState extends State<_CompletedSection> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Pressable(
          scale: 0.98,
          onTap: () => setState(() => _open = !_open),
          child: SectionTitle(
            'Completed · ${widget.trips.length}',
            trailing: AnimatedRotation(
              turns: _open ? 0.5 : 0,
              duration: const Duration(milliseconds: 250),
              child: const Icon(Icons.expand_more_rounded),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: !_open
              ? const SizedBox(width: double.infinity)
              : Column(children: [
                  for (final (i, t) in widget.trips.indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Entrance(key: ValueKey(t.id), index: i, child: TripCard(trip: t)),
                    ),
                ]),
        ),
      ]),
    );
  }
}

// ---------------------------------------------------------------------------
// Trip card
// ---------------------------------------------------------------------------

void openTrip(BuildContext context, Trip trip, {int tab = 0}) {
  Navigator.of(context).push(PageRouteBuilder(
    transitionDuration: const Duration(milliseconds: 550),
    reverseTransitionDuration: const Duration(milliseconds: 380),
    pageBuilder: (_, _, _) => TripScreen(tripId: trip.id, initialTab: tab),
    transitionsBuilder: (_, a, _, child) {
      final c = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: c,
        child: SlideTransition(position: Tween(begin: const Offset(0, 0.03), end: Offset.zero).animate(c), child: child),
      );
    },
  ));
}

/// While flying between the home card and the trip header, show just the
/// postcard background (the two layouts differ, so their contents would clash).
HeroFlightShuttleBuilder tripHeroShuttle(Trip trip) => (context, animation, direction, from, to) {
      return Material(
        type: MaterialType.transparency,
        child: AnimatedBuilder(
          animation: animation,
          builder: (context, _) => TravelBackdrop(
            color: Color(trip.color),
            animate: false,
            radius: 28 * (1 - animation.value),
          ),
        ),
      );
    };

class TripCard extends StatelessWidget {
  const TripCard({super.key, required this.trip});
  final Trip trip;

  @override
  Widget build(BuildContext context) {
    final today = dayOf(DateTime.now());
    final spent = totalSpent(trip);
    final planned = totalPlanned(trip);
    final done = trip.activities.where((a) => a.done).length;
    final memories = trip.allAttachments.where((x) => x.$1.isVisual).length;
    final ongoing = !today.isBefore(trip.startDate) && !today.isAfter(trip.endDate);
    final completed = today.isAfter(trip.endDate);

    return Pressable(
      onTap: () => openTrip(context, trip),
      onLongPress: () => showTripActions(context, trip),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          boxShadow: [BoxShadow(color: Color(trip.color).withValues(alpha: 0.3), blurRadius: 24, offset: const Offset(0, 12))],
        ),
        child: Hero(
          tag: 'trip-card-${trip.id}',
          flightShuttleBuilder: tripHeroShuttle(trip),
          child: Material(
            type: MaterialType.transparency,
            child: TravelBackdrop(
              color: Color(trip.color),
              animate: false,
              radius: 28,
              child: Stack(children: [
                Positioned(
                  right: -16,
                  bottom: -30,
                  child: Text(trip.emoji, style: TextStyle(fontSize: 120, color: Colors.white.withValues(alpha: 0.14))),
                ),
                if (completed)
                  Positioned(
                    right: 18,
                    top: 70,
                    child: Transform.rotate(
                      angle: -pi / 14,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.white.withValues(alpha: 0.85), width: 2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text('✓ COMPLETED',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, letterSpacing: 1.5, fontSize: 12)),
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 10, 18),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Container(
                        width: 48,
                        height: 48,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.22), borderRadius: BorderRadius.circular(16)),
                        child: Text(trip.emoji, style: const TextStyle(fontSize: 26)),
                      ),
                      const Spacer(),
                      _Pill(text: tripStatus(trip)),
                      IconButton(
                        tooltip: 'Trip actions',
                        color: Colors.white,
                        icon: const Icon(Icons.more_horiz_rounded),
                        onPressed: () => showTripActions(context, trip),
                      ),
                    ]),
                    const SizedBox(height: 14),
                    Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: Text(trip.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.w800, letterSpacing: -0.6, height: 1.1)),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      [if (trip.destination.isNotEmpty) trip.destination, fmtRange(trip.startDate, trip.endDate)].join('  ·  '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 13.5, fontWeight: FontWeight.w600),
                    ),
                    if (ongoing) ...[
                      const SizedBox(height: 14),
                      AnimatedBar(
                        value: (today.difference(trip.startDate).inDays + 1) / trip.dayCount,
                        color: Colors.white,
                        height: 6,
                      ),
                    ],
                    const SizedBox(height: 16),
                    Row(children: [
                      if (trip.people.isNotEmpty) ...[AvatarStack(people: trip.people, size: 28), const SizedBox(width: 10)],
                      _Stat(icon: Icons.check_circle_rounded, text: '$done/${trip.activities.length}'),
                      _Stat(icon: Icons.confirmation_number_rounded, text: '${trip.hotels.length + trip.tickets.length}'),
                      if (memories > 0) _Stat(icon: Icons.photo_library_rounded, text: '$memories'),
                      const Spacer(),
                      if (planned > 0 || spent > 0)
                        Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: ProgressRing(
                            value: planned <= 0 ? 1 : spent / planned,
                            size: 42,
                            stroke: 4,
                            color: Colors.white,
                            track: Colors.white24,
                            child: Text(
                              planned <= 0 ? '—' : '${(spent / planned * 100).clamp(0, 999).round()}%',
                              style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800),
                            ),
                          ),
                        ),
                    ]),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.22), borderRadius: BorderRadius.circular(20)),
        child: Text(text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12)),
      );
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 12),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: Colors.white70, size: 16),
          const SizedBox(width: 4),
          Text(text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
        ]),
      );
}

/// Edit / duplicate / export / replace / delete. Used on the home screen and
/// inside a trip.
Future<void> showTripActions(BuildContext context, Trip trip) async {
  HapticFeedback.mediumImpact();
  final store = TripScope.read(context);
  final action = await showModalBottomSheet<String>(
    context: context,
    builder: (c) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(
          leading: Text(trip.emoji, style: const TextStyle(fontSize: 28)),
          title: Text(trip.name, style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text(fmtRange(trip.startDate, trip.endDate)),
        ),
        const Divider(),
        for (final (id, icon, label) in const [
          ('edit', Icons.edit_rounded, 'Edit details'),
          ('duplicate', Icons.copy_all_rounded, 'Duplicate'),
          ('export', Icons.ios_share_rounded, 'Export / back up'),
          ('replace', Icons.swap_horiz_rounded, 'Replace from an export'),
          ('delete', Icons.delete_outline_rounded, 'Delete'),
        ])
          ListTile(leading: Icon(icon), title: Text(label), onTap: () => Navigator.pop(c, id)),
      ]),
    ),
  );
  if (!context.mounted) return;
  switch (action) {
    case 'edit':
      await editTrip(context, trip: trip);
    case 'duplicate':
      final copy = store.duplicate(trip);
      toast(context, 'Created “${copy.name}”');
    case 'export':
      await exportTripDialog(context, trip);
    case 'replace':
      await importTripDialog(context, replace: trip);
    case 'delete':
      final messenger = ScaffoldMessenger.of(context);
      final i = store.remove(trip);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text('Deleted “${trip.name}”'),
          action: SnackBarAction(label: 'Undo', onPressed: () => store.add(trip, index: i)),
        ));
  }
}
