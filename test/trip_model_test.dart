import 'package:flutter_test/flutter_test.dart';
import 'package:travel_buddy/data/sample_data.dart';
import 'package:travel_buddy/data/trip_repository.dart';
import 'package:travel_buddy/models/trip.dart';

void main() {
  final today = DateTime(2026, 6, 1);

  test('sample trip survives a JSON backup round trip', () {
    final trip = buildSampleTrip(today: today);
    final restored = TripRepository.decodeTrips(
      TripRepository.encodeTrips([trip]),
    ).single;
    expect(restored.id, trip.id);
    expect(restored.name, trip.name);
    expect(restored.travellers, trip.travellers);
    expect(restored.expenses.length, trip.expenses.length);
    expect(restored.itinerary.length, trip.itinerary.length);
    expect(restored.packing.length, trip.packing.length);
    expect(restored.totalSpent, closeTo(trip.totalSpent, 0.001));
    expect(restored.expenses.first.category, trip.expenses.first.category);
  });

  test('decodeTrips rejects text that is not a backup', () {
    expect(() => TripRepository.decodeTrips('hello'), throwsFormatException);
    expect(
      () => TripRepository.decodeTrips('{"foo": 1}'),
      throwsFormatException,
    );
  });

  test('day count, phase and countdown', () {
    final trip = buildSampleTrip(today: today);
    expect(trip.dayCount, 5);
    expect(trip.phaseOn(today), TripPhase.upcoming);
    expect(trip.daysUntilStart(today), 12);
    expect(
      trip.phaseOn(trip.startDate.add(const Duration(days: 2))),
      TripPhase.ongoing,
    );
    expect(
      trip.phaseOn(trip.endDate.add(const Duration(days: 1))),
      TripPhase.past,
    );
  });

  test('budget and packing progress', () {
    final trip = buildSampleTrip(today: today);
    expect(trip.totalSpent, closeTo(1179.4, 0.001));
    expect(trip.budgetUsed, closeTo(1179.4 / 2400, 0.0001));
    expect(trip.packedCount, 4);
    expect(trip.packingProgress, closeTo(0.4, 0.0001));
  });

  test('itinerary for a day is sorted by time', () {
    final trip = buildSampleTrip(today: today);
    final day = trip.itineraryForDay(1);
    expect(day.map((i) => i.title).first, 'Tram 28 ride');
    for (var i = 1; i < day.length; i++) {
      expect(
        day[i].minutesOfDay,
        greaterThanOrEqualTo(day[i - 1].minutesOfDay),
      );
    }
  });
}
