// The itinerary: every day of the trip as a timeline you can shape quickly.

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../editors.dart';
import '../format.dart';
import '../media_ui.dart';
import '../meta.dart';
import '../widgets.dart';
import 'trip_screen.dart';

/// One-tap starters for common plans: emoji, title, kind, start time.
const _quickAdds = <(String, String, ActivityKind, int?)>[
  ('🍳', 'Breakfast', ActivityKind.food, 8 * 60),
  ('🏛️', 'Sightseeing', ActivityKind.sight, 10 * 60),
  ('🍽️', 'Lunch', ActivityKind.food, 13 * 60),
  ('☕', 'Coffee break', ActivityKind.food, 16 * 60),
  ('🌅', 'Sunset', ActivityKind.sight, 17 * 60 + 30),
  ('🍷', 'Dinner', ActivityKind.food, 20 * 60),
  ('🚕', 'Transfer', ActivityKind.transport, null),
  ('🛍️', 'Shopping', ActivityKind.shopping, null),
  ('😴', 'Rest', ActivityKind.rest, null),
];

class ItineraryTab extends StatefulWidget {
  const ItineraryTab({super.key, required this.trip, required this.focusDay});
  final Trip trip;
  final ValueNotifier<DateTime?> focusDay;

  @override
  State<ItineraryTab> createState() => _ItineraryTabState();
}

class _ItineraryTabState extends State<ItineraryTab> {
  int? _only; // show one day, or all when null

  void _select(int? i) {
    HapticFeedback.selectionClick();
    setState(() => _only = i);
    widget.focusDay.value = i == null ? null : widget.trip.days[i];
  }

  @override
  Widget build(BuildContext context) {
    final trip = widget.trip;
    final days = trip.days;
    if (_only != null && _only! >= days.length) _only = null;
    final shown = _only == null ? List.generate(days.length, (i) => i) : [_only!];

    return TabScroll(storageKey: 'itinerary', slivers: [
      SliverPersistentHeader(
        pinned: true,
        delegate: _ChipsHeader(
          height: 92,
          child: _DayChips(trip: trip, selected: _only, onSelect: _select),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverList.builder(
          itemCount: shown.length,
          itemBuilder: (context, i) => Padding(
            padding: const EdgeInsets.only(bottom: 28),
            child: Entrance(
              key: ValueKey('day-${shown[i]}-${_only == null}'),
              index: i,
              child: _DaySection(trip: trip, index: shown[i]),
            ),
          ),
        ),
      ),
    ]);
  }
}

class _ChipsHeader extends SliverPersistentHeaderDelegate {
  _ChipsHeader({required this.height, required this.child});
  final double height;
  final Widget child;

  @override
  double get minExtent => height;
  @override
  double get maxExtent => height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) =>
      ColoredBox(color: Theme.of(context).colorScheme.surface, child: child);

  @override
  bool shouldRebuild(_ChipsHeader old) => true;
}

// ---------------------------------------------------------------------------
// Day chips
// ---------------------------------------------------------------------------

class _DayChips extends StatelessWidget {
  const _DayChips({required this.trip, required this.selected, required this.onSelect});
  final Trip trip;
  final int? selected;
  final ValueChanged<int?> onSelect;

  @override
  Widget build(BuildContext context) {
    final days = trip.days;
    final today = dayOf(DateTime.now());
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      itemCount: days.length + 1,
      separatorBuilder: (_, _) => const SizedBox(width: 8),
      itemBuilder: (context, i) {
        if (i == 0) {
          return _Chip(
            selected: selected == null,
            top: 'All',
            big: '${days.length}',
            bottom: 'days',
            onTap: () => onSelect(null),
          );
        }
        final d = days[i - 1];
        final acts = trip.activitiesOn(d);
        final allDone = acts.isNotEmpty && acts.every((a) => a.done);
        return _Chip(
          selected: selected == i - 1,
          top: fmtWeekday(d),
          big: '${d.day}',
          bottom: d == today ? 'Today' : (acts.isEmpty ? fmtMonth(d) : '${acts.length} plans'),
          done: allDone,
          highlight: d == today,
          onTap: () => onSelect(i - 1),
        );
      },
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.selected, required this.top, required this.big, required this.bottom, required this.onTap, this.done = false, this.highlight = false});
  final bool selected, done, highlight;
  final String top, big, bottom;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = selected ? scheme.onPrimary : scheme.onSurface;
    return Pressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        width: 66,
        decoration: BoxDecoration(
          color: selected ? scheme.primary : scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? scheme.primary : (highlight ? coralOf(context) : scheme.outlineVariant),
            width: highlight && !selected ? 2 : 1,
          ),
          boxShadow: selected ? [BoxShadow(color: scheme.primary.withValues(alpha: 0.35), blurRadius: 12, offset: const Offset(0, 5))] : null,
        ),
        child: Stack(children: [
          Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(top, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: fg.withValues(alpha: 0.8))),
              Text(big, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, height: 1.15, color: fg)),
              Text(bottom, maxLines: 1, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: fg.withValues(alpha: 0.8))),
            ]),
          ),
          if (done)
            Positioned(
              top: 4,
              right: 4,
              child: Icon(Icons.check_circle_rounded, size: 14, color: selected ? scheme.onPrimary : Colors.green),
            ),
        ]),
      ),
    );
  }
}

Color coralOf(BuildContext context) => const Color(0xFFFF6B4A);

// ---------------------------------------------------------------------------
// A day
// ---------------------------------------------------------------------------

class _DaySection extends StatelessWidget {
  const _DaySection({required this.trip, required this.index});
  final Trip trip;
  final int index;

  DateTime get day => trip.days[index];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final entries = entriesOn(trip, day);
    final acts = entries.whereType<ActivityEntry>().map((e) => e.activity).toList();
    final done = acts.where((a) => a.done).length;
    final cost = acts.fold<double>(0, (s, a) => s + a.groupCost(trip.people.length));
    final timed = entries.where((e) => e.minutes != null).toList();
    final stay = stayingAt(trip, day);
    final today = dayOf(DateTime.now());
    final isToday = day == today;

    final summary = [
      if (acts.isEmpty) 'Free day' else '${acts.length} plan${acts.length == 1 ? '' : 's'}',
      if (timed.isNotEmpty) '${fmtMinutes(timed.first.minutes!)}–${fmtMinutes(timed.map((e) => e.endMinutes ?? e.minutes!).reduce((a, b) => a > b ? a : b).clamp(0, 24 * 60 - 1))}',
      if (cost > 0) '~${money(trip, cost)}',
    ].join('  ·  ');

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        _DateBadge(day: day, highlight: isToday),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text('Day ${index + 1}', style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, letterSpacing: -0.4)),
              if (isToday) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(color: coralOf(context), borderRadius: BorderRadius.circular(8)),
                  child: const Text('TODAY', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 0.8)),
                ),
              ],
            ]),
            const SizedBox(height: 2),
            Text(summary, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13, fontWeight: FontWeight.w600)),
          ]),
        ),
        if (acts.isNotEmpty)
          ProgressRing(
            value: done / acts.length,
            size: 40,
            stroke: 4,
            child: Text('$done/${acts.length}', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800)),
          ),
        _DayMenu(trip: trip, day: day),
      ]),
      if (stay != null) ...[
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [hotelColor.withValues(alpha: 0.16), hotelColor.withValues(alpha: 0.04)]),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(children: [
            const Icon(Icons.nights_stay_rounded, color: hotelColor, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text.rich(
                TextSpan(children: [
                  TextSpan(text: 'Tonight  ', style: TextStyle(color: scheme.onSurfaceVariant, fontWeight: FontWeight.w600)),
                  TextSpan(text: stay.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                ]),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ]),
        ),
      ],
      const SizedBox(height: 12),
      if (entries.isEmpty)
        _FreeDay(trip: trip, day: day)
      else ...[
        ..._timeline(context, entries, isToday),
        const SizedBox(height: 6),
        _QuickAdd(trip: trip, day: day),
      ],
    ]);
  }

  List<Widget> _timeline(BuildContext context, List<DayEntry> entries, bool isToday) {
    final now = DateTime.now();
    final nowMin = now.hour * 60 + now.minute;
    final rows = <Widget>[];
    var nowPlaced = !isToday;
    int? prevEnd;
    for (var i = 0; i < entries.length; i++) {
      final e = entries[i];
      if (!nowPlaced && e.minutes != null && e.minutes! > nowMin) {
        rows.add(_NowRow(minutes: nowMin));
        nowPlaced = true;
      }
      if (prevEnd != null && e.minutes != null) {
        final gap = e.minutes! - prevEnd;
        if (gap < 0) {
          rows.add(const _GapRow(text: 'Overlaps with the plan above', warn: true));
        } else if (gap >= 60) {
          rows.add(_GapRow(text: '${fmtDuration(Duration(minutes: gap))} free'));
        }
      }
      rows.add(_EntryRow(trip: trip, entry: e, first: i == 0, last: i == entries.length - 1));
      if (e.minutes != null) prevEnd = e.endMinutes ?? e.minutes;
    }
    if (!nowPlaced) rows.add(_NowRow(minutes: nowMin));
    return [
      for (var i = 0; i < rows.length; i++) Entrance(index: i, offset: 16, child: rows[i]),
    ];
  }
}

class _DateBadge extends StatelessWidget {
  const _DateBadge({required this.day, this.highlight = false});
  final DateTime day;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final c = highlight ? coralOf(context) : (dark ? scheme.primaryContainer : scheme.primary);
    return Container(
      width: 54,
      height: 58,
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [c, Color.lerp(c, Colors.black, 0.25)!]),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: c.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text(fmtMonth(day).toUpperCase(), style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1)),
        Text('${day.day}', style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800, height: 1.1)),
        Text(fmtWeekday(day), style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

class _DayMenu extends StatelessWidget {
  const _DayMenu({required this.trip, required this.day});
  final Trip trip;
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Day options',
      icon: const Icon(Icons.more_vert_rounded),
      onSelected: (v) async {
        final store = TripScope.read(context);
        switch (v) {
          case 'add':
            await editActivity(context, trip, day: day);
          case 'copy':
            final target = await pickTripDay(context, trip, title: 'Copy this day’s plans to…', exclude: day);
            if (target == null) return;
            final copies = [
              for (final a in trip.activitiesOn(day)) Activity.fromJson(a.toJson()..['id'] = newId()..['day'] = target.toIso8601String()..['done'] = false),
            ];
            trip.activities.addAll(copies);
            store.touch(trip);
            if (context.mounted) toast(context, 'Copied ${copies.length} plans to ${fmtDayLong(target)}');
          case 'clear':
            final removed = trip.activitiesOn(day);
            trip.activities.removeWhere((a) => removed.contains(a));
            store.touch(trip);
            toast(context, 'Cleared ${removed.length} plans', action: SnackBarAction(label: 'Undo', onPressed: () {
              trip.activities.addAll(removed);
              store.touch(trip);
            }));
        }
      },
      itemBuilder: (_) => [
        const PopupMenuItem(value: 'add', child: ListTile(leading: Icon(Icons.add_rounded), title: Text('Add a plan'))),
        if (trip.activitiesOn(day).isNotEmpty) ...[
          const PopupMenuItem(value: 'copy', child: ListTile(leading: Icon(Icons.copy_all_rounded), title: Text('Copy day to…'))),
          const PopupMenuItem(value: 'clear', child: ListTile(leading: Icon(Icons.layers_clear_rounded), title: Text('Clear day'))),
        ],
      ],
    );
  }
}

/// Lets the user pick one day of the trip.
Future<DateTime?> pickTripDay(BuildContext context, Trip trip, {required String title, DateTime? exclude}) {
  return showModalBottomSheet<DateTime>(
    context: context,
    isScrollControlled: true,
    builder: (c) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(c).height * 0.6),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Align(alignment: Alignment.centerLeft, child: Text(title, style: Theme.of(c).textTheme.titleLarge)),
          ),
          Flexible(
            child: ListView(shrinkWrap: true, children: [
              for (final (i, d) in trip.days.indexed)
                if (d != exclude)
                  ListTile(
                    leading: CircleAvatar(child: Text('${i + 1}')),
                    title: Text('Day ${i + 1}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('${fmtDayLong(d)} · ${trip.activitiesOn(d).length} plans'),
                    onTap: () => Navigator.pop(c, d),
                  ),
            ]),
          ),
        ]),
      ),
    ),
  );
}

// ---------------------------------------------------------------------------
// Timeline rows
// ---------------------------------------------------------------------------

const _timeW = 46.0;
const _railW = 26.0;

class _EntryRow extends StatelessWidget {
  const _EntryRow({required this.trip, required this.entry, required this.first, required this.last});
  final Trip trip;
  final DayEntry entry;
  final bool first, last;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = switch (entry) {
      ActivityEntry(:final activity) => activityMeta(activity.kind).color,
      HotelEntry() => hotelColor,
      TicketEntry(:final ticket) => ticketMeta(ticket.kind).color,
    };
    final done = entry is ActivityEntry && (entry as ActivityEntry).activity.done;
    final line = scheme.outlineVariant;

    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          width: _timeW,
          child: Center(
            child: Text(
              entry.minutes == null ? 'Any\ntime' : fmtMinutes(entry.minutes!),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: entry.minutes == null ? 10 : 13,
                color: entry.minutes == null ? scheme.outline : scheme.onSurface,
              ),
            ),
          ),
        ),
        SizedBox(
          width: _railW,
          child: Column(children: [
            Expanded(child: Container(width: 2, color: first ? Colors.transparent : line)),
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done ? color : scheme.surface,
                border: Border.all(color: color, width: 3),
              ),
            ),
            Expanded(child: Container(width: 2, color: last ? Colors.transparent : line)),
          ]),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: switch (entry) {
              ActivityEntry(:final activity) => _ActivityCard(trip: trip, activity: activity),
              HotelEntry(:final hotel, :final checkIn) => _BookingCard(
                  color: color,
                  icon: checkIn ? Icons.login_rounded : Icons.logout_rounded,
                  overline: checkIn ? 'CHECK IN' : 'CHECK OUT',
                  title: hotel.name,
                  subtitle: hotel.address,
                  attachments: hotel.attachments,
                  onTap: () => editHotel(context, trip, hotel: hotel),
                ),
              TicketEntry(:final ticket) => _BookingCard(
                  color: color,
                  icon: ticketMeta(ticket.kind).icon,
                  overline: ticketMeta(ticket.kind).label.toUpperCase(),
                  title: ticket.from.isNotEmpty && ticket.to.isNotEmpty ? '${ticket.from} → ${ticket.to}' : ticket.title,
                  subtitle: [
                    if (ticket.from.isNotEmpty && ticket.to.isNotEmpty) ticket.title,
                    if (ticket.arrive != null) 'arrives ${fmtTime(ticket.arrive!)}',
                  ].join(' · '),
                  attachments: ticket.attachments,
                  onTap: () => editTicket(context, trip, ticket: ticket),
                ),
            },
          ),
        ),
      ]),
    );
  }
}

class _GapRow extends StatelessWidget {
  const _GapRow({required this.text, this.warn = false});
  final String text;
  final bool warn;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = warn ? const Color(0xFFEF6C00) : scheme.onSurfaceVariant;
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SizedBox(width: _timeW),
        SizedBox(width: _railW, child: Center(child: CustomPaint(size: const Size(2, double.infinity), painter: _DottedLine(scheme.outlineVariant)))),
        const SizedBox(width: 8),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: warn ? const Color(0xFFFFF3E0) : scheme.surfaceContainer,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(warn ? Icons.warning_amber_rounded : Icons.coffee_rounded, size: 14, color: c),
              const SizedBox(width: 6),
              Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c)),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _DottedLine extends CustomPainter {
  _DottedLine(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (double y = 2; y < size.height; y += 6) {
      canvas.drawLine(Offset(size.width / 2, y), Offset(size.width / 2, y + 2), p);
    }
  }

  @override
  bool shouldRepaint(_DottedLine old) => old.color != color;
}

class _NowRow extends StatefulWidget {
  const _NowRow({required this.minutes});
  final int minutes;

  @override
  State<_NowRow> createState() => _NowRowState();
}

class _NowRowState extends State<_NowRow> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = coralOf(context);
    return SizedBox(
      height: 30,
      child: Row(children: [
        SizedBox(
          width: _timeW,
          child: Text(fmtMinutes(widget.minutes), textAlign: TextAlign.center, style: TextStyle(color: c, fontWeight: FontWeight.w800, fontSize: 12)),
        ),
        SizedBox(
          width: _railW,
          child: Center(
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) => Stack(alignment: Alignment.center, children: [
                Container(
                  width: 10 + 14 * _c.value,
                  height: 10 + 14 * _c.value,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: c.withValues(alpha: 0.35 * (1 - _c.value))),
                ),
                Container(width: 10, height: 10, decoration: BoxDecoration(shape: BoxShape.circle, color: c)),
              ]),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text('NOW', style: TextStyle(color: c, fontWeight: FontWeight.w800, fontSize: 11, letterSpacing: 1)),
        const SizedBox(width: 8),
        Expanded(child: Container(height: 2, color: c.withValues(alpha: 0.6))),
      ]),
    );
  }
}

// ---------------------------------------------------------------------------
// Cards
// ---------------------------------------------------------------------------

class _BookingCard extends StatelessWidget {
  const _BookingCard({
    required this.color,
    required this.icon,
    required this.overline,
    required this.title,
    required this.subtitle,
    required this.attachments,
    required this.onTap,
  });
  final Color color;
  final IconData icon;
  final String overline, title, subtitle;
  final List<Attachment> attachments;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
        scale: 0.98,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: color.withValues(alpha: 0.45), width: 1.5),
            gradient: LinearGradient(colors: [color.withValues(alpha: 0.12), color.withValues(alpha: 0.03)]),
          ),
          child: Row(children: [
            IconBadge(icon: icon, color: color, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(overline, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1)),
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                if (subtitle.isNotEmpty)
                  Text(subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12.5)),
              ]),
            ),
            AttachmentBadge(attachments: attachments),
          ]),
        ),
      );
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({required this.trip, required this.activity});
  final Trip trip;
  final Activity activity;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final a = activity;
    final meta = activityMeta(a.kind);
    final sub = [
      if (a.endMinutes != null && a.startMinutes != null) 'until ${fmtMinutes(a.endMinutes!)}',
      if (a.place.isNotEmpty) a.place,
    ].join(' · ');

    return Dismissible(
      key: ValueKey('dismiss-${a.id}'),
      background: _swipeBg(context, Alignment.centerLeft, Colors.green, a.done ? Icons.undo_rounded : Icons.check_rounded, a.done ? 'Not done' : 'Done'),
      secondaryBackground: _swipeBg(context, Alignment.centerRight, Colors.redAccent, Icons.delete_rounded, 'Delete'),
      confirmDismiss: (dir) async {
        if (dir == DismissDirection.startToEnd) {
          toggleActivity(context, trip, a);
          return false;
        }
        return true;
      },
      onDismissed: (_) => deleteActivity(context, trip, a),
      child: Pressable(
        scale: 0.98,
        onTap: () => editActivity(context, trip, activity: a),
        onLongPress: () => showActivityActions(context, trip, a),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: a.done ? scheme.surfaceContainer : scheme.surfaceContainerLow,
            border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.7)),
            boxShadow: a.done ? null : [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 3))],
          ),
          child: Row(children: [
            AnimatedOpacity(
              opacity: a.done ? 0.5 : 1,
              duration: const Duration(milliseconds: 300),
              child: IconBadge(icon: meta.icon, color: meta.color, size: 40),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AnimatedOpacity(
                opacity: a.done ? 0.6 : 1,
                duration: const Duration(milliseconds: 300),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                    a.title,
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, decoration: a.done ? TextDecoration.lineThrough : null),
                  ),
                  if (sub.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12.5)),
                    ),
                  if (a.estCost > 0 || a.attachments.isNotEmpty || a.notes.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                        if (a.estCost > 0)
                          _Tag(
                            icon: Icons.payments_rounded,
                            text: a.perPerson && trip.people.length > 1
                                ? '${money(trip, a.estCost)} × ${trip.people.length}'
                                : money(trip, a.groupCost(trip.people.length)),
                          ),
                        if (a.notes.isNotEmpty) const _Tag(icon: Icons.notes_rounded, text: 'Notes'),
                        AttachmentBadge(attachments: a.attachments),
                      ]),
                    ),
                ]),
              ),
            ),
            IconButton(
              tooltip: a.done ? 'Mark as not done' : 'Mark as done',
              visualDensity: VisualDensity.compact,
              onPressed: () => toggleActivity(context, trip, a),
              icon: AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                transitionBuilder: (c, anim) => ScaleTransition(scale: CurvedAnimation(parent: anim, curve: Curves.elasticOut), child: c),
                child: a.done
                    ? Icon(Icons.check_circle_rounded, key: const ValueKey(true), color: meta.color, size: 30)
                    : Icon(Icons.radio_button_unchecked_rounded, key: const ValueKey(false), color: scheme.outline, size: 30),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _swipeBg(BuildContext context, Alignment align, Color color, IconData icon, String label) => Container(
        alignment: align,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(18)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: Colors.white),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
        ]),
      );
}

class _Tag extends StatelessWidget {
  const _Tag({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: scheme.surfaceContainerHigh, borderRadius: BorderRadius.circular(10)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 13, color: scheme.onSurfaceVariant),
        const SizedBox(width: 4),
        Flexible(
          child: Text(text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: scheme.onSurfaceVariant)),
        ),
      ]),
    );
  }
}

// ---------------------------------------------------------------------------
// Empty day and quick add
// ---------------------------------------------------------------------------

class _FreeDay extends StatelessWidget {
  const _FreeDay({required this.trip, required this.day});
  final Trip trip;
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Text('🌴', style: TextStyle(fontSize: 26)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('A free day', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              Text('Tap an idea to start planning', style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12.5)),
            ]),
          ),
        ]),
        const SizedBox(height: 10),
        _QuickAdd(trip: trip, day: day, bare: true),
      ]),
    );
  }
}

class _QuickAdd extends StatelessWidget {
  const _QuickAdd({required this.trip, required this.day, this.bare = false});
  final Trip trip;
  final DateTime day;
  final bool bare;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.only(left: bare ? 0 : _timeW + _railW + 8),
        children: [
          Pressable(
            onTap: () => editActivity(context, trip, day: day),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(color: scheme.primary, borderRadius: BorderRadius.circular(12)),
              child: Row(children: [
                Icon(Icons.add_rounded, size: 18, color: scheme.onPrimary),
                const SizedBox(width: 4),
                Text('Plan', style: TextStyle(color: scheme.onPrimary, fontWeight: FontWeight.w800)),
              ]),
            ),
          ),
          for (final (emoji, title, kind, start) in _quickAdds)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Pressable(
                onTap: () => editActivity(
                  context,
                  trip,
                  day: day,
                  prefill: Activity(title: title, day: day, kind: kind, startMinutes: start, endMinutes: start == null ? null : start + 60),
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Row(children: [
                    Text(emoji, style: const TextStyle(fontSize: 15)),
                    const SizedBox(width: 6),
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  ]),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Actions
// ---------------------------------------------------------------------------

void toggleActivity(BuildContext context, Trip trip, Activity a) {
  final store = TripScope.read(context);
  a.done = !a.done;
  if (a.done) {
    HapticFeedback.lightImpact();
    if (trip.activitiesOn(a.day).every((x) => x.done)) {
      showConfetti(context);
      toast(context, 'Day complete! What a day 🎉');
    }
  }
  store.touch(trip);
}

void deleteActivity(BuildContext context, Trip trip, Activity a) {
  final store = TripScope.read(context);
  final i = trip.activities.indexOf(a);
  trip.activities.remove(a);
  store.touch(trip);
  toast(context, 'Removed “${a.title}”', action: SnackBarAction(label: 'Undo', onPressed: () {
    trip.activities.insert(i.clamp(0, trip.activities.length), a);
    store.touch(trip);
  }));
}

Future<void> showActivityActions(BuildContext context, Trip trip, Activity a) async {
  final meta = activityMeta(a.kind);
  final v = await showModalBottomSheet<String>(
    context: context,
    builder: (c) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(
          leading: IconBadge(icon: meta.icon, color: meta.color),
          title: Text(a.title, style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text([fmtDayLong(a.day), if (a.startMinutes != null) fmtMinutes(a.startMinutes!)].join(' · ')),
        ),
        const Divider(),
        for (final (id, icon, label) in [
          ('edit', Icons.edit_rounded, 'Edit'),
          ('done', a.done ? Icons.undo_rounded : Icons.check_circle_outline_rounded, a.done ? 'Mark as not done' : 'Mark as done'),
          ('media', Icons.add_photo_alternate_outlined, 'Add photos, videos or bills'),
          ('dup', Icons.copy_rounded, 'Duplicate'),
          ('move', Icons.event_repeat_rounded, 'Move to another day'),
          ('delete', Icons.delete_outline_rounded, 'Delete'),
        ])
          ListTile(leading: Icon(icon), title: Text(label), onTap: () => Navigator.pop(c, id)),
      ]),
    ),
  );
  if (v == null || !context.mounted) return;
  final store = TripScope.read(context);
  switch (v) {
    case 'edit':
      await editActivity(context, trip, activity: a);
    case 'done':
      toggleActivity(context, trip, a);
    case 'media':
      final picked = await pickAttachments(context);
      if (picked.isNotEmpty) {
        a.attachments.addAll(picked);
        store.touch(trip);
      }
    case 'dup':
      final copy = Activity.fromJson(a.toJson()..['id'] = newId()..['done'] = false)..attachments = [];
      trip.activities.insert(trip.activities.indexOf(a) + 1, copy);
      store.touch(trip);
      toast(context, 'Duplicated “${a.title}”');
    case 'move':
      final d = await pickTripDay(context, trip, title: 'Move “${a.title}” to…', exclude: a.day);
      if (d != null) {
        a.day = d;
        store.touch(trip);
        if (context.mounted) toast(context, 'Moved to ${fmtDayLong(d)}');
      }
    case 'delete':
      deleteActivity(context, trip, a);
  }
}
