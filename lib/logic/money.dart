// Money maths for a trip: balances, settle-up transfers, planned vs actual.

import 'dart:math';

import '../data/models.dart';

const _cent = 0.005;

/// One person's standing across all expenses and payments.
class Balance {
  Balance(this.personId);
  final String personId;
  double paid = 0; // what they paid for the group
  double share = 0; // what their own part of the expenses came to
  double sent = 0; // settle-up payments they made
  double received = 0; // settle-up payments they got

  /// Positive: the group owes them. Negative: they owe the group.
  double get net => paid - share + sent - received;
}

/// A suggested transfer to settle up.
class Transfer {
  const Transfer(this.from, this.to, this.amount);
  final String from;
  final String to;
  final double amount;

  @override
  String toString() => '$from -> $to: ${amount.toStringAsFixed(2)}';
}

Map<String, Balance> balances(Trip trip) {
  final map = {for (final p in trip.people) p.id: Balance(p.id)};
  Balance of(String id) => map.putIfAbsent(id, () => Balance(id));

  for (final e in trip.expenses) {
    if (e.paidBy.isNotEmpty) of(e.paidBy).paid += e.amount;
    e.owedBy().forEach((id, amount) => of(id).share += amount);
  }
  for (final p in trip.payments) {
    of(p.from).sent += p.amount;
    of(p.to).received += p.amount;
  }
  return map;
}

/// The fewest transfers (greedy: biggest debtor pays biggest creditor) that
/// bring every balance to zero.
List<Transfer> settleUp(Trip trip) => settleNets({
      for (final b in balances(trip).values) b.personId: b.net,
    });

List<Transfer> settleNets(Map<String, double> nets) {
  final creditors = <MapEntry<String, double>>[];
  final debtors = <MapEntry<String, double>>[];
  nets.forEach((id, net) {
    if (net > _cent) creditors.add(MapEntry(id, net));
    if (net < -_cent) debtors.add(MapEntry(id, -net));
  });
  creditors.sort((a, b) => b.value.compareTo(a.value));
  debtors.sort((a, b) => b.value.compareTo(a.value));

  final out = <Transfer>[];
  var i = 0, j = 0;
  final cr = creditors.map((e) => e.value).toList();
  final db = debtors.map((e) => e.value).toList();
  while (i < debtors.length && j < creditors.length) {
    final amount = min(db[i], cr[j]);
    if (amount > _cent) {
      out.add(Transfer(debtors[i].key, creditors[j].key, (amount * 100).round() / 100));
    }
    db[i] -= amount;
    cr[j] -= amount;
    if (db[i] <= _cent) i++;
    if (cr[j] <= _cent) j++;
  }
  return out;
}

/// Planned vs actual for one category.
class CategoryBudget {
  const CategoryBudget(this.category, this.planned, this.actual, this.fromBookings);
  final Category category;

  /// The budget the user set, or the booking/plan estimates when none is set.
  final double planned;
  final double actual;

  /// Sum of estimated costs from hotels, tickets and activities, with
  /// per-person costs multiplied by the number of people.
  final double fromBookings;

  double get remaining => planned - actual;
  double get ratio => planned <= 0 ? (actual > 0 ? 1.0 : 0.0) : actual / planned;
}

Category categoryForActivity(ActivityKind k) => switch (k) {
      ActivityKind.food => Category.food,
      ActivityKind.transport => Category.transport,
      ActivityKind.shopping => Category.shopping,
      ActivityKind.rest || ActivityKind.note => Category.other,
      ActivityKind.sight || ActivityKind.activity => Category.activities,
    };

Category categoryForTicket(TicketKind k) =>
    k == TicketKind.event ? Category.activities : Category.transport;

Map<Category, double> estimatesByCategory(Trip trip) {
  final m = {for (final c in Category.values) c: 0.0};
  final n = trip.people.length;
  for (final h in trip.hotels) {
    m[Category.stay] = m[Category.stay]! + h.groupCost(n);
  }
  for (final t in trip.tickets) {
    final c = categoryForTicket(t.kind);
    m[c] = m[c]! + t.groupCost(n);
  }
  for (final a in trip.activities) {
    final c = categoryForActivity(a.kind);
    m[c] = m[c]! + a.groupCost(n);
  }
  return m;
}

List<CategoryBudget> budgetReport(Trip trip) {
  final est = estimatesByCategory(trip);
  final actual = {for (final c in Category.values) c: 0.0};
  for (final e in trip.expenses) {
    actual[e.category] = actual[e.category]! + e.amount;
  }
  return [
    for (final c in Category.values)
      CategoryBudget(c, trip.budget[c] ?? est[c]!, actual[c]!, est[c]!),
  ];
}

double totalPlanned(Trip trip) => budgetReport(trip).fold(0, (a, b) => a + b.planned);
double totalSpent(Trip trip) => trip.expenses.fold(0, (a, b) => a + b.amount);
