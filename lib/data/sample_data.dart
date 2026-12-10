import '../models/expense.dart';
import '../models/itinerary_item.dart';
import '../models/packing_item.dart';
import '../models/trip.dart';
import '../utils/ids.dart';

/// A realistic demo trip so new users can explore every feature at once.
Trip buildSampleTrip({DateTime? today, String you = 'You'}) {
  final now = today ?? DateTime.now();
  final start = DateTime(
    now.year,
    now.month,
    now.day,
  ).add(const Duration(days: 12));
  final end = start.add(const Duration(days: 4));
  final people = [you, 'Aisha', 'Rohan', 'Mei'];

  ItineraryItem plan(
    int day,
    int hour,
    int minute,
    String title,
    String place,
    ItineraryKind kind, {
    String notes = '',
  }) => ItineraryItem(
    id: newId(),
    dayIndex: day,
    minutesOfDay: hour * 60 + minute,
    title: title,
    place: place,
    kind: kind,
    notes: notes,
  );

  Expense spend(
    int day,
    String title,
    double amount,
    String paidBy,
    ExpenseCategory category, {
    List<String>? sharedBy,
  }) => Expense(
    id: newId(),
    title: title,
    amount: amount,
    paidBy: paidBy,
    sharedBy: sharedBy ?? people,
    date: start.add(Duration(days: day)),
    category: category,
  );

  PackingItem pack(String name, String category, {bool packed = false}) =>
      PackingItem(id: newId(), name: name, category: category, packed: packed);

  return Trip(
    id: newId(),
    name: 'Lisbon with friends',
    destination: 'Lisbon, Portugal',
    startDate: start,
    endDate: end,
    currency: 'EUR',
    travellers: people,
    budget: 2400,
    colorValue: 0xFFE76F51,
    emoji: '🇵🇹',
    notes:
        'Tram 28 early in the morning to beat the queues. '
        'Buy a Viva Viagem card at the airport.',
    itinerary: [
      plan(
        0,
        10,
        30,
        'Land at Humberto Delgado Airport',
        'LIS',
        ItineraryKind.transport,
      ),
      plan(
        0,
        13,
        0,
        'Check in to Alfama apartment',
        'Alfama',
        ItineraryKind.stay,
      ),
      plan(
        0,
        19,
        30,
        'Fado dinner',
        'Clube de Fado',
        ItineraryKind.food,
        notes: 'Booked for 4',
      ),
      plan(1, 8, 0, 'Tram 28 ride', 'Martim Moniz', ItineraryKind.activity),
      plan(1, 11, 0, 'São Jorge Castle', 'Castelo', ItineraryKind.sight),
      plan(1, 16, 0, 'Pastéis at Belém', 'Belém', ItineraryKind.food),
      plan(
        2,
        9,
        30,
        'Day trip to Sintra',
        'Rossio station',
        ItineraryKind.transport,
      ),
      plan(2, 11, 0, 'Pena Palace', 'Sintra', ItineraryKind.sight),
      plan(
        3,
        10,
        0,
        'Surf lesson',
        'Costa da Caparica',
        ItineraryKind.activity,
      ),
      plan(
        3,
        20,
        0,
        'Sunset at Miradouro',
        'Senhora do Monte',
        ItineraryKind.sight,
      ),
      plan(4, 12, 0, 'Fly home', 'LIS', ItineraryKind.transport),
    ],
    expenses: [
      spend(0, 'Apartment (4 nights)', 640, you, ExpenseCategory.stay),
      spend(0, 'Airport taxi', 38, 'Aisha', ExpenseCategory.transport),
      spend(0, 'Fado dinner', 156, 'Rohan', ExpenseCategory.food),
      spend(1, 'Castle tickets', 60, 'Mei', ExpenseCategory.activities),
      spend(1, 'Pastéis & coffee', 22.4, you, ExpenseCategory.food),
      spend(2, 'Sintra train', 18, 'Aisha', ExpenseCategory.transport),
      spend(2, 'Pena Palace', 80, you, ExpenseCategory.activities),
      spend(
        3,
        'Surf lesson',
        120,
        'Rohan',
        ExpenseCategory.activities,
        sharedBy: [you, 'Rohan', 'Mei'],
      ),
      spend(
        3,
        'Souvenirs',
        45,
        'Mei',
        ExpenseCategory.shopping,
        sharedBy: ['Mei'],
      ),
    ],
    packing: [
      pack('Passport', 'Documents', packed: true),
      pack('Boarding passes', 'Documents', packed: true),
      pack('Travel insurance', 'Documents'),
      pack('Phone charger', 'Tech', packed: true),
      pack('Power bank', 'Tech'),
      pack('EU plug adapter', 'Tech'),
      pack('Walking shoes', 'Clothes', packed: true),
      pack('Swimwear', 'Clothes'),
      pack('Light jacket', 'Clothes'),
      pack('Sunscreen', 'Toiletries'),
    ],
  );
}
