import 'package:flutter_test/flutter_test.dart';
import 'package:itinerary_planner/data/models.dart';
import 'package:itinerary_planner/data/sample.dart';
import 'package:itinerary_planner/data/store.dart';
import 'package:itinerary_planner/logic/money.dart';
import 'package:itinerary_planner/ui/format.dart';

Trip _trip() {
  final a = Person(id: 'a', name: 'Asha', color: 1);
  final b = Person(id: 'b', name: 'Ben', color: 2);
  final c = Person(id: 'c', name: 'Cy', color: 3);
  return Trip(name: 'T', startDate: DateTime(2026, 1, 1), endDate: DateTime(2026, 1, 3), people: [a, b, c]);
}

void main() {
  group('money', () {
    test('equal split: payer is owed by the others', () {
      final t = _trip()
        ..expenses.add(Expense(title: 'Dinner', amount: 300, paidBy: 'a', shares: {'a': 1, 'b': 1, 'c': 1}, date: DateTime(2026)));
      final bal = balances(t);
      expect(bal['a']!.net, closeTo(200, 0.001));
      expect(bal['b']!.net, closeTo(-100, 0.001));
      final tr = settleUp(t);
      expect(tr.length, 2);
      expect(tr.every((x) => x.to == 'a' && x.amount == 100), isTrue);
    });

    test('exact split and payments settle to zero', () {
      final t = _trip()
        ..expenses.add(Expense(title: 'Cab', amount: 100, paidBy: 'b', shares: {'a': 70, 'c': 30}, exactSplit: true, date: DateTime(2026)));
      expect(settleUp(t).map((x) => x.toString()), containsAll(['a -> b: 70.00', 'c -> b: 30.00']));
      t.payments.addAll([Payment(from: 'a', to: 'b', amount: 70), Payment(from: 'c', to: 'b', amount: 30)]);
      expect(settleUp(t), isEmpty);
    });

    test('fewest transfers for chained debts', () {
      final tr = settleNets({'a': 50, 'b': -20, 'c': -30});
      expect(tr.length, 2);
      expect(tr.fold<double>(0, (s, x) => s + x.amount), 50);
    });

    test('per-person costs grow with the group', () {
      final t = _trip()
        ..activities.add(Activity(title: 'Tour', day: DateTime(2026, 1, 1), estCost: 100))
        ..hotels.add(Hotel(name: 'H', checkIn: DateTime(2026, 1, 1), checkOut: DateTime(2026, 1, 2), estCost: 300));
      var est = estimatesByCategory(t);
      expect(est[Category.activities], 300); // 3 people x 100
      expect(est[Category.stay], 300); // hotels default to a total
      t.people.add(Person(name: 'Dee', color: 4));
      est = estimatesByCategory(t);
      expect(est[Category.activities], 400);
      t.activities.single.perPerson = false;
      expect(estimatesByCategory(t)[Category.activities], 100);
    });

    test('attachments and memories round trip', () {
      final t = _trip()..memories.add(Attachment(kind: AttachmentKind.photo, fileName: 'a.jpg'));
      t.activities.add(Activity(title: 'x', day: DateTime(2026, 1, 1))..attachments.add(Attachment(kind: AttachmentKind.file, fileName: 'bill.pdf', name: 'bill.pdf')));
      final back = Trip.fromJson(t.toJson());
      expect(back.memories.single.kind, AttachmentKind.photo);
      expect(back.activities.single.attachments.single.name, 'bill.pdf');
      expect(back.allAttachments.length, 2);
    });

    test('budget uses estimates until a budget is set', () {
      final t = _trip()
        ..hotels.add(Hotel(name: 'H', checkIn: DateTime(2026, 1, 1), checkOut: DateTime(2026, 1, 3), estCost: 500))
        ..expenses.add(Expense(title: 'Hotel', amount: 600, paidBy: 'a', shares: {'a': 1}, category: Category.stay, date: DateTime(2026)));
      var stay = budgetReport(t).firstWhere((b) => b.category == Category.stay);
      expect(stay.planned, 500);
      expect(stay.actual, 600);
      expect(stay.remaining, -100);
      t.budget[Category.stay] = 1000;
      stay = budgetReport(t).firstWhere((b) => b.category == Category.stay);
      expect(stay.planned, 1000);
    });
  });

  group('trip data', () {
    test('sample trip survives a JSON round trip', () {
      final t = sampleTrip(DateTime(2026, 3, 1));
      final back = Trip.fromJson(t.toJson());
      expect(back.toJson(), t.toJson());
      expect(back.activities.length, t.activities.length);
      expect(settleUp(back).length, settleUp(t).length);
    });

    test('moving trip dates shifts the plan with it', () {
      final t = _trip()..activities.add(Activity(title: 'x', day: DateTime(2026, 1, 2)));
      t.setDates(DateTime(2026, 2, 1), DateTime(2026, 2, 3));
      expect(t.activities.single.day, DateTime(2026, 2, 2));
    });

    test('store saves, loads, duplicates and replaces', () async {
      final storage = MemoryStorage();
      final store = TripStore(storage);
      final t = sampleTrip();
      store.add(t);
      final copy = store.duplicate(t);
      expect(copy.id, isNot(t.id));
      await store.flush();

      final again = TripStore(storage);
      await again.load();
      expect(again.trips.length, 2);

      final other = Trip(name: 'Other', startDate: DateTime(2026, 5, 1), endDate: DateTime(2026, 5, 2));
      final parsed = TripStore.parseTrip(TripStore.exportTrip(other));
      again.replace(again.byId(t.id)!, parsed);
      expect(again.byId(t.id)!.name, 'Other');
      expect(again.trips.length, 2);
    });

    test('import rejects text that is not a trip', () {
      expect(() => TripStore.parseTrip('hello'), throwsFormatException);
      expect(() => TripStore.parseTrip('{"a":1}'), throwsFormatException);
    });
  });

  group('format', () {
    test('numbers and status', () {
      expect(fmtNumber(1234567.5), '1,234,567.50');
      expect(fmtNumber(1000), '1,000');
      final t = Trip(name: 'x', startDate: DateTime(2026, 1, 10), endDate: DateTime(2026, 1, 12));
      expect(tripStatus(t, DateTime(2026, 1, 8)), 'Starts in 2 days');
      expect(tripStatus(t, DateTime(2026, 1, 11)), 'Day 2 of 3');
      expect(tripStatus(t, DateTime(2026, 1, 13)), 'Ended yesterday');
    });
  });
}
