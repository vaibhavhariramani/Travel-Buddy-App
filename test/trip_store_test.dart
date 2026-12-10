import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travel_buddy/data/packing_templates.dart';
import 'package:travel_buddy/data/trip_repository.dart';
import 'package:travel_buddy/models/expense.dart';
import 'package:travel_buddy/state/trip_store.dart';

void main() {
  late TripStore store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = TripStore(await TripRepository.create());
  });

  test('trips persist across app restarts', () async {
    final trip = await store.addSampleTrip();
    final reopened = TripStore(await TripRepository.create());
    expect(reopened.tripById(trip.id)?.name, trip.name);
  });

  test('renaming a traveller updates their expenses', () async {
    final trip = await store.addSampleTrip();
    await store.renameTraveller(trip, 'Aisha', 'Ayesha');
    expect(trip.travellers, contains('Ayesha'));
    expect(
      trip.expenses.any(
        (e) => e.paidBy == 'Aisha' || e.sharedBy.contains('Aisha'),
      ),
      isFalse,
    );
    expect(store.travellerHasExpenses(trip, 'Ayesha'), isTrue);
  });

  test('templates do not add duplicates', () async {
    final trip = await store.addSampleTrip();
    final before = trip.packing.length;
    final added = await store.applyTemplate(trip, packingTemplates.first);
    expect(trip.packing.length, before + added);
    expect(await store.applyTemplate(trip, packingTemplates.first), 0);
  });

  test('expenses can be added, edited and removed', () async {
    final trip = await store.addSampleTrip();
    final count = trip.expenses.length;
    final expense = Expense(
      id: 'new',
      title: 'Ice cream',
      amount: 8,
      paidBy: trip.travellers.first,
      sharedBy: trip.travellers,
      date: trip.startDate,
    );
    await store.upsertExpense(trip, expense);
    expect(trip.expenses.length, count + 1);
    await store.upsertExpense(trip, expense..amount = 10);
    expect(trip.expenses.length, count + 1);
    await store.deleteExpense(trip, expense);
    expect(trip.expenses.length, count);
  });

  test('delete and undo restore a trip', () async {
    final trip = await store.addSampleTrip();
    await store.deleteTrip(trip.id);
    expect(store.trips, isEmpty);
    await store.restoreTrip(trip);
    expect(store.trips.single.id, trip.id);
  });

  test('import merges by id', () async {
    final trip = await store.addSampleTrip();
    final backup = store.exportTrips();
    await store.deleteAll();
    expect(await store.importTrips(TripRepository.decodeTrips(backup)), 1);
    expect(await store.importTrips(TripRepository.decodeTrips(backup)), 0);
    expect(store.trips.single.id, trip.id);
  });
}
