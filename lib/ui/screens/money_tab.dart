import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../../logic/money.dart';
import '../editors.dart';
import '../fields.dart';
import '../format.dart';
import '../media_ui.dart';
import '../meta.dart';
import '../widgets.dart';
import '../decor.dart';
import 'trip_screen.dart';
import 'people_screen.dart';

enum _View { expenses, budget, split }

class MoneyTab extends StatefulWidget {
  const MoneyTab({super.key, required this.trip});
  final Trip trip;

  @override
  State<MoneyTab> createState() => _MoneyTabState();
}

class _MoneyTabState extends State<MoneyTab> {
  _View _view = _View.expenses;

  @override
  Widget build(BuildContext context) {
    final trip = widget.trip;
    final spent = totalSpent(trip);
    final planned = totalPlanned(trip);

    return TabScroll(storageKey: 'money', slivers: [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
        sliver: SliverList.list(children: [
          Entrance(child: _TotalsCard(trip: trip, spent: spent, planned: planned)),
          const SizedBox(height: 14),
          PillSegments<_View>(
            values: _View.values,
            selected: _view,
            label: (v) => switch (v) {
              _View.expenses => 'Expenses',
              _View.budget => 'Budget',
              _View.split => 'Split',
            },
            icon: (v) => switch (v) {
              _View.expenses => Icons.receipt_long_rounded,
              _View.budget => Icons.savings_rounded,
              _View.split => Icons.groups_rounded,
            },
            onChanged: (v) => setState(() => _view = v),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            transitionBuilder: (c, a) => FadeTransition(
              opacity: a,
              child: SlideTransition(position: Tween(begin: const Offset(0.04, 0), end: Offset.zero).animate(a), child: c),
            ),
            layoutBuilder: (current, previous) => Stack(alignment: Alignment.topCenter, children: [...previous, ?current]),
            child: switch (_view) {
              _View.expenses => _ExpenseList(key: const ValueKey('e'), trip: trip),
              _View.budget => _BudgetView(key: const ValueKey('b'), trip: trip),
              _View.split => _SplitView(key: const ValueKey('s'), trip: trip),
            },
          ),
        ]),
      ),
    ]);
  }
}

class _TotalsCard extends StatelessWidget {
  const _TotalsCard({required this.trip, required this.spent, required this.planned});
  final Trip trip;
  final double spent, planned;

  @override
  Widget build(BuildContext context) {
    final color = Color(trip.color);
    final over = planned > 0 && spent > planned;
    final perHead = trip.people.isEmpty ? null : spent / trip.people.length;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(colors: [color, Color.lerp(color, Colors.black, 0.35)!]),
      ),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Spent so far', style: TextStyle(color: Colors.white70)),
            AnimatedNumber(
              value: spent,
              format: (v) => money(trip, v),
              style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900, letterSpacing: -0.5),
            ),
            const SizedBox(height: 4),
            Text(
              planned > 0
                  ? (over ? '${money(trip, spent - planned)} over the ${money(trip, planned)} plan' : '${money(trip, planned - spent)} left of ${money(trip, planned)}')
                  : 'Set a budget to compare planned vs actual',
              style: TextStyle(color: over ? const Color(0xFFFFCDD2) : Colors.white, fontWeight: FontWeight.w600),
            ),
            if (perHead != null)
              Text('≈ ${money(trip, perHead)} per person', style: const TextStyle(color: Colors.white70, fontSize: 12)),
            const SizedBox(height: 10),
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () async {
                await Clipboard.setData(ClipboardData(text: tripMoneySummary(trip)));
                if (context.mounted) toast(context, 'Summary copied. Paste it in your group chat.');
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(12)),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.ios_share_rounded, size: 15, color: Colors.white),
                  SizedBox(width: 6),
                  Text('Share summary', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12.5)),
                ]),
              ),
            ),
          ]),
        ),
        ProgressRing(
          value: planned <= 0 ? 0 : spent / planned,
          size: 76,
          stroke: 8,
          color: over ? const Color(0xFFFF8A80) : Colors.white,
          track: Colors.white24,
          child: Text(planned <= 0 ? '—' : '${(spent / planned * 100).round()}%',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
        ),
      ]),
    );
  }
}

// ---------------------------------------------------------------------------
// Expenses
// ---------------------------------------------------------------------------

class _ExpenseList extends StatelessWidget {
  const _ExpenseList({super.key, required this.trip});
  final Trip trip;

  @override
  Widget build(BuildContext context) {
    if (trip.expenses.isEmpty) {
      return const SizedBox(
        height: 320,
        child: EmptyState(emoji: '🧾', title: 'No expenses yet', message: 'Log what you spend and who paid. The app works out who owes whom.'),
      );
    }
    final sorted = List.of(trip.expenses)..sort((a, b) => b.date.compareTo(a.date));
    final byDay = <DateTime, List<Expense>>{};
    for (final e in sorted) {
      byDay.putIfAbsent(dayOf(e.date), () => []).add(e);
    }
    var i = 0;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final entry in byDay.entries) ...[
        SectionTitle(
          fmtDayLong(entry.key),
          trailing: Text(money(trip, entry.value.fold(0.0, (a, e) => a + e.amount)),
              style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontWeight: FontWeight.w700)),
        ),
        for (final e in entry.value)
          Entrance(
            key: ValueKey(e.id),
            index: i++,
            axis: Axis.horizontal,
            child: Padding(padding: const EdgeInsets.only(bottom: 8), child: _ExpenseRow(trip: trip, expense: e)),
          ),
      ],
    ]);
  }
}

class _ExpenseRow extends StatelessWidget {
  const _ExpenseRow({required this.trip, required this.expense});
  final Trip trip;
  final Expense expense;

  @override
  Widget build(BuildContext context) {
    final e = expense;
    final meta = categoryMeta(e.category);
    final payer = trip.person(e.paidBy);
    final scheme = Theme.of(context).colorScheme;
    final splitText = e.shares.isEmpty
        ? meta.label
        : e.shares.length == trip.people.length && !e.exactSplit
            ? 'Split with everyone'
            : 'Split: ${e.shares.keys.map((id) => trip.person(id)?.name ?? '?').join(', ')}';

    return Dismissible(
      key: ValueKey('dismiss-${e.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(color: Colors.redAccent, borderRadius: BorderRadius.circular(20)),
        child: const Icon(Icons.delete_rounded, color: Colors.white),
      ),
      onDismissed: (_) {
        final store = TripScope.read(context);
        final i = trip.expenses.indexOf(e);
        trip.expenses.remove(e);
        store.touch(trip);
        toast(context, 'Removed “${e.title}”', action: SnackBarAction(label: 'Undo', onPressed: () {
          trip.expenses.insert(i.clamp(0, trip.expenses.length), e);
          store.touch(trip);
        }));
      },
      child: Pressable(
        scale: 0.98,
        onTap: () => editExpense(context, trip, expense: e),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              IconBadge(icon: meta.icon, color: meta.color),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(e.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(splitText, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12)),
                ]),
              ),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Row(mainAxisSize: MainAxisSize.min, children: [
                  AttachmentBadge(attachments: e.attachments),
                  if (e.attachments.isNotEmpty) const SizedBox(width: 6),
                  Text(money(trip, e.amount), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                ]),
                if (payer != null)
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    Text('paid by ', style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11)),
                    PersonAvatar(person: payer, size: 18),
                  ]),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Budget: planned vs actual by category
// ---------------------------------------------------------------------------

class _BudgetView extends StatelessWidget {
  const _BudgetView({super.key, required this.trip});
  final Trip trip;

  @override
  Widget build(BuildContext context) {
    final report = budgetReport(trip);
    final scheme = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionTitle('Planned vs actual',
          trailing: Text('Tap to set a budget', style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12))),
      _CompareChart(trip: trip, report: report),
      const SizedBox(height: 12),
      for (final (i, b) in report.indexed)
        Entrance(
          index: i,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Pressable(
              scale: 0.98,
              onTap: () => _setBudget(context, b),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      IconBadge(icon: categoryMeta(b.category).icon, color: categoryMeta(b.category).color, size: 34),
                      const SizedBox(width: 10),
                      Expanded(child: Text(categoryMeta(b.category).label, style: const TextStyle(fontWeight: FontWeight.w800))),
                      Text('${money(trip, b.actual)} / ${money(trip, b.planned)}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    ]),
                    const SizedBox(height: 10),
                    AnimatedBar(value: b.ratio, color: categoryMeta(b.category).color),
                    const SizedBox(height: 6),
                    Text(
                      [
                        if (b.planned > 0)
                          b.remaining >= 0 ? '${money(trip, b.remaining)} left' : '${money(trip, -b.remaining)} over budget',
                        if (trip.budget[b.category] == null && b.fromBookings > 0) 'planned from bookings & plan',
                        if (trip.budget[b.category] != null && b.fromBookings > 0) 'bookings estimate ${money(trip, b.fromBookings)}',
                        if (b.planned == 0 && b.actual == 0) 'Nothing planned',
                      ].join(' · '),
                      style: TextStyle(
                        fontSize: 12,
                        color: b.remaining < 0 && b.planned > 0 ? Colors.redAccent : scheme.onSurfaceVariant,
                      ),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ),
    ]);
  }

  Future<void> _setBudget(BuildContext context, CategoryBudget b) async {
    final ctl = TextEditingController(text: trip.budget[b.category] == null ? '' : fmtNumber(trip.budget[b.category]!).replaceAll(',', ''));
    final meta = categoryMeta(b.category);
    final r = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        icon: Icon(meta.icon, color: meta.color),
        title: Text('${meta.label} budget'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          AmountField(controller: ctl, label: 'Planned amount', currency: trip.currency, autofocus: true),
          if (b.fromBookings > 0)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('Your bookings and plan estimate ${money(trip, b.fromBookings)}. Leave empty to use that.'),
            ),
        ]),
        actions: [
          if (trip.budget[b.category] != null) TextButton(onPressed: () => Navigator.pop(c, ''), child: const Text('Use estimate')),
          FilledButton(onPressed: () => Navigator.pop(c, ctl.text), child: const Text('Save')),
        ],
      ),
    );
    if (r == null || !context.mounted) return;
    final v = parseAmount(r);
    if (r.trim().isEmpty || v == null) {
      trip.budget.remove(b.category);
    } else {
      trip.budget[b.category] = v;
    }
    TripScope.read(context).touch(trip);
  }
}

/// Side-by-side planned/actual bars for each category.
class _CompareChart extends StatelessWidget {
  const _CompareChart({required this.trip, required this.report});
  final Trip trip;
  final List<CategoryBudget> report;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final maxV = report.fold<double>(1, (m, b) => [m, b.planned, b.actual].reduce((a, c) => a > c ? a : c));
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
        child: Column(children: [
          SizedBox(
            height: 150,
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (final b in report)
                Expanded(
                  child: Tooltip(
                    message: '${categoryMeta(b.category).label}: ${money(trip, b.actual)} of ${money(trip, b.planned)}',
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                      _Bar(fraction: b.planned / maxV, color: categoryMeta(b.category).color.withValues(alpha: 0.3)),
                      const SizedBox(width: 3),
                      _Bar(
                        fraction: b.actual / maxV,
                        color: b.planned > 0 && b.actual > b.planned ? Colors.redAccent : categoryMeta(b.category).color,
                      ),
                    ]),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 6),
          Row(children: [
            for (final b in report)
              Expanded(child: Icon(categoryMeta(b.category).icon, size: 18, color: scheme.onSurfaceVariant)),
          ]),
          const SizedBox(height: 10),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            _Legend(color: scheme.primary.withValues(alpha: 0.3), label: 'Planned'),
            const SizedBox(width: 16),
            _Legend(color: scheme.primary, label: 'Actual'),
          ]),
        ]),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.fraction, required this.color});
  final double fraction;
  final Color color;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: fraction.clamp(0, 1).toDouble()),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutBack,
        builder: (context, v, _) => Container(
          width: 14,
          height: (150 * v).clamp(2, 150).toDouble(),
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(6)),
        ),
      );
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12)),
      ]);
}

// ---------------------------------------------------------------------------
// Split: balances and settle-up
// ---------------------------------------------------------------------------

class _SplitView extends StatelessWidget {
  const _SplitView({super.key, required this.trip});
  final Trip trip;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (trip.people.length < 2) {
      return SizedBox(
        height: 340,
        child: EmptyState(
          emoji: '🤝',
          title: 'Travelling with friends?',
          message: 'Add at least two people to see who owes whom.',
          action: FilledButton.icon(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PeopleScreen(tripId: trip.id))),
            icon: const Icon(Icons.group_add_rounded),
            label: const Text('Add people'),
          ),
        ),
      );
    }
    final bal = balances(trip);
    final transfers = settleUp(trip);
    final hasActivity = trip.expenses.isNotEmpty;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SectionTitle('Balances'),
      for (final (i, p) in trip.people.indexed)
        Entrance(
          index: i,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _BalanceRow(trip: trip, person: p, balance: bal[p.id]!),
          ),
        ),
      SectionTitle(
        'Settle up',
        trailing: TextButton.icon(
          onPressed: () => recordPayment(context, trip),
          icon: const Icon(Icons.add_rounded, size: 18),
          label: const Text('Record payment'),
        ),
      ),
      AnimatedSwitcher(
        duration: const Duration(milliseconds: 400),
        child: transfers.isEmpty
            ? Card(
                key: const ValueKey('square'),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(children: [
                    const Text('🎉', style: TextStyle(fontSize: 36)),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(hasActivity ? 'Everyone is square!' : 'Add expenses to see who owes whom.',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    ),
                  ]),
                ),
              )
            : Column(key: ValueKey(transfers.length), children: [
                for (final (i, t) in transfers.indexed)
                  Entrance(
                    index: i,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _TransferRow(trip: trip, transfer: t, isLast: transfers.length == 1),
                    ),
                  ),
              ]),
      ),
      if (trip.payments.isNotEmpty) ...[
        const SectionTitle('Payments made'),
        for (final p in trip.payments.reversed)
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            leading: PersonAvatar(person: trip.person(p.from), size: 34),
            title: Text('${trip.person(p.from)?.name ?? '?'} paid ${trip.person(p.to)?.name ?? '?'}'),
            subtitle: Text(fmtDate(p.date)),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(money(trip, p.amount), style: const TextStyle(fontWeight: FontWeight.w800)),
              IconButton(
                tooltip: 'Undo payment',
                icon: Icon(Icons.undo_rounded, color: scheme.onSurfaceVariant),
                onPressed: () {
                  trip.payments.remove(p);
                  TripScope.read(context).touch(trip);
                },
              ),
            ]),
          ),
      ],
    ]);
  }
}

class _BalanceRow extends StatelessWidget {
  const _BalanceRow({required this.trip, required this.person, required this.balance});
  final Trip trip;
  final Person person;
  final Balance balance;

  @override
  Widget build(BuildContext context) {
    final net = balance.net;
    final settled = net.abs() < 0.01;
    final color = settled ? Colors.grey : (net > 0 ? const Color(0xFF00C853) : Colors.redAccent);
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          PersonAvatar(person: person, size: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(person.name, style: const TextStyle(fontWeight: FontWeight.w800)),
              Text('Paid ${money(trip, balance.paid)} · share ${money(trip, balance.share)}',
                  style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12)),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            AnimatedNumber(
              value: net.abs(),
              format: (v) => money(trip, v),
              style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 16),
            ),
            Text(settled ? 'settled' : (net > 0 ? 'gets back' : 'owes'), style: TextStyle(color: color, fontSize: 11)),
          ]),
        ]),
      ),
    );
  }
}

class _TransferRow extends StatelessWidget {
  const _TransferRow({required this.trip, required this.transfer, required this.isLast});
  final Trip trip;
  final Transfer transfer;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final from = trip.person(transfer.from), to = trip.person(transfer.to);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
        child: Row(children: [
          AvatarStack(people: [?from, ?to], size: 34),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${from?.name ?? '?'} → ${to?.name ?? '?'}',
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(money(trip, transfer.amount), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
            ]),
          ),
          FilledButton.tonal(
            onPressed: () {
              trip.payments.add(Payment(from: transfer.from, to: transfer.to, amount: transfer.amount));
              TripScope.read(context).touch(trip);
              HapticFeedback.mediumImpact();
              if (settleUp(trip).isEmpty) {
                showConfetti(context);
                toast(context, 'All settled! Everyone is square 🎉');
              } else {
                toast(context, 'Marked as paid');
              }
            },
            child: const Text('Paid'),
          ),
        ]),
      ),
    );
  }
}

/// Plain-text money summary to paste into a chat.
String tripMoneySummary(Trip trip) {
  final b = StringBuffer('${trip.emoji} ${trip.name}: money summary\n');
  b.writeln('Spent: ${money(trip, totalSpent(trip))} (planned ${money(trip, totalPlanned(trip))})');
  for (final c in budgetReport(trip)) {
    if (c.actual == 0 && c.planned == 0) continue;
    b.writeln('• ${categoryMeta(c.category).label}: ${money(trip, c.actual)} / ${money(trip, c.planned)}');
  }
  if (trip.people.length >= 2) {
    final transfers = settleUp(trip);
    b.writeln(transfers.isEmpty ? '\nEveryone is square ✅' : '\nTo settle up:');
    for (final t in transfers) {
      b.writeln('• ${trip.person(t.from)?.name} → ${trip.person(t.to)?.name}: ${money(trip, t.amount)}');
    }
  }
  return b.toString();
}
