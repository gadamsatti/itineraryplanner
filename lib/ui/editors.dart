// Bottom-sheet editors for every kind of item in a trip.

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/media.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../logic/money.dart';
import 'fields.dart';
import 'format.dart';
import 'media_ui.dart';
import 'meta.dart';
import 'widgets.dart';

TextEditingController _amount(double v) => TextEditingController(text: v == 0 ? '' : fmtNumber(v).replaceAll(',', ''));

/// Shared handling of bills/photos/videos while an editor is open. Files
/// added and then cancelled are cleaned up; removals apply on save.
mixin _AttachmentEditing<T extends StatefulWidget> on State<T> {
  List<Attachment> get initialAttachments;
  late final List<Attachment> atts = List.of(initialAttachments);
  final _added = <Attachment>{};
  final _removed = <Attachment>{};
  bool _committed = false;

  Widget attachmentStrip() => AttachmentStrip(
        attachments: atts,
        onAdd: (list) => setState(() {
          atts.addAll(list);
          _added.addAll(list);
        }),
        onRemove: (a) {
          setState(() => atts.remove(a));
          if (_added.remove(a)) {
            MediaStore.deleteIfUnused(a, const []);
          } else {
            _removed.add(a);
          }
        },
      );

  /// Call after the edited item is in the trip.
  void commitAttachments(List<Attachment> target) {
    _committed = true;
    target
      ..clear()
      ..addAll(atts);
    final trips = TripScope.read(context).trips;
    for (final a in _removed) {
      MediaStore.deleteIfUnused(a, trips);
    }
  }

  @override
  void dispose() {
    if (!_committed) {
      for (final a in _added) {
        MediaStore.deleteIfUnused(a, const []);
      }
    }
    super.dispose();
  }
}

// ---------------------------------------------------------------------------
// Trip
// ---------------------------------------------------------------------------

Future<Trip?> editTrip(BuildContext context, {Trip? trip}) =>
    showSheet<Trip>(context, (_) => _TripEditor(trip: trip));

class _TripEditor extends StatefulWidget {
  const _TripEditor({this.trip});
  final Trip? trip;

  @override
  State<_TripEditor> createState() => _TripEditorState();
}

class _TripEditorState extends State<_TripEditor> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.trip?.name);
  late final _dest = TextEditingController(text: widget.trip?.destination);
  late final _notes = TextEditingController(text: widget.trip?.notes);
  late String _emoji = widget.trip?.emoji ?? tripEmojis.first;
  late int _color = widget.trip?.color ?? tripColors[DateTime.now().millisecond % tripColors.length];
  late String _currency = widget.trip?.currency ?? currencies.first;
  late bool _perPerson = widget.trip?.costsPerPerson ?? true;
  late DateTime _start = widget.trip?.startDate ?? dayOf(DateTime.now()).add(const Duration(days: 7));
  late DateTime _end = widget.trip?.endDate ?? _start.add(const Duration(days: 3));

  @override
  Widget build(BuildContext context) {
    final isNew = widget.trip == null;
    return EditorSheet(
      formKey: _form,
      title: isNew ? 'New trip' : 'Edit trip',
      saveLabel: isNew ? 'Create trip' : 'Save',
      onSave: _save,
      children: [
        SizedBox(
          height: 64,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final e in tripEmojis)
                Pressable(
                  onTap: () => setState(() => _emoji = e),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutBack,
                    margin: const EdgeInsets.only(right: 8),
                    width: 56,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: e == _emoji ? Color(_color).withValues(alpha: 0.2) : Colors.transparent,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: e == _emoji ? Color(_color) : Colors.transparent, width: 2),
                    ),
                    child: AnimatedScale(
                      scale: e == _emoji ? 1.15 : 0.9,
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOutBack,
                      child: Text(e, style: const TextStyle(fontSize: 28)),
                    ),
                  ),
                ),
            ],
          ),
        ),
        TextFormField(
          controller: _name,
          autofocus: isNew,
          textCapitalization: TextCapitalization.sentences,
          validator: requiredText,
          decoration: const InputDecoration(labelText: 'Trip name', hintText: 'Summer in Kerala'),
        ),
        TextFormField(
          controller: _dest,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Destination', prefixIcon: Icon(Icons.place_outlined)),
        ),
        PickerTile(
          label: 'Dates · ${_end.difference(_start).inDays + 1} days',
          value: fmtRange(_start, _end),
          icon: Icons.date_range_rounded,
          onTap: () async {
            final r = await showDateRangePicker(
              context: context,
              firstDate: DateTime(2000),
              lastDate: DateTime(2100),
              initialDateRange: DateTimeRange(start: _start, end: _end),
            );
            if (r != null) {
              setState(() {
                _start = dayOf(r.start);
                _end = dayOf(r.end);
              });
            }
          },
        ),
        const Text('Colour', style: TextStyle(fontWeight: FontWeight.w700)),
        Wrap(spacing: 10, runSpacing: 10, children: [
          for (final c in tripColors)
            Pressable(
              onTap: () => setState(() => _color = c),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Color(c),
                  shape: BoxShape.circle,
                  border: Border.all(color: c == _color ? Theme.of(context).colorScheme.onSurface : Colors.transparent, width: 3),
                ),
                child: c == _color ? const Icon(Icons.check_rounded, color: Colors.white, size: 20) : null,
              ),
            ),
        ]),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('How do you plan costs?', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: true, icon: Icon(Icons.person_rounded), label: Text('Per person')),
                ButtonSegment(value: false, icon: Icon(Icons.groups_rounded), label: Text('Whole group')),
              ],
              selected: {_perPerson},
              onSelectionChanged: (v) => setState(() => _perPerson = v.first),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              '${_perPerson ? 'Plan for one person; the budget grows as you add people.' : 'Costs you enter are for everyone together.'} '
              'You can still change it on each plan.',
              style: TextStyle(fontSize: 12.5, height: 1.35, color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ),
        ]),
        const Text('Currency', style: TextStyle(fontWeight: FontWeight.w700)),
        ChoiceChips<String>(
          values: currencies,
          selected: _currency,
          label: (c) => c.trim(),
          onSelected: (c) => setState(() => _currency = c),
        ),
        TextFormField(
          controller: _notes,
          minLines: 2,
          maxLines: 5,
          decoration: const InputDecoration(labelText: 'Notes', alignLabelWithHint: true),
        ),
      ],
    );
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final store = TripScope.read(context);
    var t = widget.trip;
    if (t == null) {
      t = Trip(name: _name.text.trim(), startDate: _start, endDate: _end);
      _apply(t);
      store.add(t);
    } else {
      _apply(t);
      t.setDates(_start, _end);
      store.touch(t);
    }
    Navigator.pop(context, t);
  }

  void _apply(Trip t) {
    t
      ..name = _name.text.trim()
      ..destination = _dest.text.trim()
      ..notes = _notes.text.trim()
      ..emoji = _emoji
      ..color = _color
      ..currency = _currency
      ..costsPerPerson = _perPerson;
  }
}

// ---------------------------------------------------------------------------
// Activity
// ---------------------------------------------------------------------------

/// Edits [activity], or adds a new one on [day]. [prefill] seeds a new one
/// (used by the quick-add chips).
Future<void> editActivity(BuildContext context, Trip trip, {Activity? activity, DateTime? day, Activity? prefill}) =>
    showSheet(context, (_) => _ActivityEditor(trip: trip, activity: activity, day: day, prefill: prefill));

class _ActivityEditor extends StatefulWidget {
  const _ActivityEditor({required this.trip, this.activity, this.day, this.prefill});
  final Trip trip;
  final Activity? activity;
  final Activity? prefill;
  final DateTime? day;

  @override
  State<_ActivityEditor> createState() => _ActivityEditorState();
}

class _ActivityEditorState extends State<_ActivityEditor> with _AttachmentEditing {
  final _form = GlobalKey<FormState>();
  Activity? get a => widget.activity ?? widget.prefill;
  bool get isNew => widget.activity == null;

  @override
  List<Attachment> get initialAttachments => widget.activity?.attachments ?? [];
  late final _title = TextEditingController(text: a?.title);
  late final _place = TextEditingController(text: a?.place);
  late final _address = TextEditingController(text: a?.address);
  late final _notes = TextEditingController(text: a?.notes);
  late final _cost = _amount(a?.estCost ?? 0);
  late ActivityKind _kind = a?.kind ?? ActivityKind.sight;
  late bool _perPerson = widget.activity?.perPerson ?? widget.trip.costsPerPerson;
  late DateTime _day = a?.day ?? widget.day ?? widget.trip.startDate;
  late int? _start = a?.startMinutes;
  late int? _end = a?.endMinutes;

  @override
  Widget build(BuildContext context) {
    final trip = widget.trip;
    return EditorSheet(
      formKey: _form,
      title: isNew ? 'Add to plan' : 'Edit plan item',
      onSave: _save,
      onDelete: isNew ? null : _delete,
      children: [
        TextFormField(
          controller: _title,
          autofocus: a == null,
          textCapitalization: TextCapitalization.sentences,
          validator: requiredText,
          decoration: const InputDecoration(labelText: 'What are you doing?', hintText: 'Visit the old fort'),
        ),
        ChoiceChips<ActivityKind>(
          values: ActivityKind.values,
          selected: _kind,
          label: (k) => activityMeta(k).label,
          icon: (k) => activityMeta(k).icon,
          color: (k) => activityMeta(k).color,
          onSelected: (k) => setState(() => _kind = k),
        ),
        DayPicker(trip: trip, selected: _day, onChanged: (d) => setState(() => _day = d)),
        Row(children: [
          Expanded(
            child: PickerTile(
              label: 'Starts',
              value: _start == null ? null : fmtMinutes(_start!),
              icon: Icons.schedule_rounded,
              onTap: () async {
                final m = await pickMinutes(context, _start);
                if (m != null) setState(() => _start = m);
              },
              onClear: () => setState(() => _start = null),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: PickerTile(
              label: 'Ends',
              value: _end == null ? null : fmtMinutes(_end!),
              icon: Icons.timelapse_rounded,
              onTap: () async {
                final m = await pickMinutes(context, _end ?? (_start == null ? null : _start! + 60));
                if (m != null) setState(() => _end = m);
              },
              onClear: () => setState(() => _end = null),
            ),
          ),
        ]),
        TextFormField(
          controller: _place,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Place', prefixIcon: Icon(Icons.place_outlined)),
        ),
        TextFormField(controller: _address, decoration: const InputDecoration(labelText: 'Address')),
        CostField(
          controller: _cost,
          perPerson: _perPerson,
          onPerPersonChanged: (v) => setState(() => _perPerson = v),
          people: trip.people.length,
          currency: trip.currency,
        ),
        attachmentStrip(),
        TextFormField(
          controller: _notes,
          minLines: 2,
          maxLines: 5,
          decoration: const InputDecoration(labelText: 'Notes', alignLabelWithHint: true),
        ),
      ],
    );
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final act = widget.activity ?? Activity(title: '', day: _day);
    act
      ..title = _title.text.trim()
      ..kind = _kind
      ..day = dayOf(_day)
      ..startMinutes = _start
      ..endMinutes = _end
      ..place = _place.text.trim()
      ..address = _address.text.trim()
      ..notes = _notes.text.trim()
      ..estCost = parseAmount(_cost.text) ?? 0
      ..perPerson = _perPerson;
    if (isNew) widget.trip.activities.add(act);
    commitAttachments(act.attachments);
    TripScope.read(context).touch(widget.trip);
    Navigator.pop(context);
  }

  void _delete() {
    final trip = widget.trip;
    final i = trip.activities.indexOf(a!);
    trip.activities.remove(a);
    final store = TripScope.read(context)..touch(trip);
    Navigator.pop(context);
    toast(context, 'Removed “${a!.title}”', action: SnackBarAction(label: 'Undo', onPressed: () {
      trip.activities.insert(i.clamp(0, trip.activities.length), a!);
      store.touch(trip);
    }));
  }
}

// ---------------------------------------------------------------------------
// Hotel
// ---------------------------------------------------------------------------

Future<void> editHotel(BuildContext context, Trip trip, {Hotel? hotel}) =>
    showSheet(context, (_) => _HotelEditor(trip: trip, hotel: hotel));

class _HotelEditor extends StatefulWidget {
  const _HotelEditor({required this.trip, this.hotel});
  final Trip trip;
  final Hotel? hotel;

  @override
  State<_HotelEditor> createState() => _HotelEditorState();
}

class _HotelEditorState extends State<_HotelEditor> with _AttachmentEditing {
  final _form = GlobalKey<FormState>();
  Hotel? get h => widget.hotel;

  @override
  List<Attachment> get initialAttachments => h?.attachments ?? [];
  late final _name = TextEditingController(text: h?.name);
  late final _address = TextEditingController(text: h?.address);
  late final _conf = TextEditingController(text: h?.confirmation);
  late final _phone = TextEditingController(text: h?.phone);
  late final _notes = TextEditingController(text: h?.notes);
  late final _cost = _amount(h?.estCost ?? 0);
  late bool _perPerson = h?.perPerson ?? false;
  late DateTime _in = h?.checkIn ?? widget.trip.startDate.add(const Duration(hours: 14));
  late DateTime _out = h?.checkOut ?? widget.trip.endDate.add(const Duration(hours: 11));

  @override
  Widget build(BuildContext context) {
    final nights = dayOf(_out).difference(dayOf(_in)).inDays;
    return EditorSheet(
      formKey: _form,
      title: h == null ? 'Add hotel' : 'Edit hotel',
      onSave: _save,
      onDelete: h == null ? null : _delete,
      children: [
        TextFormField(
          controller: _name,
          autofocus: h == null,
          textCapitalization: TextCapitalization.words,
          validator: requiredText,
          decoration: const InputDecoration(labelText: 'Hotel / stay name', prefixIcon: Icon(Icons.hotel_rounded)),
        ),
        PickerTile(
          label: 'Check-in',
          value: fmtDateTime(_in),
          icon: Icons.login_rounded,
          onTap: () async {
            final d = await pickDateTime(context, _in);
            if (d != null) setState(() => _in = d);
          },
        ),
        PickerTile(
          label: 'Check-out · ${nights < 0 ? 'before check-in!' : '$nights night${nights == 1 ? '' : 's'}'}',
          value: fmtDateTime(_out),
          icon: Icons.logout_rounded,
          onTap: () async {
            final d = await pickDateTime(context, _out);
            if (d != null) setState(() => _out = d);
          },
        ),
        TextFormField(controller: _address, decoration: const InputDecoration(labelText: 'Address', prefixIcon: Icon(Icons.place_outlined))),
        TextFormField(controller: _conf, decoration: const InputDecoration(labelText: 'Confirmation number', prefixIcon: Icon(Icons.tag_rounded))),
        TextFormField(controller: _phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone', prefixIcon: Icon(Icons.call_outlined))),
        CostField(
          controller: _cost,
          label: 'Cost (estimate)',
          perPerson: _perPerson,
          onPerPersonChanged: (v) => setState(() => _perPerson = v),
          people: widget.trip.people.length,
          currency: widget.trip.currency,
        ),
        attachmentStrip(),
        TextFormField(controller: _notes, minLines: 2, maxLines: 5, decoration: const InputDecoration(labelText: 'Notes', alignLabelWithHint: true)),
      ],
    );
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    if (_out.isBefore(_in)) {
      toast(context, 'Check-out must be after check-in');
      return;
    }
    final hotel = h ?? Hotel(name: '', checkIn: _in, checkOut: _out);
    hotel
      ..name = _name.text.trim()
      ..checkIn = _in
      ..checkOut = _out
      ..address = _address.text.trim()
      ..confirmation = _conf.text.trim()
      ..phone = _phone.text.trim()
      ..estCost = parseAmount(_cost.text) ?? 0
      ..perPerson = _perPerson
      ..notes = _notes.text.trim();
    if (h == null) widget.trip.hotels.add(hotel);
    commitAttachments(hotel.attachments);
    TripScope.read(context).touch(widget.trip);
    Navigator.pop(context);
  }

  void _delete() {
    final trip = widget.trip;
    final i = trip.hotels.indexOf(h!);
    trip.hotels.remove(h);
    final store = TripScope.read(context)..touch(trip);
    Navigator.pop(context);
    toast(context, 'Removed ${h!.name}', action: SnackBarAction(label: 'Undo', onPressed: () {
      trip.hotels.insert(i.clamp(0, trip.hotels.length), h!);
      store.touch(trip);
    }));
  }
}

// ---------------------------------------------------------------------------
// Ticket
// ---------------------------------------------------------------------------

Future<void> editTicket(BuildContext context, Trip trip, {Ticket? ticket}) =>
    showSheet(context, (_) => _TicketEditor(trip: trip, ticket: ticket));

class _TicketEditor extends StatefulWidget {
  const _TicketEditor({required this.trip, this.ticket});
  final Trip trip;
  final Ticket? ticket;

  @override
  State<_TicketEditor> createState() => _TicketEditorState();
}

class _TicketEditorState extends State<_TicketEditor> with _AttachmentEditing {
  final _form = GlobalKey<FormState>();
  Ticket? get t => widget.ticket;

  @override
  List<Attachment> get initialAttachments => t?.attachments ?? [];
  late final _title = TextEditingController(text: t?.title);
  late final _from = TextEditingController(text: t?.from);
  late final _to = TextEditingController(text: t?.to);
  late final _seat = TextEditingController(text: t?.seat);
  late final _ref = TextEditingController(text: t?.reference);
  late final _notes = TextEditingController(text: t?.notes);
  late final _cost = _amount(t?.estCost ?? 0);
  late TicketKind _kind = t?.kind ?? TicketKind.flight;
  late bool _perPerson = t?.perPerson ?? widget.trip.costsPerPerson;
  late DateTime _depart = t?.depart ?? widget.trip.startDate.add(const Duration(hours: 9));
  late DateTime? _arrive = t?.arrive;

  @override
  Widget build(BuildContext context) {
    final isEvent = _kind == TicketKind.event;
    return EditorSheet(
      formKey: _form,
      title: t == null ? 'Add ticket' : 'Edit ticket',
      onSave: _save,
      onDelete: t == null ? null : _delete,
      children: [
        ChoiceChips<TicketKind>(
          values: TicketKind.values,
          selected: _kind,
          label: (k) => ticketMeta(k).label,
          icon: (k) => ticketMeta(k).icon,
          color: (k) => ticketMeta(k).color,
          onSelected: (k) => setState(() => _kind = k),
        ),
        TextFormField(
          controller: _title,
          validator: requiredText,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            labelText: isEvent ? 'Event / venue' : 'Carrier & number',
            hintText: isEvent ? 'Museum entry' : 'AI 302 · Rajdhani Express',
          ),
        ),
        if (!isEvent)
          Row(children: [
            Expanded(child: TextFormField(controller: _from, textCapitalization: TextCapitalization.characters, decoration: const InputDecoration(labelText: 'From'))),
            const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Icon(Icons.arrow_forward_rounded)),
            Expanded(child: TextFormField(controller: _to, textCapitalization: TextCapitalization.characters, decoration: const InputDecoration(labelText: 'To'))),
          ]),
        PickerTile(
          label: isEvent ? 'Starts' : 'Departs',
          value: fmtDateTime(_depart),
          icon: Icons.flight_takeoff_rounded,
          onTap: () async {
            final d = await pickDateTime(context, _depart);
            if (d != null) setState(() => _depart = d);
          },
        ),
        PickerTile(
          label: isEvent ? 'Ends' : 'Arrives',
          value: _arrive == null ? null : fmtDateTime(_arrive!),
          icon: Icons.flight_land_rounded,
          onTap: () async {
            final d = await pickDateTime(context, _arrive ?? _depart.add(const Duration(hours: 2)));
            if (d != null) setState(() => _arrive = d);
          },
          onClear: () => setState(() => _arrive = null),
        ),
        Row(children: [
          Expanded(child: TextFormField(controller: _seat, decoration: const InputDecoration(labelText: 'Seat / class'))),
          const SizedBox(width: 10),
          Expanded(child: TextFormField(controller: _ref, textCapitalization: TextCapitalization.characters, decoration: const InputDecoration(labelText: 'PNR / booking ref'))),
        ]),
        CostField(
          controller: _cost,
          label: 'Cost (estimate)',
          perPerson: _perPerson,
          onPerPersonChanged: (v) => setState(() => _perPerson = v),
          people: widget.trip.people.length,
          currency: widget.trip.currency,
        ),
        attachmentStrip(),
        TextFormField(controller: _notes, minLines: 2, maxLines: 5, decoration: const InputDecoration(labelText: 'Notes', alignLabelWithHint: true)),
      ],
    );
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    if (_arrive != null && _arrive!.isBefore(_depart)) {
      toast(context, 'Arrival must be after departure');
      return;
    }
    final ticket = t ?? Ticket(kind: _kind, title: '', depart: _depart);
    ticket
      ..kind = _kind
      ..title = _title.text.trim()
      ..from = _from.text.trim()
      ..to = _to.text.trim()
      ..depart = _depart
      ..arrive = _arrive
      ..seat = _seat.text.trim()
      ..reference = _ref.text.trim()
      ..estCost = parseAmount(_cost.text) ?? 0
      ..perPerson = _perPerson
      ..notes = _notes.text.trim();
    if (t == null) widget.trip.tickets.add(ticket);
    commitAttachments(ticket.attachments);
    TripScope.read(context).touch(widget.trip);
    Navigator.pop(context);
  }

  void _delete() {
    final trip = widget.trip;
    final i = trip.tickets.indexOf(t!);
    trip.tickets.remove(t);
    final store = TripScope.read(context)..touch(trip);
    Navigator.pop(context);
    toast(context, 'Removed ${t!.title}', action: SnackBarAction(label: 'Undo', onPressed: () {
      trip.tickets.insert(i.clamp(0, trip.tickets.length), t!);
      store.touch(trip);
    }));
  }
}

// ---------------------------------------------------------------------------
// Expense
// ---------------------------------------------------------------------------

/// Opens the expense editor. [prefill] seeds a new expense (e.g. from a booking).
Future<void> editExpense(BuildContext context, Trip trip, {Expense? expense, Expense? prefill}) =>
    showSheet(context, (_) => _ExpenseEditor(trip: trip, expense: expense, prefill: prefill));

class _ExpenseEditor extends StatefulWidget {
  const _ExpenseEditor({required this.trip, this.expense, this.prefill});
  final Trip trip;
  final Expense? expense;
  final Expense? prefill;

  @override
  State<_ExpenseEditor> createState() => _ExpenseEditorState();
}

class _ExpenseEditorState extends State<_ExpenseEditor> with _AttachmentEditing {
  final _form = GlobalKey<FormState>();
  Expense? get e => widget.expense ?? widget.prefill;

  @override
  List<Attachment> get initialAttachments => widget.expense?.attachments ?? [];
  Trip get trip => widget.trip;
  late final _title = TextEditingController(text: e?.title);
  late final _amountCtl = _amount(e?.amount ?? 0)..addListener(() => setState(() {}));
  late final _notes = TextEditingController(text: e?.notes);
  late Category _cat = e?.category ?? Category.food;
  late DateTime _date = e?.date ?? _defaultDate();
  late String _paidBy = (e != null && trip.person(e!.paidBy) != null)
      ? e!.paidBy
      : (trip.people.isEmpty ? '' : trip.people.first.id);
  late bool _exact = e?.exactSplit ?? false;
  late final Set<String> _among = {
    ...(e != null && e!.shares.isNotEmpty ? e!.shares.keys.where((id) => trip.person(id) != null) : trip.people.map((p) => p.id)),
  };
  late final Map<String, TextEditingController> _exactCtl = {
    for (final p in trip.people)
      p.id: _amount(e != null && e!.exactSplit ? (e!.shares[p.id] ?? 0) : 0)..addListener(() => setState(() {})),
  };

  DateTime _defaultDate() {
    final today = dayOf(DateTime.now());
    return (today.isBefore(trip.startDate) || today.isAfter(trip.endDate)) ? trip.startDate : today;
  }

  double get _total => parseAmount(_amountCtl.text) ?? 0;
  double get _exactSum => _exactCtl.values.fold(0, (a, c) => a + (parseAmount(c.text) ?? 0));

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hasPeople = trip.people.isNotEmpty;
    final perHead = _among.isEmpty ? 0.0 : _total / _among.length;
    final left = _total - _exactSum;
    return EditorSheet(
      formKey: _form,
      title: widget.expense == null ? 'Add expense' : 'Edit expense',
      onSave: _save,
      onDelete: widget.expense == null ? null : _delete,
      children: [
        AmountField(controller: _amountCtl, label: 'Amount', currency: trip.currency, autofocus: widget.expense == null && widget.prefill == null),
        TextFormField(
          controller: _title,
          validator: requiredText,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'What was it for?', hintText: 'Dinner at the shack'),
        ),
        ChoiceChips<Category>(
          values: Category.values,
          selected: _cat,
          label: (c) => categoryMeta(c).label,
          icon: (c) => categoryMeta(c).icon,
          color: (c) => categoryMeta(c).color,
          onSelected: (c) => setState(() => _cat = c),
        ),
        PickerTile(
          label: 'Date',
          value: fmtDayLong(_date),
          icon: Icons.event_rounded,
          onTap: () async {
            final d = await pickDate(context, _date);
            if (d != null) setState(() => _date = d);
          },
        ),
        if (!hasPeople)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                const Text('👥', style: TextStyle(fontSize: 24)),
                const SizedBox(width: 12),
                Expanded(child: Text('Add people to the trip to track who paid and split costs.', style: TextStyle(color: scheme.onSurfaceVariant))),
              ]),
            ),
          ),
        if (hasPeople) ...[
          const Text('Paid by', style: TextStyle(fontWeight: FontWeight.w700)),
          SizedBox(
            height: 82,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              for (final p in trip.people)
                Pressable(
                  onTap: () => setState(() => _paidBy = p.id),
                  child: Padding(
                    padding: const EdgeInsets.only(right: 14),
                    child: Column(children: [
                      AnimatedScale(
                        scale: _paidBy == p.id ? 1.1 : 0.9,
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutBack,
                        child: PersonAvatar(person: p, size: 48, selected: _paidBy == p.id),
                      ),
                      const SizedBox(height: 4),
                      Text(p.name, style: TextStyle(fontSize: 12, fontWeight: _paidBy == p.id ? FontWeight.w800 : FontWeight.w400)),
                    ]),
                  ),
                ),
            ]),
          ),
          Row(children: [
            const Expanded(child: Text('Split', style: TextStyle(fontWeight: FontWeight.w700))),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Equally'), icon: Icon(Icons.balance_rounded)),
                ButtonSegment(value: true, label: Text('Exact'), icon: Icon(Icons.tune_rounded)),
              ],
              selected: {_exact},
              onSelectionChanged: (s) => setState(() => _exact = s.first),
            ),
          ]),
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: _exact ? _exactSplit(left) : _equalSplit(perHead),
          ),
        ],
        attachmentStrip(),
        TextFormField(controller: _notes, minLines: 1, maxLines: 4, decoration: const InputDecoration(labelText: 'Notes')),
      ],
    );
  }

  Widget _equalSplit(double perHead) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final p in trip.people)
          FilterChip(
            avatar: PersonAvatar(person: p, size: 24),
            label: Text(p.name),
            selected: _among.contains(p.id),
            onSelected: (v) => setState(() => v ? _among.add(p.id) : _among.remove(p.id)),
          ),
      ]),
      const SizedBox(height: 8),
      AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: Text(
          _among.isEmpty ? 'Pick who shares this' : '${money(trip, perHead)} each · ${_among.length} people',
          key: ValueKey('$perHead${_among.length}'),
          style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w700),
        ),
      ),
    ]);
  }

  Widget _exactSplit(double left) {
    final ok = left.abs() < 0.01;
    return Column(children: [
      for (final p in trip.people)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(children: [
            PersonAvatar(person: p, size: 32),
            const SizedBox(width: 10),
            Expanded(child: Text(p.name)),
            SizedBox(
              width: 140,
              child: TextField(
                controller: _exactCtl[p.id],
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
                decoration: InputDecoration(isDense: true, prefixText: '${trip.currency} '),
              ),
            ),
          ]),
        ),
      Row(children: [
        Icon(ok ? Icons.check_circle_rounded : Icons.info_outline_rounded, color: ok ? Colors.green : Colors.orange, size: 18),
        const SizedBox(width: 6),
        Text(ok ? 'Adds up' : (left > 0 ? '${money(trip, left)} left to assign' : '${money(trip, -left)} too much'),
            style: TextStyle(color: ok ? Colors.green : Colors.orange, fontWeight: FontWeight.w700)),
      ]),
    ]);
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    if (_total <= 0) {
      toast(context, 'Enter an amount');
      return;
    }
    Map<String, double> shares = {};
    if (trip.people.isNotEmpty) {
      if (_exact) {
        if ((_total - _exactSum).abs() >= 0.01) {
          toast(context, 'The split must add up to ${money(trip, _total)}');
          return;
        }
        shares = {
          for (final entry in _exactCtl.entries)
            if ((parseAmount(entry.value.text) ?? 0) > 0) entry.key: parseAmount(entry.value.text)!,
        };
      } else {
        if (_among.isEmpty) {
          toast(context, 'Pick at least one person to split with');
          return;
        }
        shares = {for (final id in _among) id: 1};
      }
    }
    final exp = widget.expense ?? Expense(title: '', amount: 0, paidBy: '', shares: {}, date: _date);
    exp
      ..title = _title.text.trim()
      ..amount = _total
      ..category = _cat
      ..date = dayOf(_date)
      ..paidBy = _paidBy
      ..shares = shares
      ..exactSplit = _exact && trip.people.isNotEmpty
      ..notes = _notes.text.trim();
    if (widget.expense == null) trip.expenses.add(exp);
    commitAttachments(exp.attachments);
    TripScope.read(context).touch(trip);
    Navigator.pop(context);
  }

  void _delete() {
    final exp = widget.expense!;
    final i = trip.expenses.indexOf(exp);
    trip.expenses.remove(exp);
    final store = TripScope.read(context)..touch(trip);
    Navigator.pop(context);
    toast(context, 'Removed “${exp.title}”', action: SnackBarAction(label: 'Undo', onPressed: () {
      trip.expenses.insert(i.clamp(0, trip.expenses.length), exp);
      store.touch(trip);
    }));
  }
}

/// A new, unsaved expense seeded from a booking or plan item.
Expense expenseFrom({required Trip trip, required String title, required double amount, required Category category, required DateTime date}) {
  return Expense(
    title: title,
    amount: amount,
    category: category,
    paidBy: trip.people.isEmpty ? '' : trip.people.first.id,
    shares: {for (final p in trip.people) p.id: 1},
    date: date,
  );
}

Expense expenseFromHotel(Trip trip, Hotel h) =>
    expenseFrom(trip: trip, title: h.name, amount: h.groupCost(trip.people.length), category: Category.stay, date: h.checkIn);

Expense expenseFromTicket(Trip trip, Ticket t) => expenseFrom(
    trip: trip,
    title: '${ticketMeta(t.kind).label}: ${t.title}',
    amount: t.groupCost(trip.people.length),
    category: categoryForTicket(t.kind),
    date: t.depart);

Expense expenseFromActivity(Trip trip, Activity a) => expenseFrom(
    trip: trip, title: a.title, amount: a.groupCost(trip.people.length), category: categoryForActivity(a.kind), date: a.day);

// ---------------------------------------------------------------------------
// Person
// ---------------------------------------------------------------------------

Future<void> editPerson(BuildContext context, Trip trip, {Person? person}) =>
    showSheet(context, (_) => _PersonEditor(trip: trip, person: person));

class _PersonEditor extends StatefulWidget {
  const _PersonEditor({required this.trip, this.person});
  final Trip trip;
  final Person? person;

  @override
  State<_PersonEditor> createState() => _PersonEditorState();
}

class _PersonEditorState extends State<_PersonEditor> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.person?.name)..addListener(() => setState(() {}));
  late int _color = widget.person?.color ?? personColors[widget.trip.people.length % personColors.length];
  late String _emoji = widget.person?.emoji ?? '';
  static const _emojis = ['', '😎', '🤠', '🥳', '🤓', '😺', '🐼', '🦊', '🐯', '🦄', '🌸', '⚡'];

  @override
  Widget build(BuildContext context) {
    final preview = Person(name: _name.text.isEmpty ? '?' : _name.text, color: _color, emoji: _emoji);
    return EditorSheet(
      formKey: _form,
      title: widget.person == null ? 'Add person' : 'Edit person',
      onSave: _save,
      onDelete: widget.person == null ? null : _delete,
      children: [
        Center(child: PersonAvatar(person: preview, size: 76)),
        TextFormField(
          controller: _name,
          autofocus: widget.person == null,
          validator: requiredText,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Name'),
        ),
        Wrap(spacing: 10, runSpacing: 10, children: [
          for (final c in personColors)
            Pressable(
              onTap: () => setState(() => _color = c),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Color(c),
                  shape: BoxShape.circle,
                  border: Border.all(color: c == _color ? Theme.of(context).colorScheme.onSurface : Colors.transparent, width: 3),
                ),
              ),
            ),
        ]),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final e in _emojis)
            ChoiceChip(
              label: Text(e.isEmpty ? 'Initials' : e, style: TextStyle(fontSize: e.isEmpty ? 13 : 20)),
              selected: _emoji == e,
              showCheckmark: false,
              onSelected: (_) => setState(() => _emoji = e),
            ),
        ]),
      ],
    );
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final p = widget.person ?? Person(name: '', color: _color);
    p
      ..name = _name.text.trim()
      ..color = _color
      ..emoji = _emoji;
    if (widget.person == null) widget.trip.people.add(p);
    TripScope.read(context).touch(widget.trip);
    Navigator.pop(context);
  }

  Future<void> _delete() async {
    final trip = widget.trip, p = widget.person!;
    final used = trip.expenses.any((e) => e.paidBy == p.id || e.shares.containsKey(p.id)) ||
        trip.payments.any((x) => x.from == p.id || x.to == p.id);
    if (used) {
      toast(context, '${p.name} is part of some expenses. Remove them from those first.');
      return;
    }
    trip.people.remove(p);
    TripScope.read(context).touch(trip);
    Navigator.pop(context);
  }
}

// ---------------------------------------------------------------------------
// Settle-up payment
// ---------------------------------------------------------------------------

/// Records [from] paying [to]; returns true if saved.
Future<bool> recordPayment(BuildContext context, Trip trip, {String? from, String? to, double amount = 0}) async {
  final r = await showSheet<bool>(context, (_) => _PaymentEditor(trip: trip, from: from, to: to, amount: amount));
  return r ?? false;
}

class _PaymentEditor extends StatefulWidget {
  const _PaymentEditor({required this.trip, this.from, this.to, required this.amount});
  final Trip trip;
  final String? from, to;
  final double amount;

  @override
  State<_PaymentEditor> createState() => _PaymentEditorState();
}

class _PaymentEditorState extends State<_PaymentEditor> {
  final _form = GlobalKey<FormState>();
  late final _amountCtl = _amount(widget.amount);
  late String _from = widget.from ?? widget.trip.people.first.id;
  late String _to = widget.to ?? widget.trip.people.last.id;

  @override
  Widget build(BuildContext context) {
    final trip = widget.trip;
    Widget picker(String value, ValueChanged<String> onChanged, String label) => DropdownButtonFormField<String>(
          initialValue: value,
          decoration: InputDecoration(labelText: label),
          items: [
            for (final p in trip.people)
              DropdownMenuItem(value: p.id, child: Row(children: [PersonAvatar(person: p, size: 24), const SizedBox(width: 8), Text(p.name)])),
          ],
          onChanged: (v) => setState(() => onChanged(v!)),
        );
    return EditorSheet(
      formKey: _form,
      title: 'Record a payment',
      saveLabel: 'Mark as paid',
      onSave: () {
        if (!_form.currentState!.validate()) return;
        final amt = parseAmount(_amountCtl.text) ?? 0;
        if (amt <= 0 || _from == _to) {
          toast(context, _from == _to ? 'Pick two different people' : 'Enter an amount');
          return;
        }
        trip.payments.add(Payment(from: _from, to: _to, amount: amt));
        TripScope.read(context).touch(trip);
        Navigator.pop(context, true);
      },
      children: [
        picker(_from, (v) => _from = v, 'Who paid'),
        picker(_to, (v) => _to = v, 'Paid to'),
        AmountField(controller: _amountCtl, label: 'Amount', currency: trip.currency),
      ],
    );
  }
}
