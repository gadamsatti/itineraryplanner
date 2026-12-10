import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../editors.dart';
import '../format.dart';
import '../media_ui.dart';
import '../meta.dart';
import '../widgets.dart';
import 'trip_screen.dart';

class BookingsTab extends StatelessWidget {
  const BookingsTab({super.key, required this.trip});
  final Trip trip;

  @override
  Widget build(BuildContext context) {
    final hotels = List.of(trip.hotels)..sort((a, b) => a.checkIn.compareTo(b.checkIn));
    final tickets = List.of(trip.tickets)..sort((a, b) => a.depart.compareTo(b.depart));
    var i = 0;

    if (hotels.isEmpty && tickets.isEmpty) {
      return TabScroll(storageKey: 'bookings', slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyState(
            emoji: '🎫',
            title: 'No bookings yet',
            message: 'Keep hotel confirmations, flights, trains and event tickets in one place, with their bills.',
            action: FilledButton.icon(
              onPressed: () => showAddBooking(context, trip),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add a booking'),
            ),
          ),
        ),
      ]);
    }

    return TabScroll(storageKey: 'bookings', slivers: [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverList.list(children: [
          if (tickets.isNotEmpty) ...[
            SectionTitle('Tickets · ${tickets.length}'),
            for (final t in tickets)
              Entrance(
                key: ValueKey(t.id),
                index: i++,
                child: Padding(padding: const EdgeInsets.only(bottom: 14), child: TicketCard(trip: trip, ticket: t)),
              ),
          ],
          if (hotels.isNotEmpty) ...[
            SectionTitle('Stays · ${hotels.length}'),
            for (final h in hotels)
              Entrance(
                key: ValueKey(h.id),
                index: i++,
                child: Padding(padding: const EdgeInsets.only(bottom: 14), child: HotelCard(trip: trip, hotel: h)),
              ),
          ],
        ]),
      ),
    ]);
  }
}

Future<void> showAddBooking(BuildContext context, Trip trip) async {
  final choice = await showModalBottomSheet<String>(
    context: context,
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Row(children: [
          Expanded(child: _BigChoice(emoji: '🏨', label: 'Hotel / stay', onTap: () => Navigator.pop(c, 'hotel'))),
          const SizedBox(width: 12),
          Expanded(child: _BigChoice(emoji: '🎟️', label: 'Ticket', onTap: () => Navigator.pop(c, 'ticket'))),
        ]),
      ),
    ),
  );
  if (!context.mounted) return;
  if (choice == 'hotel') {
    await editHotel(context, trip);
  } else if (choice == 'ticket') {
    await editTicket(context, trip);
  }
}

class _BigChoice extends StatelessWidget {
  const _BigChoice({required this.emoji, required this.label, required this.onTap});
  final String emoji, label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Entrance(
        child: Pressable(
          onTap: onTap,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Column(children: [
                Text(emoji, style: const TextStyle(fontSize: 40)),
                const SizedBox(height: 8),
                Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
              ]),
            ),
          ),
        ),
      );
}

class HotelCard extends StatelessWidget {
  const HotelCard({super.key, required this.trip, required this.hotel});
  final Trip trip;
  final Hotel hotel;

  @override
  Widget build(BuildContext context) {
    final h = hotel;
    final scheme = Theme.of(context).colorScheme;
    final cost = h.groupCost(trip.people.length);
    final info = [
      if (h.confirmation.isNotEmpty) (Icons.tag_rounded, 'Confirmation', h.confirmation),
      if (h.phone.isNotEmpty) (Icons.call_rounded, 'Phone', h.phone),
    ];
    return Pressable(
      scale: 0.98,
      onTap: () => editHotel(context, trip, hotel: h),
      child: Card(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF7C4DFF), Color(0xFF536DFE)])),
            child: Row(children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(14)),
                child: const Text('🏨', style: TextStyle(fontSize: 24)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(h.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 17)),
                  if (h.address.isNotEmpty)
                    Text(h.address, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 13)),
                ]),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(20)),
                child: Text('${h.nights} night${h.nights == 1 ? '' : 's'}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: Row(children: [
              Expanded(child: _TimeBlock(label: 'Check-in', date: h.checkIn)),
              Icon(Icons.east_rounded, color: scheme.outline),
              Expanded(child: _TimeBlock(label: 'Check-out', date: h.checkOut, end: true)),
            ]),
          ),
          if (info.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Row(children: [
                for (final (i, (icon, label, value)) in info.indexed) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => copyText(context, value, what: '$label copied'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(color: scheme.surfaceContainer, borderRadius: BorderRadius.circular(12)),
                        child: Row(children: [
                          Icon(icon, size: 16, color: scheme.primary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(label, style: TextStyle(fontSize: 10.5, color: scheme.onSurfaceVariant)),
                              Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                            ]),
                          ),
                          Icon(Icons.copy_rounded, size: 14, color: scheme.onSurfaceVariant),
                        ]),
                      ),
                    ),
                  ),
                ],
              ]),
            ),
          if (h.notes.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Text(h.notes, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13)),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            child: Row(children: [
              if (cost > 0)
                Text(money(trip, cost), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))
              else
                Text('No cost added', style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13)),
              const SizedBox(width: 8),
              AttachmentBadge(attachments: h.attachments),
              const Spacer(),
              if (cost > 0)
                TextButton.icon(
                  onPressed: () => editExpense(context, trip, prefill: expenseFromHotel(trip, h)),
                  icon: const Icon(Icons.add_card_rounded, size: 18),
                  label: const Text('Log expense'),
                ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _TimeBlock extends StatelessWidget {
  const _TimeBlock({required this.label, required this.date, this.end = false});
  final String label;
  final DateTime date;
  final bool end;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: end ? CrossAxisAlignment.end : CrossAxisAlignment.start, children: [
      Text(label, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12)),
      Text(fmtTime(date), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
      Text(fmtDayLong(date), style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12)),
    ]);
  }
}

/// A ticket drawn like a boarding pass, with punched notches.
class TicketCard extends StatelessWidget {
  const TicketCard({super.key, required this.trip, required this.ticket});
  final Trip trip;
  final Ticket ticket;

  @override
  Widget build(BuildContext context) {
    final t = ticket;
    final meta = ticketMeta(t.kind);
    final scheme = Theme.of(context).colorScheme;
    final dur = t.arrive?.difference(t.depart);

    return Pressable(
      scale: 0.98,
      onTap: () => editTicket(context, trip, ticket: t),
      child: ClipPath(
        clipper: _TicketClipper(notchY: 118),
        child: Container(
          color: scheme.surfaceContainerLow,
          child: Column(children: [
            Container(
              height: 118,
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [meta.color, Color.lerp(meta.color, Colors.black, 0.3)!]),
              ),
              child: Column(children: [
                Row(children: [
                  Icon(meta.icon, color: Colors.white, size: 18),
                  const SizedBox(width: 6),
                  Text(meta.label.toUpperCase(),
                      style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w700, fontSize: 12, letterSpacing: 1.2)),
                  const Spacer(),
                  Flexible(
                    child: Text(t.title,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                  ),
                ]),
                const Spacer(),
                if (t.from.isNotEmpty || t.to.isNotEmpty)
                  Row(children: [
                    Expanded(child: _Place(code: t.from, time: fmtTime(t.depart))),
                    Column(children: [
                      Icon(meta.icon, color: Colors.white, size: 22),
                      if (dur != null)
                        Text(fmtDuration(dur), style: const TextStyle(color: Colors.white70, fontSize: 11)),
                    ]),
                    Expanded(child: _Place(code: t.to, time: t.arrive == null ? '' : fmtTime(t.arrive!), end: true)),
                  ])
                else
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(fmtTime(t.depart),
                        style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900)),
                  ),
              ]),
            ),
            CustomPaint(
              size: const Size(double.infinity, 1),
              painter: _DashPainter(scheme.outlineVariant),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 10, 8),
              child: Row(children: [
                Expanded(
                  child: Wrap(runSpacing: 8, children: [
                    _Field(label: 'Date', value: fmtDayLong(t.depart)),
                    if (t.seat.isNotEmpty) _Field(label: 'Seat', value: t.seat),
                    if (t.reference.isNotEmpty)
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () => copyText(context, t.reference, what: 'Reference copied'),
                        child: _Field(label: 'Ref · tap to copy', value: t.reference),
                      ),
                  ]),
                ),
                AttachmentBadge(attachments: t.attachments),
                if (t.estCost > 0)
                  IconButton(
                    tooltip: 'Log ${money(trip, t.groupCost(trip.people.length))} as an expense',
                    icon: const Icon(Icons.add_card_rounded),
                    onPressed: () => editExpense(context, trip, prefill: expenseFromTicket(trip, t)),
                  ),
              ]),
            ),
            if (t.notes.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(t.notes, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13)),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

class _Place extends StatelessWidget {
  const _Place({required this.code, required this.time, this.end = false});
  final String code, time;
  final bool end;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: end ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Text(code.isEmpty ? '—' : code,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: 1)),
          Text(time, style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w600)),
        ],
      );
}

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.value});
  final String label, value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant)),
          Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
        ]),
      );
}

class _TicketClipper extends CustomClipper<Path> {
  _TicketClipper({required this.notchY});
  final double notchY;

  @override
  Path getClip(Size size) {
    const r = 10.0, corner = 20.0;
    final rect = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(corner));
    final notches = Path()
      ..addOval(Rect.fromCircle(center: Offset(0, notchY), radius: r))
      ..addOval(Rect.fromCircle(center: Offset(size.width, notchY), radius: r));
    return Path.combine(PathOperation.difference, Path()..addRRect(rect), notches);
  }

  @override
  bool shouldReclip(_TicketClipper old) => old.notchY != notchY;
}

class _DashPainter extends CustomPainter {
  _DashPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1.5;
    for (double x = 16; x < size.width - 16; x += 10) {
      canvas.drawLine(Offset(x, 0), Offset(x + 5, 0), p);
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}
