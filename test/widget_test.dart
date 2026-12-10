import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:itinerary_planner/data/sample.dart';
import 'package:itinerary_planner/data/store.dart';
import 'package:itinerary_planner/main.dart';

Future<void> _settle(WidgetTester tester) async {
  // Some widgets animate forever (backdrop plane, empty states), so pump a
  // while instead of waiting for everything to stop.
  for (var i = 0; i < 30; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUp(() {});

  testWidgets('empty home offers to plan a trip', (tester) async {
    final store = TripStore(MemoryStorage());
    await store.load();
    await tester.pumpWidget(ItineraryApp(store: store));
    await _settle(tester);
    expect(find.text('Plan your first adventure'), findsOneWidget);

    await tester.tap(find.text('Explore a sample trip'));
    await _settle(tester);
    expect(find.text('Goa Getaway'), findsWidgets);
  });

  testWidgets('every tab of a trip opens', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final store = TripStore(MemoryStorage());
    await store.load();
    store.add(sampleTrip());
    await tester.pumpWidget(ItineraryApp(store: store));
    await _settle(tester);

    await tester.tap(find.text('Goa Getaway').first);
    await _settle(tester);
    // Itinerary first.
    expect(find.text('Day 1'), findsWidgets);
    expect(find.text('Lunch at a beach shack'), findsOneWidget);

    await tester.tap(find.text('Overview'));
    await _settle(tester);
    expect(find.text('Trip readiness'), findsOneWidget);

    await tester.tap(find.text('Bookings'));
    await _settle(tester);
    expect(find.text('Tickets · 2'), findsOneWidget);

    await tester.tap(find.text('Money'));
    await _settle(tester);
    expect(find.text('Spent so far'), findsOneWidget);
    await tester.tap(find.text('Budget'));
    await _settle(tester);
    expect(find.text('Planned vs actual'), findsOneWidget);
    await tester.tap(find.text('Split'));
    await _settle(tester);
    expect(find.text('Settle up'), findsOneWidget);

    await tester.tap(find.text('Memories'));
    await _settle(tester);
    expect(find.textContaining('Memories live on your phone'), findsOneWidget);
  });
}
