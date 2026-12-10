import 'package:material_ui/material_ui.dart';

import '../data/packing_templates.dart';
import '../data/sample_data.dart';
import '../data/trip_repository.dart';
import '../models/expense.dart';
import '../models/itinerary_item.dart';
import '../models/packing_item.dart';
import '../models/trip.dart';
import '../utils/ids.dart';

/// App-wide state: the list of trips plus user settings.
///
/// Every change is written straight to device storage.
class TripStore extends ChangeNotifier {
  TripStore(this._repository) {
    _trips = _repository.loadTrips();
    _themeMode = ThemeMode.values.firstWhere(
      (m) => m.name == _repository.themeMode,
      orElse: () => ThemeMode.system,
    );
  }

  final TripRepository _repository;
  late List<Trip> _trips;
  late ThemeMode _themeMode;

  /// Trips sorted: ongoing first, then upcoming (soonest first), then past.
  List<Trip> get trips {
    final now = DateTime.now();
    int rank(Trip t) => switch (t.phaseOn(now)) {
      TripPhase.ongoing => 0,
      TripPhase.upcoming => 1,
      TripPhase.past => 2,
    };
    final sorted = [..._trips]
      ..sort((a, b) {
        final byPhase = rank(a).compareTo(rank(b));
        if (byPhase != 0) return byPhase;
        return rank(a) == 2
            ? b.startDate.compareTo(a.startDate)
            : a.startDate.compareTo(b.startDate);
      });
    return List.unmodifiable(sorted);
  }

  Trip? tripById(String id) {
    for (final t in _trips) {
      if (t.id == id) return t;
    }
    return null;
  }

  ThemeMode get themeMode => _themeMode;
  String get homeCurrency => _repository.homeCurrency;
  String get yourName => _repository.yourName;
  String get fareToken => _repository.fareToken;
  bool get hasFareToken => fareToken.trim().isNotEmpty;

  Future<void> setFareToken(String token) async {
    await _repository.setFareToken(token);
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    await _repository.setThemeMode(mode.name);
  }

  Future<void> setHomeCurrency(String code) async {
    await _repository.setHomeCurrency(code);
    notifyListeners();
  }

  Future<void> setYourName(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    await _repository.setYourName(trimmed);
    notifyListeners();
  }

  Future<void> _commit() async {
    notifyListeners();
    await _repository.saveTrips(_trips);
  }

  // ---- Trips ---------------------------------------------------------------

  Future<Trip> addTrip(Trip trip) async {
    _trips.add(trip);
    await _commit();
    return trip;
  }

  Future<Trip> addSampleTrip() =>
      addTrip(buildSampleTrip(you: _repository.yourName));

  Future<void> updateTrip(Trip trip) async {
    final index = _trips.indexWhere((t) => t.id == trip.id);
    if (index == -1) return;
    _trips[index] = trip;
    await _commit();
  }

  /// Renames a traveller everywhere in the trip (expenses included).
  Future<void> renameTraveller(Trip trip, String from, String to) async {
    final name = to.trim();
    if (name.isEmpty || name == from || trip.travellers.contains(name)) return;
    trip.travellers = trip.travellers.map((t) => t == from ? name : t).toList();
    for (final e in trip.expenses) {
      if (e.paidBy == from) e.paidBy = name;
      e.sharedBy = e.sharedBy.map((t) => t == from ? name : t).toList();
    }
    await _commit();
  }

  /// Whether a traveller can be removed without breaking expense history.
  bool travellerHasExpenses(Trip trip, String name) =>
      trip.expenses.any((e) => e.paidBy == name || e.sharedBy.contains(name));

  Future<void> deleteTrip(String id) async {
    _trips.removeWhere((t) => t.id == id);
    await _commit();
  }

  Future<void> restoreTrip(Trip trip) async {
    if (tripById(trip.id) != null) return;
    _trips.add(trip);
    await _commit();
  }

  Future<int> importTrips(List<Trip> imported) async {
    var added = 0;
    for (final trip in imported) {
      final index = _trips.indexWhere((t) => t.id == trip.id);
      if (index == -1) {
        _trips.add(trip);
        added++;
      } else {
        _trips[index] = trip;
      }
    }
    await _commit();
    return added;
  }

  String exportTrips() => TripRepository.encodeTrips(_trips);

  Future<void> deleteAll() async {
    _trips.clear();
    await _commit();
  }

  // ---- Expenses ------------------------------------------------------------

  Future<void> upsertExpense(Trip trip, Expense expense) async {
    final index = trip.expenses.indexWhere((e) => e.id == expense.id);
    if (index == -1) {
      trip.expenses.add(expense);
    } else {
      trip.expenses[index] = expense;
    }
    trip.expenses.sort((a, b) => b.date.compareTo(a.date));
    await _commit();
  }

  Future<void> deleteExpense(Trip trip, Expense expense) async {
    trip.expenses.removeWhere((e) => e.id == expense.id);
    await _commit();
  }

  // ---- Itinerary -----------------------------------------------------------

  Future<void> upsertItinerary(Trip trip, ItineraryItem item) async {
    final index = trip.itinerary.indexWhere((i) => i.id == item.id);
    if (index == -1) {
      trip.itinerary.add(item);
    } else {
      trip.itinerary[index] = item;
    }
    await _commit();
  }

  Future<void> toggleItineraryDone(Trip trip, ItineraryItem item) async {
    item.done = !item.done;
    await _commit();
  }

  Future<void> deleteItinerary(Trip trip, ItineraryItem item) async {
    trip.itinerary.removeWhere((i) => i.id == item.id);
    await _commit();
  }

  // ---- Packing -------------------------------------------------------------

  Future<void> addPackingItem(Trip trip, String name, String category) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    trip.packing.add(
      PackingItem(id: newId(), name: trimmed, category: category),
    );
    await _commit();
  }

  /// Adds every item of a template that is not already on the list.
  Future<int> applyTemplate(Trip trip, PackingTemplate template) async {
    final existing = trip.packing.map((p) => p.name.toLowerCase()).toSet();
    var added = 0;
    template.items.forEach((category, names) {
      for (final name in names) {
        if (existing.add(name.toLowerCase())) {
          trip.packing.add(
            PackingItem(id: newId(), name: name, category: category),
          );
          added++;
        }
      }
    });
    await _commit();
    return added;
  }

  Future<void> togglePacked(Trip trip, PackingItem item) async {
    item.packed = !item.packed;
    await _commit();
  }

  Future<void> deletePackingItem(Trip trip, PackingItem item) async {
    trip.packing.removeWhere((p) => p.id == item.id);
    await _commit();
  }

  Future<void> resetPacking(Trip trip) async {
    for (final item in trip.packing) {
      item.packed = false;
    }
    await _commit();
  }
}
