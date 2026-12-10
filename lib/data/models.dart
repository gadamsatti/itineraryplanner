// Plain data classes for a trip and everything inside it.
//
// Every class round-trips through JSON (toJson / fromJson) so a trip can be
// saved on the device, duplicated, exported and imported without a network.

import 'dart:math';

final _rand = Random();

/// Short, collision-resistant local id (time + randomness). No network needed.
String newId() =>
    '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}'
    '${_rand.nextInt(0x7fffffff).toRadixString(36)}';

DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

String _date(DateTime d) => d.toIso8601String();
DateTime _parseDate(Object? v, [DateTime? fallback]) =>
    v is String ? (DateTime.tryParse(v) ?? fallback ?? DateTime.now()) : (fallback ?? DateTime.now());
DateTime? _parseDateOrNull(Object? v) => v is String ? DateTime.tryParse(v) : null;
double _num(Object? v) => v is num ? v.toDouble() : 0;
String _str(Object? v) => v is String ? v : '';
List<Map<String, dynamic>> _list(Object? v) =>
    v is List ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList() : [];

T _enum<T extends Enum>(List<T> values, Object? name, T fallback) =>
    values.firstWhere((e) => e.name == name, orElse: () => fallback);

// ---------------------------------------------------------------------------
// Attachments: bills, photos and videos, stored as files on the device
// ---------------------------------------------------------------------------

enum AttachmentKind { photo, video, file }

class Attachment {
  Attachment({String? id, required this.kind, required this.fileName, this.name = '', DateTime? addedAt, this.caption = ''})
      : id = id ?? newId(),
        addedAt = addedAt ?? DateTime.now();

  final String id;
  final AttachmentKind kind;

  /// File name inside the trip's media folder (see MediaStore).
  final String fileName;

  /// Original name, shown for bills and documents.
  String name;
  String caption;
  final DateTime addedAt;

  bool get isVisual => kind != AttachmentKind.file;

  Map<String, dynamic> toJson() =>
      {'id': id, 'kind': kind.name, 'file': fileName, 'name': name, 'caption': caption, 'added': _date(addedAt)};

  factory Attachment.fromJson(Map<String, dynamic> j) => Attachment(
        id: j['id'] as String?,
        kind: _enum(AttachmentKind.values, j['kind'], AttachmentKind.file),
        fileName: _str(j['file']),
        name: _str(j['name']),
        caption: _str(j['caption']),
        addedAt: _parseDateOrNull(j['added']),
      );
}

List<Attachment> _attachments(Object? v) => _list(v).map(Attachment.fromJson).where((a) => a.fileName.isNotEmpty).toList();

// ---------------------------------------------------------------------------
// People
// ---------------------------------------------------------------------------

class Person {
  Person({String? id, required this.name, required this.color, this.emoji = ''})
      : id = id ?? newId();

  final String id;
  String name;
  int color; // ARGB
  String emoji;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.take(2).toUpperCase();
    return (parts.first.take(1) + parts.last.take(1)).toUpperCase();
  }

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'color': color, 'emoji': emoji};

  factory Person.fromJson(Map<String, dynamic> j) => Person(
        id: _str(j['id']).isEmpty ? null : j['id'] as String,
        name: _str(j['name']),
        color: (j['color'] as num?)?.toInt() ?? 0xFF6750A4,
        emoji: _str(j['emoji']),
      );
}

extension on String {
  String take(int n) => length <= n ? this : substring(0, n);
}

// ---------------------------------------------------------------------------
// Plan: activities on a day
// ---------------------------------------------------------------------------

enum ActivityKind { sight, food, activity, transport, shopping, rest, note }

class Activity {
  Activity({
    String? id,
    required this.title,
    required DateTime day,
    this.kind = ActivityKind.sight,
    this.startMinutes,
    this.endMinutes,
    this.place = '',
    this.address = '',
    this.notes = '',
    this.estCost = 0,
    this.done = false,
  })  : id = id ?? newId(),
        day = dayOf(day);

  final String id;
  String title;
  DateTime day;
  ActivityKind kind;
  int? startMinutes; // minutes after midnight
  int? endMinutes;
  String place;
  String address;
  String notes;
  List<Attachment> attachments = [];

  /// Whether [estCost] is per person (multiplied by the trip's people) or
  /// the total for the group.
  bool perPerson = true;

  /// The estimate for the whole group.
  double groupCost(int people) => perPerson ? estCost * (people < 1 ? 1 : people) : estCost;
  double estCost;
  bool done;


  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'day': _date(day),
        'kind': kind.name,
        'start': startMinutes,
        'end': endMinutes,
        'place': place,
        'address': address,
        'notes': notes,
        'attachments': attachments.map((e) => e.toJson()).toList(),
        'estCost': estCost,
        'perPerson': perPerson,
        'done': done,
      };

  factory Activity.fromJson(Map<String, dynamic> j) => Activity(
        id: j['id'] as String?,
        title: _str(j['title']),
        day: _parseDate(j['day']),
        kind: _enum(ActivityKind.values, j['kind'], ActivityKind.sight),
        startMinutes: (j['start'] as num?)?.toInt(),
        endMinutes: (j['end'] as num?)?.toInt(),
        place: _str(j['place']),
        address: _str(j['address']),
        notes: _str(j['notes']),
        estCost: _num(j['estCost']),
        done: j['done'] == true,
      )
        ..attachments = _attachments(j['attachments'])
        ..perPerson = j['perPerson'] is bool ? j['perPerson'] as bool : true;
}

// ---------------------------------------------------------------------------
// Bookings
// ---------------------------------------------------------------------------

class Hotel {
  Hotel({
    String? id,
    required this.name,
    required this.checkIn,
    required this.checkOut,
    this.address = '',
    this.confirmation = '',
    this.phone = '',
    this.estCost = 0,
    this.notes = '',
  }) : id = id ?? newId();

  final String id;
  String name;
  DateTime checkIn;
  DateTime checkOut;
  String address;
  String confirmation;
  String phone;
  double estCost;
  String notes;
  List<Attachment> attachments = [];

  /// Whether [estCost] is per person (multiplied by the trip's people) or
  /// the total for the group.
  bool perPerson = false;

  /// The estimate for the whole group.
  double groupCost(int people) => perPerson ? estCost * (people < 1 ? 1 : people) : estCost;

  int get nights => max(0, dayOf(checkOut).difference(dayOf(checkIn)).inDays);

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'checkIn': _date(checkIn),
        'checkOut': _date(checkOut),
        'address': address,
        'confirmation': confirmation,
        'phone': phone,
        'estCost': estCost,
        'perPerson': perPerson,
        'notes': notes,
        'attachments': attachments.map((e) => e.toJson()).toList(),
      };

  factory Hotel.fromJson(Map<String, dynamic> j) => Hotel(
        id: j['id'] as String?,
        name: _str(j['name']),
        checkIn: _parseDate(j['checkIn']),
        checkOut: _parseDate(j['checkOut']),
        address: _str(j['address']),
        confirmation: _str(j['confirmation']),
        phone: _str(j['phone']),
        estCost: _num(j['estCost']),
        notes: _str(j['notes']),
      )
        ..attachments = _attachments(j['attachments'])
        ..perPerson = j['perPerson'] is bool ? j['perPerson'] as bool : false;
}

enum TicketKind { flight, train, bus, ferry, car, event, other }

class Ticket {
  Ticket({
    String? id,
    required this.kind,
    required this.title,
    required this.depart,
    this.arrive,
    this.from = '',
    this.to = '',
    this.seat = '',
    this.reference = '',
    this.estCost = 0,
    this.notes = '',
  }) : id = id ?? newId();

  final String id;
  TicketKind kind;
  String title; // e.g. "AI 302" or "Louvre entry"
  DateTime depart;
  DateTime? arrive;
  String from;
  String to;
  String seat;
  String reference; // PNR / booking code
  double estCost;
  String notes;
  List<Attachment> attachments = [];

  /// Whether [estCost] is per person (multiplied by the trip's people) or
  /// the total for the group.
  bool perPerson = true;

  /// The estimate for the whole group.
  double groupCost(int people) => perPerson ? estCost * (people < 1 ? 1 : people) : estCost;

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind.name,
        'title': title,
        'depart': _date(depart),
        'arrive': arrive == null ? null : _date(arrive!),
        'from': from,
        'to': to,
        'seat': seat,
        'reference': reference,
        'estCost': estCost,
        'perPerson': perPerson,
        'notes': notes,
        'attachments': attachments.map((e) => e.toJson()).toList(),
      };

  factory Ticket.fromJson(Map<String, dynamic> j) => Ticket(
        id: j['id'] as String?,
        kind: _enum(TicketKind.values, j['kind'], TicketKind.other),
        title: _str(j['title']),
        depart: _parseDate(j['depart']),
        arrive: _parseDateOrNull(j['arrive']),
        from: _str(j['from']),
        to: _str(j['to']),
        seat: _str(j['seat']),
        reference: _str(j['reference']),
        estCost: _num(j['estCost']),
        notes: _str(j['notes']),
      )
        ..attachments = _attachments(j['attachments'])
        ..perPerson = j['perPerson'] is bool ? j['perPerson'] as bool : true;
}

// ---------------------------------------------------------------------------
// Money
// ---------------------------------------------------------------------------

enum Category { stay, transport, food, activities, shopping, other }

class Expense {
  Expense({
    String? id,
    required this.title,
    required this.amount,
    required this.paidBy,
    required this.shares,
    required this.date,
    this.category = Category.other,
    this.exactSplit = false,
    this.notes = '',
  }) : id = id ?? newId();

  final String id;
  String title;
  double amount;
  Category category;
  String paidBy; // person id ('' when the trip has no people)
  DateTime date;

  /// personId -> weight (when [exactSplit] is false) or exact amount owed.
  Map<String, double> shares;
  bool exactSplit;
  String notes;
  List<Attachment> attachments = [];

  /// How much each person owes for this expense.
  Map<String, double> owedBy() {
    if (shares.isEmpty) return {};
    if (exactSplit) return Map.of(shares);
    final total = shares.values.fold<double>(0, (a, b) => a + b);
    if (total <= 0) return {};
    return shares.map((k, w) => MapEntry(k, amount * w / total));
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'amount': amount,
        'category': category.name,
        'paidBy': paidBy,
        'date': _date(date),
        'shares': shares,
        'exact': exactSplit,
        'notes': notes,
        'attachments': attachments.map((e) => e.toJson()).toList(),
      };

  factory Expense.fromJson(Map<String, dynamic> j) => Expense(
        id: j['id'] as String?,
        title: _str(j['title']),
        amount: _num(j['amount']),
        category: _enum(Category.values, j['category'], Category.other),
        paidBy: _str(j['paidBy']),
        date: _parseDate(j['date']),
        shares: (j['shares'] is Map)
            ? (j['shares'] as Map).map((k, v) => MapEntry(k.toString(), _num(v)))
            : {},
        exactSplit: j['exact'] == true,
        notes: _str(j['notes']),
      )..attachments = _attachments(j['attachments']);
}

/// Money handed from one person to another to settle up.
class Payment {
  Payment({String? id, required this.from, required this.to, required this.amount, DateTime? date})
      : id = id ?? newId(),
        date = date ?? DateTime.now();

  final String id;
  String from;
  String to;
  double amount;
  DateTime date;

  Map<String, dynamic> toJson() =>
      {'id': id, 'from': from, 'to': to, 'amount': amount, 'date': _date(date)};

  factory Payment.fromJson(Map<String, dynamic> j) => Payment(
        id: j['id'] as String?,
        from: _str(j['from']),
        to: _str(j['to']),
        amount: _num(j['amount']),
        date: _parseDate(j['date']),
      );
}

class ChecklistItem {
  ChecklistItem({String? id, required this.text, this.done = false}) : id = id ?? newId();

  final String id;
  String text;
  bool done;

  Map<String, dynamic> toJson() => {'id': id, 'text': text, 'done': done};

  factory ChecklistItem.fromJson(Map<String, dynamic> j) =>
      ChecklistItem(id: j['id'] as String?, text: _str(j['text']), done: j['done'] == true);
}

// ---------------------------------------------------------------------------
// Trip
// ---------------------------------------------------------------------------

class Trip {
  Trip({
    String? id,
    required this.name,
    required DateTime startDate,
    required DateTime endDate,
    this.destination = '',
    this.emoji = '✈️',
    this.color = 0xFF3D5AFE,
    this.currency = '₹',
    this.notes = '',
    List<Person>? people,
    List<Activity>? activities,
    List<Hotel>? hotels,
    List<Ticket>? tickets,
    List<Expense>? expenses,
    List<Payment>? payments,
    Map<Category, double>? budget,
    List<ChecklistItem>? checklist,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : id = id ?? newId(),
        startDate = dayOf(startDate),
        endDate = dayOf(endDate.isBefore(startDate) ? startDate : endDate),
        people = people ?? [],
        activities = activities ?? [],
        hotels = hotels ?? [],
        tickets = tickets ?? [],
        expenses = expenses ?? [],
        payments = payments ?? [],
        budget = budget ?? {},
        checklist = checklist ?? [],
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  final String id;
  String name;
  String destination;
  String emoji;
  int color;
  String currency;
  String notes;
  DateTime startDate;
  DateTime endDate;
  final List<Person> people;
  final List<Activity> activities;
  final List<Hotel> hotels;
  final List<Ticket> tickets;
  final List<Expense> expenses;
  final List<Payment> payments;
  final Map<Category, double> budget;
  final List<ChecklistItem> checklist;

  /// Photos and videos added straight to the trip's memories.
  List<Attachment> memories = [];

  /// Default for new plans and tickets: costs per person (true) or for the
  /// whole group.
  bool costsPerPerson = true;
  final DateTime createdAt;
  DateTime updatedAt;

  int get dayCount => endDate.difference(startDate).inDays + 1;

  List<DateTime> get days =>
      List.generate(dayCount, (i) => DateTime(startDate.year, startDate.month, startDate.day + i));

  Person? person(String id) {
    for (final p in people) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Activities of one day, ordered by start time (untimed ones last, stable).
  List<Activity> activitiesOn(DateTime day) {
    final d = dayOf(day);
    final list = activities.where((a) => a.day == d).toList();
    final index = {for (var i = 0; i < activities.length; i++) activities[i].id: i};
    list.sort((a, b) {
      final sa = a.startMinutes ?? 24 * 60 + 1, sb = b.startMinutes ?? 24 * 60 + 1;
      if (sa != sb) return sa.compareTo(sb);
      return index[a.id]!.compareTo(index[b.id]!);
    });
    return list;
  }

  /// Sets the trip's dates; activities outside the new range move with it.
  void setDates(DateTime start, DateTime end) {
    final shift = dayOf(start).difference(startDate).inDays;
    startDate = dayOf(start);
    endDate = dayOf(end.isBefore(start) ? start : end);
    if (shift != 0) {
      for (final a in activities) {
        a.day = DateTime(a.day.year, a.day.month, a.day.day + shift);
      }
    }
    for (final a in activities) {
      if (a.day.isBefore(startDate)) a.day = startDate;
      if (a.day.isAfter(endDate)) a.day = endDate;
    }
  }

  Map<String, dynamic> toJson() => {
        'format': 'itinerary_planner.trip',
        'version': 1,
        'id': id,
        'name': name,
        'destination': destination,
        'emoji': emoji,
        'color': color,
        'currency': currency,
        'notes': notes,
        'startDate': _date(startDate),
        'endDate': _date(endDate),
        'people': people.map((e) => e.toJson()).toList(),
        'activities': activities.map((e) => e.toJson()).toList(),
        'hotels': hotels.map((e) => e.toJson()).toList(),
        'tickets': tickets.map((e) => e.toJson()).toList(),
        'expenses': expenses.map((e) => e.toJson()).toList(),
        'payments': payments.map((e) => e.toJson()).toList(),
        'budget': budget.map((k, v) => MapEntry(k.name, v)),
        'checklist': checklist.map((e) => e.toJson()).toList(),
        'memories': memories.map((e) => e.toJson()).toList(),
        'costsPerPerson': costsPerPerson,
        'createdAt': _date(createdAt),
        'updatedAt': _date(updatedAt),
      };

  factory Trip.fromJson(Map<String, dynamic> j) {
    final start = _parseDate(j['startDate']);
    return Trip(
      id: j['id'] as String?,
      name: _str(j['name']).isEmpty ? 'Untitled trip' : _str(j['name']),
      destination: _str(j['destination']),
      emoji: _str(j['emoji']).isEmpty ? '✈️' : _str(j['emoji']),
      color: (j['color'] as num?)?.toInt() ?? 0xFF3D5AFE,
      currency: _str(j['currency']).isEmpty ? '₹' : _str(j['currency']),
      notes: _str(j['notes']),
      startDate: start,
      endDate: _parseDate(j['endDate'], start),
      people: _list(j['people']).map(Person.fromJson).toList(),
      activities: _list(j['activities']).map(Activity.fromJson).toList(),
      hotels: _list(j['hotels']).map(Hotel.fromJson).toList(),
      tickets: _list(j['tickets']).map(Ticket.fromJson).toList(),
      expenses: _list(j['expenses']).map(Expense.fromJson).toList(),
      payments: _list(j['payments']).map(Payment.fromJson).toList(),
      budget: (j['budget'] is Map)
          ? {
              for (final e in (j['budget'] as Map).entries)
                if (Category.values.any((c) => c.name == e.key))
                  _enum(Category.values, e.key, Category.other): _num(e.value),
            }
          : {},
      checklist: _list(j['checklist']).map(ChecklistItem.fromJson).toList(),
      createdAt: _parseDateOrNull(j['createdAt']),
      updatedAt: _parseDateOrNull(j['updatedAt']),
    )
      ..memories = _attachments(j['memories'])
      ..costsPerPerson = j['costsPerPerson'] is bool ? j['costsPerPerson'] as bool : true;
  }

  /// Every photo, video and bill in the trip, with where it came from.
  List<(Attachment, String)> get allAttachments => [
        for (final m in memories) (m, 'Memories'),
        for (final a in activities)
          for (final x in a.attachments) (x, a.title),
        for (final h in hotels)
          for (final x in h.attachments) (x, h.name),
        for (final t in tickets)
          for (final x in t.attachments) (x, t.title),
        for (final e in expenses)
          for (final x in e.attachments) (x, e.title),
      ];

  /// A deep copy. With [freshId] the copy gets new ids (used by "Duplicate").
  Trip copy({bool freshId = false}) {
    final j = toJson();
    if (freshId) {
      j['id'] = newId();
      j['createdAt'] = _date(DateTime.now());
    }
    return Trip.fromJson(j);
  }
}
