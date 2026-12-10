// A ready-made trip so a new user can explore every feature at once.

import 'models.dart';

Trip sampleTrip([DateTime? now]) {
  final start = dayOf(now ?? DateTime.now()).add(const Duration(days: 14));
  DateTime d(int day, [int h = 0, int m = 0]) => DateTime(start.year, start.month, start.day + day, h, m);

  final you = Person(name: 'You', color: 0xFF42A5F5, emoji: '😎');
  final priya = Person(name: 'Priya', color: 0xFFEC407A);
  final rahul = Person(name: 'Rahul', color: 0xFF66BB6A);
  final meera = Person(name: 'Meera', color: 0xFFFFA726);
  final all = [you, priya, rahul, meera];
  Map<String, double> everyone() => {for (final p in all) p.id: 1};

  return Trip(
    name: 'Goa Getaway',
    destination: 'Goa, India',
    emoji: '🏖️',
    color: 0xFF00BFA5,
    currency: '₹',
    startDate: start,
    endDate: d(3),
    notes: 'Carry swimwear and sunscreen. Rent scooters near the hotel.',
    people: all,
    hotels: [
      Hotel(
        name: 'Seaside Palms Resort',
        address: 'Candolim, North Goa',
        checkIn: d(0, 14),
        checkOut: d(3, 11),
        confirmation: 'SPR-48213',
        phone: '+91 832 000 0000',
        estCost: 1500,
        notes: 'Two rooms, breakfast included',
      ),
    ],
    tickets: [
      Ticket(
        kind: TicketKind.flight,
        title: '6E 5341',
        from: 'BLR',
        to: 'GOI',
        depart: d(0, 7, 10),
        arrive: d(0, 8, 25),
        seat: '14A–14D',
        reference: 'XK7P2Q',
        estCost: 4500,
      ),
      Ticket(
        kind: TicketKind.flight,
        title: '6E 5342',
        from: 'GOI',
        to: 'BLR',
        depart: d(3, 18, 40),
        arrive: d(3, 19, 55),
        reference: 'XK7P2Q',
        estCost: 4500,
      ),
    ],
    activities: [
      Activity(title: 'Lunch at a beach shack', day: d(0), kind: ActivityKind.food, startMinutes: 13 * 60, endMinutes: 14 * 60, place: 'Calangute Beach', estCost: 600),
      Activity(title: 'Sunset at Fort Aguada', day: d(0), kind: ActivityKind.sight, startMinutes: 17 * 60, endMinutes: 18 * 60 + 30, place: 'Fort Aguada'),
      Activity(title: 'Night market', day: d(0), kind: ActivityKind.shopping, startMinutes: 20 * 60, place: 'Baga', estCost: 750),
      Activity(title: 'Old Goa churches', day: d(1), kind: ActivityKind.sight, startMinutes: 9 * 60 + 30, endMinutes: 11 * 60 + 30, place: 'Basilica of Bom Jesus'),
      Activity(title: 'Walk the Latin Quarter', day: d(1), kind: ActivityKind.sight, startMinutes: 12 * 60, endMinutes: 14 * 60, place: 'Fontainhas, Panaji'),
      Activity(title: 'Goan thali lunch', day: d(1), kind: ActivityKind.food, startMinutes: 14 * 60, place: 'Panaji', estCost: 400),
      Activity(title: 'Mandovi river cruise', day: d(1), kind: ActivityKind.activity, startMinutes: 18 * 60, endMinutes: 19 * 60, place: 'Panaji jetty', estCost: 500),
      Activity(title: 'Dudhsagar Falls trip', day: d(2), kind: ActivityKind.activity, startMinutes: 7 * 60, endMinutes: 15 * 60, place: 'Dudhsagar Falls', estCost: 1500, notes: 'Jeep safari from Collem. Carry cash.'),
      Activity(title: 'Spa evening', day: d(2), kind: ActivityKind.rest, startMinutes: 18 * 60, place: 'Resort'),
      Activity(title: 'Anjuna flea market', day: d(3), kind: ActivityKind.shopping, startMinutes: 9 * 60, endMinutes: 11 * 60, place: 'Anjuna', estCost: 1000),
      Activity(title: 'Chapora Fort views', day: d(3), kind: ActivityKind.sight, startMinutes: 12 * 60, place: 'Chapora Fort'),
    ],
    budget: {Category.food: 10000, Category.shopping: 6000},
    expenses: [
      Expense(title: 'Flights (both ways)', amount: 35200, category: Category.transport, paidBy: you.id, shares: everyone(), date: d(-20)),
      Expense(title: 'Resort advance', amount: 12000, category: Category.stay, paidBy: priya.id, shares: everyone(), date: d(-10)),
      Expense(title: 'Beach shack lunch', amount: 2650, category: Category.food, paidBy: rahul.id, shares: everyone(), date: d(0)),
      Expense(title: 'Scooter rental', amount: 1800, category: Category.transport, paidBy: meera.id, shares: {you.id: 1, meera.id: 1}, date: d(0)),
    ],
    checklist: [
      ChecklistItem(text: 'ID cards', done: true),
      ChecklistItem(text: 'Swimwear'),
      ChecklistItem(text: 'Sunscreen'),
      ChecklistItem(text: 'Power bank'),
      ChecklistItem(text: 'Cash for Dudhsagar jeep'),
    ],
  );
}
