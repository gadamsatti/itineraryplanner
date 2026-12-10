// Keeps every trip on the device. Nothing here touches the network.

import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// Where trips are written. Swappable so tests can use memory.
abstract class TripStorage {
  Future<String?> read();
  Future<void> write(String data);
}

class PrefsStorage implements TripStorage {
  static const _key = 'itinerary_planner.trips.v1';

  @override
  Future<String?> read() async => (await SharedPreferences.getInstance()).getString(_key);

  @override
  Future<void> write(String data) async =>
      (await SharedPreferences.getInstance()).setString(_key, data);
}

class MemoryStorage implements TripStorage {
  MemoryStorage([this.data]);
  String? data;

  @override
  Future<String?> read() async => data;

  @override
  Future<void> write(String data) async => this.data = data;
}

class TripStore extends ChangeNotifier {
  TripStore(this._storage);

  final TripStorage _storage;
  final List<Trip> _trips = [];
  bool loaded = false;
  Timer? _saveTimer;

  /// Trips sorted: upcoming and current first (soonest first), then past.
  List<Trip> get trips {
    final today = dayOf(DateTime.now());
    final list = List.of(_trips);
    list.sort((a, b) {
      final aPast = a.endDate.isBefore(today), bPast = b.endDate.isBefore(today);
      if (aPast != bPast) return aPast ? 1 : -1;
      return aPast ? b.startDate.compareTo(a.startDate) : a.startDate.compareTo(b.startDate);
    });
    return list;
  }

  Trip? byId(String id) {
    for (final t in _trips) {
      if (t.id == id) return t;
    }
    return null;
  }

  Future<void> load() async {
    try {
      final raw = await _storage.read();
      if (raw != null && raw.isNotEmpty) {
        final data = jsonDecode(raw);
        final list = data is Map ? data['trips'] : data;
        if (list is List) {
          _trips
            ..clear()
            ..addAll(list.whereType<Map>().map((m) => Trip.fromJson(Map<String, dynamic>.from(m))));
        }
      }
    } catch (e) {
      debugPrint('Could not read saved trips: $e');
    }
    loaded = true;
    notifyListeners();
  }

  /// Call after changing anything inside a trip.
  void touch(Trip trip) {
    trip.updatedAt = DateTime.now();
    notifyListeners();
    _scheduleSave();
  }

  void add(Trip trip, {int? index}) {
    if (index != null && index >= 0 && index <= _trips.length) {
      _trips.insert(index, trip);
    } else {
      _trips.add(trip);
    }
    touch(trip);
  }

  /// Removes a trip and returns its position so it can be restored (undo).
  int remove(Trip trip) {
    final i = _trips.indexWhere((t) => t.id == trip.id);
    if (i >= 0) _trips.removeAt(i);
    notifyListeners();
    _scheduleSave();
    return i;
  }

  Trip duplicate(Trip trip) {
    final copy = trip.copy(freshId: true)..name = '${trip.name} (copy)';
    add(copy);
    return copy;
  }

  /// Replaces the contents of [target] with [source], keeping [target]'s id.
  void replace(Trip target, Trip source) {
    final i = _trips.indexWhere((t) => t.id == target.id);
    final j = source.toJson()
      ..['id'] = target.id
      ..['createdAt'] = target.createdAt.toIso8601String();
    final next = Trip.fromJson(j);
    if (i >= 0) {
      _trips[i] = next;
    } else {
      _trips.add(next);
    }
    touch(next);
  }

  static String exportTrip(Trip trip) => const JsonEncoder.withIndent('  ').convert(trip.toJson());

  /// Parses a trip exported by [exportTrip]. Throws [FormatException] if the
  /// text is not a trip.
  static Trip parseTrip(String text) {
    final Object? data;
    try {
      data = jsonDecode(text.trim());
    } catch (_) {
      throw const FormatException('That is not valid trip data.');
    }
    if (data is! Map || data['startDate'] == null || data['name'] == null) {
      throw const FormatException('That text does not look like an exported trip.');
    }
    return Trip.fromJson(Map<String, dynamic>.from(data));
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 250), flush);
  }

  Future<void> flush() async {
    _saveTimer?.cancel();
    _saveTimer = null;
    final data = jsonEncode({'version': 1, 'trips': _trips.map((t) => t.toJson()).toList()});
    await _storage.write(data);
  }

  @override
  void dispose() {
    if (_saveTimer != null) flush();
    super.dispose();
  }
}

/// Makes the store available to every screen: `TripScope.of(context)`.
class TripScope extends InheritedNotifier<TripStore> {
  const TripScope({super.key, required TripStore store, required super.child})
      : super(notifier: store);

  static TripStore of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TripScope>()!.notifier!;

  static TripStore read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<TripScope>()!.notifier!;
}
