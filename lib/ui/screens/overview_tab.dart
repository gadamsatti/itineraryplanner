import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../../logic/money.dart';
import '../format.dart';
import '../meta.dart';
import '../widgets.dart';
import 'checklist_screen.dart';
import 'people_screen.dart';
import 'trip_screen.dart';

class OverviewTab extends StatelessWidget {
  const OverviewTab({super.key, required this.trip, required this.onGo});
  final Trip trip;
  final ValueChanged<int> onGo;

  @override
  Widget build(BuildContext context) {
    final spent = totalSpent(trip);
    final planned = totalPlanned(trip);
    final done = trip.activities.where((a) => a.done).length;
    final memories = trip.allAttachments.where((x) => x.$1.isVisual).length;
    var i = 0;

    return TabScroll(storageKey: 'overview', slivers: [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
        sliver: SliverList.list(children: [
          Entrance(index: i++, child: _StatusCard(trip: trip)),
          const SizedBox(height: 12),
          Entrance(
            index: i++,
            child: SizedBox(
              height: 128,
              child: Row(children: [
                Expanded(
                  child: _Tile(
                    icon: Icons.view_timeline_rounded,
                    color: const Color(0xFF7C4DFF),
                    value: '$done/${trip.activities.length}',
                    label: 'plans done',
                    ring: trip.activities.isEmpty ? 0 : done / trip.activities.length,
                    onTap: () => onGo(0),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _Tile(
                    icon: Icons.account_balance_wallet_rounded,
                    color: planned > 0 && spent > planned ? Colors.redAccent : const Color(0xFF00A884),
                    value: money(trip, spent),
                    label: planned > 0 ? 'of ${money(trip, planned)}' : 'spent',
                    ring: planned <= 0 ? 0 : spent / planned,
                    onTap: () => onGo(3),
                  ),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          Entrance(
            index: i++,
            child: SizedBox(
              height: 128,
              child: Row(children: [
                Expanded(
                  child: _Tile(
                    icon: Icons.confirmation_number_rounded,
                    color: const Color(0xFF2979FF),
                    value: '${trip.hotels.length + trip.tickets.length}',
                    label: '${trip.hotels.length} stay${trip.hotels.length == 1 ? '' : 's'} · ${trip.tickets.length} ticket${trip.tickets.length == 1 ? '' : 's'}',
                    onTap: () => onGo(2),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _Tile(
                    icon: Icons.photo_library_rounded,
                    color: const Color(0xFFFF6B4A),
                    value: '$memories',
                    label: 'photos & videos',
                    onTap: () => onGo(4),
                  ),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          Entrance(index: i++, child: _NextUp(trip: trip, onGo: onGo)),
          const SizedBox(height: 12),
          Entrance(index: i++, child: _People(trip: trip)),
          const SizedBox(height: 12),
          Entrance(index: i++, child: _Checklist(trip: trip)),
          if (trip.notes.isNotEmpty) ...[
            const SizedBox(height: 12),
            Entrance(index: i++, child: _Panel(title: 'Notes', icon: Icons.sticky_note_2_rounded, child: Text(trip.notes))),
          ],
        ]),
      ),
    ]);
  }
}

// ---------------------------------------------------------------------------

/// Readiness before the trip, progress during it, a recap after.
class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.trip});
  final Trip trip;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final today = dayOf(DateTime.now());
    final days = trip.days;
    final planned = days.where((d) => trip.activitiesOn(d).isNotEmpty).length;
    final checked = trip.checklist.where((c) => c.done).length;
    final bookings = trip.hotels.length + trip.tickets.length;

    late final String title, subtitle;
    late final double value;
    late final List<(bool, String)> checks;

    if (today.isAfter(trip.endDate)) {
      final done = trip.activities.where((a) => a.done).length;
      title = 'Trip recap 🎉';
      subtitle = '${trip.dayCount} days · $done plans done · ${money(trip, totalSpent(trip))} spent';
      value = 1;
      checks = [
        (true, '${trip.allAttachments.where((x) => x.$1.isVisual).length} photos & videos saved'),
        (settleUp(trip).isEmpty, settleUp(trip).isEmpty ? 'Everyone is settled up' : 'Some money still to settle'),
      ];
    } else if (!today.isBefore(trip.startDate)) {
      final n = today.difference(trip.startDate).inDays + 1;
      final todays = trip.activitiesOn(today);
      final doneToday = todays.where((a) => a.done).length;
      title = 'Day $n of ${trip.dayCount}';
      subtitle = todays.isEmpty ? 'Nothing planned today. Explore freely!' : '$doneToday of ${todays.length} plans done today';
      value = n / trip.dayCount;
      checks = [];
    } else {
      final parts = [
        bookings > 0 ? 1.0 : 0.0,
        planned / days.length,
        trip.checklist.isEmpty ? 0.0 : checked / trip.checklist.length,
      ];
      value = parts.reduce((a, b) => a + b) / parts.length;
      title = 'Trip readiness';
      subtitle = value >= 0.99 ? 'All set. Bon voyage! ✈️' : 'A few things left before you go';
      checks = [
        (bookings > 0, bookings > 0 ? '$bookings bookings saved' : 'Add hotels and tickets'),
        (planned == days.length, '$planned of ${days.length} days planned'),
        (trip.checklist.isNotEmpty && checked == trip.checklist.length,
            trip.checklist.isEmpty ? 'Start a packing list' : '$checked of ${trip.checklist.length} packed'),
      ];
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(children: [
          ProgressRing(
            value: value,
            size: 84,
            stroke: 9,
            color: scheme.primary,
            child: AnimatedNumber(
              value: value * 100,
              format: (v) => '${v.round()}%',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(subtitle, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13)),
              if (checks.isNotEmpty) const SizedBox(height: 10),
              for (final (ok, text) in checks)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(children: [
                    Icon(ok ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                        size: 16, color: ok ? Colors.green : scheme.outline),
                    const SizedBox(width: 6),
                    Expanded(child: Text(text, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600))),
                  ]),
                ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.color, required this.value, required this.label, required this.onTap, this.ring});
  final IconData icon;
  final Color color;
  final String value, label;
  final double? ring;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Pressable(
      onTap: onTap,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              ring == null
                  ? IconBadge(icon: icon, color: color, size: 38)
                  : ProgressRing(value: ring!, size: 38, stroke: 4, color: color, child: Icon(icon, size: 18, color: color)),
              const Spacer(),
              Icon(Icons.arrow_outward_rounded, size: 18, color: scheme.onSurfaceVariant),
            ]),
            const Spacer(),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
            ),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12.5)),
          ]),
        ),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.title, required this.icon, required this.child, this.trailing});
  final String title;
  final IconData icon;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 8, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              height: 40,
              child: Row(children: [
                Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
                ?trailing,
              ]),
            ),
            const SizedBox(height: 8),
            Padding(padding: const EdgeInsets.only(right: 8), child: child),
          ]),
        ),
      );
}

class _NextUp extends StatelessWidget {
  const _NextUp({required this.trip, required this.onGo});
  final Trip trip;
  final ValueChanged<int> onGo;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = dayOf(now);
    if (today.isAfter(trip.endDate)) return const SizedBox.shrink();
    final during = !today.isBefore(trip.startDate);
    final day = during ? today : trip.startDate;
    final nowMin = now.hour * 60 + now.minute;
    final entries = entriesOn(trip, day);
    final upcoming = during ? entries.where((e) => e.minutes == null || (e.endMinutes ?? e.minutes!) >= nowMin).toList() : entries;
    final scheme = Theme.of(context).colorScheme;

    return _Panel(
      title: during ? 'Up next today' : 'Day 1 · ${fmtDayLong(day)}',
      icon: Icons.near_me_rounded,
      trailing: TextButton(onPressed: () => onGo(0), child: const Text('Itinerary')),
      child: upcoming.isEmpty
          ? Text(entries.isEmpty ? 'Nothing planned yet. Add something fun!' : 'All done for today. Relax! 🌙',
              style: TextStyle(color: scheme.onSurfaceVariant))
          : Column(children: [
              for (final e in upcoming.take(3))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(children: [
                    SizedBox(
                      width: 50,
                      child: Text(e.minutes == null ? '—' : fmtMinutes(e.minutes!), style: const TextStyle(fontWeight: FontWeight.w800)),
                    ),
                    _entryIcon(e),
                    const SizedBox(width: 12),
                    Expanded(child: Text(_entryTitle(e), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600))),
                  ]),
                ),
            ]),
    );
  }
}

class _People extends StatelessWidget {
  const _People({required this.trip});
  final Trip trip;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return _Panel(
      title: 'Travellers · ${trip.people.length}',
      icon: Icons.groups_rounded,
      trailing: TextButton(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PeopleScreen(tripId: trip.id))),
        child: const Text('Manage'),
      ),
      child: trip.people.isEmpty
          ? Text('Add who is coming. Per-person costs grow with the group, and expenses can be split.',
              style: TextStyle(color: scheme.onSurfaceVariant))
          : SizedBox(
              height: 72,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: trip.people.length,
                separatorBuilder: (_, _) => const SizedBox(width: 14),
                itemBuilder: (context, i) => Column(children: [
                  PersonAvatar(person: trip.people[i], size: 48),
                  const SizedBox(height: 6),
                  Text(trip.people[i].name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                ]),
              ),
            ),
    );
  }
}

class _Checklist extends StatelessWidget {
  const _Checklist({required this.trip});
  final Trip trip;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final checked = trip.checklist.where((c) => c.done).length;
    final total = trip.checklist.length;
    return Pressable(
      scale: 0.98,
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChecklistScreen(tripId: trip.id))),
      child: _Panel(
        title: 'Packing & to-dos',
        icon: Icons.luggage_rounded,
        trailing: const Padding(padding: EdgeInsets.only(right: 8), child: Icon(Icons.chevron_right_rounded)),
        child: Row(children: [
          ProgressRing(
            value: total == 0 ? 0 : checked / total,
            size: 48,
            stroke: 5,
            child: Text('$checked/$total', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              total == 0
                  ? 'Make a list so nothing gets left behind.'
                  : checked == total
                      ? 'All packed! 🎉'
                      : trip.checklist.where((c) => !c.done).take(3).map((c) => c.text).join(' · '),
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          ),
        ]),
      ),
    );
  }
}

Widget _entryIcon(DayEntry e) => switch (e) {
      ActivityEntry(:final activity) => IconBadge(icon: activityMeta(activity.kind).icon, color: activityMeta(activity.kind).color, size: 32),
      HotelEntry() => const IconBadge(icon: Icons.hotel_rounded, color: hotelColor, size: 32),
      TicketEntry(:final ticket) => IconBadge(icon: ticketMeta(ticket.kind).icon, color: ticketMeta(ticket.kind).color, size: 32),
    };

String _entryTitle(DayEntry e) => switch (e) {
      ActivityEntry(:final activity) => activity.title,
      HotelEntry(:final hotel, :final checkIn) => '${checkIn ? 'Check in' : 'Check out'} · ${hotel.name}',
      TicketEntry(:final ticket) =>
        ticket.from.isNotEmpty && ticket.to.isNotEmpty ? '${ticket.title} · ${ticket.from} → ${ticket.to}' : ticket.title,
    };
