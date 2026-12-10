import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../decor.dart';
import '../editors.dart';
import '../format.dart';
import '../media_ui.dart';
import '../theme.dart';
import '../widgets.dart';
import 'bookings_tab.dart';
import 'home_screen.dart';
import 'itinerary_tab.dart';
import 'memories_tab.dart';
import 'money_tab.dart';
import 'overview_tab.dart';

const tripTabs = ['Itinerary', 'Overview', 'Bookings', 'Money', 'Memories'];

class TripScreen extends StatefulWidget {
  const TripScreen({super.key, required this.tripId, this.initialTab = 0});
  final String tripId;
  final int initialTab;

  @override
  State<TripScreen> createState() => _TripScreenState();
}

class _TripScreenState extends State<TripScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs =
      TabController(length: tripTabs.length, vsync: this, initialIndex: widget.initialTab)..addListener(_onTab);

  /// The day the itinerary is focused on; "Add plan" adds to it.
  final focusDay = ValueNotifier<DateTime?>(null);
  int _tab = 0;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab;
  }

  void _onTab() {
    if (_tabs.index != _tab) {
      HapticFeedback.selectionClick();
      setState(() => _tab = _tabs.index);
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    focusDay.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final trip = TripScope.of(context).byId(widget.tripId);
    if (trip == null) {
      // Deleted or replaced elsewhere: leave quietly.
      if (!_closing) {
        _closing = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) Navigator.of(context).maybePop();
        });
      }
      return const Scaffold();
    }

    return Theme(
      data: tripTheme(context, trip.color),
      child: Builder(builder: (context) {
        return Scaffold(
          floatingActionButton: _Fab(tab: _tab, trip: trip, focusDay: focusDay),
          body: NestedScrollView(
            headerSliverBuilder: (context, inner) => [
              SliverOverlapAbsorber(
                handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
                sliver: _TripHeader(trip: trip, tabs: _tabs, forceElevated: inner),
              ),
            ],
            body: TabBarView(
              controller: _tabs,
              children: [
                ItineraryTab(trip: trip, focusDay: focusDay),
                OverviewTab(trip: trip, onGo: (i) => _tabs.animateTo(i)),
                BookingsTab(trip: trip),
                MoneyTab(trip: trip),
                MemoriesTab(trip: trip),
              ],
            ),
          ),
        );
      }),
    );
  }
}

/// Scroll view for a tab inside the trip screen, lined up under the header.
class TabScroll extends StatelessWidget {
  const TabScroll({super.key, required this.storageKey, required this.slivers});
  final String storageKey;
  final List<Widget> slivers;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      key: PageStorageKey(storageKey),
      slivers: [
        SliverOverlapInjector(handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context)),
        ...slivers,
        const SliverToBoxAdapter(child: SizedBox(height: 120)),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Header
// ---------------------------------------------------------------------------

class _TripHeader extends StatelessWidget {
  const _TripHeader({required this.trip, required this.tabs, required this.forceElevated});
  final Trip trip;
  final TabController tabs;
  final bool forceElevated;

  static const _tabStrip = 72.0;
  static const _expanded = 350.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = Color(trip.color);
    return SliverAppBar(
      pinned: true,
      stretch: true,
      expandedHeight: _expanded,
      forceElevated: forceElevated,
      backgroundColor: Color.lerp(color, Colors.black, 0.2),
      foregroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      automaticallyImplyLeading: false,
      leadingWidth: 64,
      leading: Center(child: GlassButton(icon: Icons.arrow_back_rounded, tooltip: 'Back', onPressed: () => Navigator.maybePop(context))),
      actions: [
        GlassButton(icon: Icons.edit_rounded, tooltip: 'Edit trip', onPressed: () => editTrip(context, trip: trip)),
        GlassButton(icon: Icons.more_horiz_rounded, tooltip: 'More', onPressed: () => showTripActions(context, trip)),
        const SizedBox(width: 8),
      ],
      flexibleSpace: LayoutBuilder(builder: (context, box) {
        final top = MediaQuery.paddingOf(context).top;
        final minH = top + kToolbarHeight + _tabStrip;
        final maxH = top + _expanded;
        final t = ((box.maxHeight - minH) / (maxH - minH)).clamp(0.0, 1.0);
        return Stack(fit: StackFit.expand, children: [
          Hero(
            tag: 'trip-card-${trip.id}',
            flightShuttleBuilder: tripHeroShuttle(trip),
            child: TravelBackdrop(color: color),
          ),
          // Collapsed title.
          Positioned(
            top: top,
            left: 72,
            right: 120,
            height: kToolbarHeight,
            child: Opacity(
              opacity: (1 - t * 2.5).clamp(0.0, 1.0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('${trip.emoji}  ${trip.name}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
              ),
            ),
          ),
          // Expanded content.
          Positioned(
            left: 20,
            right: 20,
            bottom: _tabStrip + 18,
            child: Opacity(
              opacity: ((t - 0.35) / 0.65).clamp(0.0, 1.0),
              child: Transform.translate(
                offset: Offset(0, (1 - t) * 24),
                child: _HeaderContent(trip: trip),
              ),
            ),
          ),
        ]);
      }),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(_tabStrip),
        child: Container(
          height: _tabStrip,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(color: scheme.surfaceContainerHigh, borderRadius: BorderRadius.circular(16)),
            child: TabBar(
              controller: tabs,
              dividerColor: Colors.transparent,
              indicatorSize: TabBarIndicatorSize.tab,
              indicator: BoxDecoration(
                color: scheme.primary,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [BoxShadow(color: scheme.primary.withValues(alpha: 0.35), blurRadius: 8, offset: const Offset(0, 3))],
              ),
              splashBorderRadius: BorderRadius.circular(12),
              labelColor: scheme.onPrimary,
              unselectedLabelColor: scheme.onSurfaceVariant,
              labelPadding: const EdgeInsets.symmetric(horizontal: 2),
              labelStyle: const TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w800, fontSize: 12.5),
              unselectedLabelStyle: const TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w600, fontSize: 12.5),
              tabs: [
                for (final name in tripTabs)
                  Tab(height: 38, child: FittedBox(fit: BoxFit.scaleDown, child: Text(name))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderContent extends StatelessWidget {
  const _HeaderContent({required this.trip});
  final Trip trip;

  @override
  Widget build(BuildContext context) {
    final today = dayOf(DateTime.now());
    final daysTo = trip.startDate.difference(today).inDays;
    final during = daysTo <= 0 && !today.isAfter(trip.endDate);
    final done = today.isAfter(trip.endDate);
    final (number, label) = done
        ? ('✓', 'Trip completed')
        : during
            ? ('${today.difference(trip.startDate).inDays + 1}', 'Day of ${trip.dayCount}')
            : ('$daysTo', daysTo == 1 ? 'day to go' : 'days to go');

    final total = trip.endDate.difference(trip.startDate).inDays + 1;
    final progress = done ? 1.0 : during ? (today.difference(trip.startDate).inDays + 0.5) / total : 0.0;
    final soft = Colors.white.withValues(alpha: 0.9);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        Container(
          width: 52,
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.22), borderRadius: BorderRadius.circular(16)),
          child: Text(trip.emoji, style: const TextStyle(fontSize: 28)),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(trip.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.6, height: 1.15)),
            if (trip.destination.isNotEmpty) ...[
              const SizedBox(height: 3),
              Row(children: [
                Icon(Icons.place_rounded, size: 15, color: soft),
                const SizedBox(width: 3),
                Flexible(
                  child: Text(trip.destination,
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: soft, fontWeight: FontWeight.w600, fontSize: 14)),
                ),
              ]),
            ],
          ]),
        ),
        const SizedBox(width: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(16)),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(number, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800, height: 1.1)),
            Text(label, style: TextStyle(color: soft, fontWeight: FontWeight.w600, fontSize: 11)),
          ]),
        ),
      ]),
      const SizedBox(height: 18),
      JourneyTrack(progress: progress, startLabel: fmtDayLong(trip.startDate), endLabel: fmtDayLong(trip.endDate)),
      if (trip.people.isNotEmpty) ...[
        const SizedBox(height: 12),
        Row(children: [
          AvatarStack(people: trip.people, size: 26),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '${trip.people.length} ${trip.people.length == 1 ? 'traveller' : 'travellers'}  ·  ${trip.dayCount} ${trip.dayCount == 1 ? 'day' : 'days'}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: soft, fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
        ]),
      ],
    ]);
  }
}

// ---------------------------------------------------------------------------
// Floating button that follows the tab
// ---------------------------------------------------------------------------

class _Fab extends StatelessWidget {
  const _Fab({required this.tab, required this.trip, required this.focusDay});
  final int tab;
  final Trip trip;
  final ValueNotifier<DateTime?> focusDay;

  @override
  Widget build(BuildContext context) {
    final (IconData icon, String label, VoidCallback? onTap) = switch (tab) {
      0 => (
          Icons.add_rounded,
          'Add plan',
          () => editActivity(context, trip, day: focusDay.value ?? defaultPlanDay(trip)),
        ),
      2 => (Icons.add_rounded, 'Add booking', () => showAddBooking(context, trip)),
      3 => (Icons.add_rounded, 'Add expense', () => editExpense(context, trip)),
      4 => (Icons.add_photo_alternate_rounded, 'Add memories', () => addMemories(context, trip)),
      _ => (Icons.add_rounded, '', null),
    };
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 260),
      transitionBuilder: (c, a) => ScaleTransition(scale: CurvedAnimation(parent: a, curve: Curves.easeOutBack), child: c),
      child: onTap == null
          ? const SizedBox.shrink(key: ValueKey('none'))
          : FloatingActionButton.extended(
              key: ValueKey(tab),
              heroTag: 'trip-fab',
              onPressed: onTap,
              icon: Icon(icon),
              label: Text(label),
            ),
    );
  }
}

Future<void> addMemories(BuildContext context, Trip trip) async {
  final picked = await pickAttachments(context, visualOnly: true);
  if (picked.isEmpty || !context.mounted) return;
  trip.memories.addAll(picked);
  TripScope.read(context).touch(trip);
  toast(context, 'Added ${picked.length} ${picked.length == 1 ? 'memory' : 'memories'} 💛');
}

/// Today during the trip, otherwise day 1.
DateTime defaultPlanDay(Trip trip) {
  final today = dayOf(DateTime.now());
  return (today.isBefore(trip.startDate) || today.isAfter(trip.endDate)) ? trip.startDate : today;
}

// ---------------------------------------------------------------------------
// Day helpers shared by tabs
// ---------------------------------------------------------------------------

/// Things that happen on a day, merged from bookings and the plan.
sealed class DayEntry {
  const DayEntry(this.minutes);
  final int? minutes;

  /// When this entry is over (for gap and overlap hints).
  int? get endMinutes;
}

class ActivityEntry extends DayEntry {
  ActivityEntry(this.activity) : super(activity.startMinutes);
  final Activity activity;

  @override
  int? get endMinutes => activity.endMinutes ?? activity.startMinutes;
}

class HotelEntry extends DayEntry {
  HotelEntry(this.hotel, this.checkIn) : super(_m(checkIn ? hotel.checkIn : hotel.checkOut));
  final Hotel hotel;
  final bool checkIn;

  @override
  int? get endMinutes => minutes;
}

class TicketEntry extends DayEntry {
  TicketEntry(this.ticket) : super(_m(ticket.depart));
  final Ticket ticket;

  @override
  int? get endMinutes {
    final a = ticket.arrive;
    if (a == null) return minutes;
    return dayOf(a) == dayOf(ticket.depart) ? _m(a) : 24 * 60;
  }
}

int _m(DateTime d) => d.hour * 60 + d.minute;

List<DayEntry> entriesOn(Trip trip, DateTime day) {
  final d = dayOf(day);
  final out = <DayEntry>[
    for (final h in trip.hotels) ...[
      if (dayOf(h.checkIn) == d) HotelEntry(h, true),
      if (dayOf(h.checkOut) == d) HotelEntry(h, false),
    ],
    for (final t in trip.tickets)
      if (dayOf(t.depart) == d) TicketEntry(t),
  ];
  out.sort((a, b) => a.minutes!.compareTo(b.minutes!));
  // Merge timed activities in; untimed ones go at the end.
  final acts = trip.activitiesOn(d);
  final merged = <DayEntry>[];
  var i = 0;
  for (final a in acts.where((a) => a.startMinutes != null)) {
    while (i < out.length && out[i].minutes! <= a.startMinutes!) {
      merged.add(out[i++]);
    }
    merged.add(ActivityEntry(a));
  }
  merged.addAll(out.skip(i));
  merged.addAll(acts.where((a) => a.startMinutes == null).map(ActivityEntry.new));
  return merged;
}

/// The hotel you sleep at on the night of [day], if any.
Hotel? stayingAt(Trip trip, DateTime day) {
  final d = dayOf(day);
  for (final h in trip.hotels) {
    if (!d.isBefore(dayOf(h.checkIn)) && d.isBefore(dayOf(h.checkOut))) return h;
  }
  return null;
}
