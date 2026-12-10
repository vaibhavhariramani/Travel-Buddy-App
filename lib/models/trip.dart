import 'expense.dart';
import 'itinerary_item.dart';
import 'packing_item.dart';

/// A single journey with its travellers, plan, spending and packing list.
class Trip {
  Trip({
    required this.id,
    required this.name,
    required this.destination,
    required this.startDate,
    required this.endDate,
    required this.currency,
    required this.travellers,
    this.budget = 0,
    this.colorValue = 0xFF0B6E99,
    this.emoji = '✈️',
    this.notes = '',
    List<ItineraryItem>? itinerary,
    List<Expense>? expenses,
    List<PackingItem>? packing,
    DateTime? createdAt,
  }) : itinerary = itinerary ?? [],
       expenses = expenses ?? [],
       packing = packing ?? [],
       createdAt = createdAt ?? DateTime.now();

  final String id;
  String name;
  String destination;
  DateTime startDate;
  DateTime endDate;

  /// ISO 4217 code used for every amount in this trip, e.g. `EUR`.
  String currency;

  /// Display names of everyone on the trip. The first one is "you".
  List<String> travellers;

  /// Total planned budget in [currency]. Zero means "no budget set".
  double budget;
  int colorValue;
  String emoji;
  String notes;
  final List<ItineraryItem> itinerary;
  final List<Expense> expenses;
  final List<PackingItem> packing;
  final DateTime createdAt;

  /// Number of calendar days the trip covers (inclusive).
  int get dayCount {
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day);
    return end.difference(start).inDays + 1;
  }

  double get totalSpent =>
      expenses.fold(0.0, (sum, expense) => sum + expense.amount);

  double get remainingBudget => budget - totalSpent;

  /// Fraction of the budget spent (0..∞). Zero when no budget is set.
  double get budgetUsed => budget <= 0 ? 0 : totalSpent / budget;

  int get packedCount => packing.where((item) => item.packed).length;

  double get packingProgress =>
      packing.isEmpty ? 0 : packedCount / packing.length;

  TripPhase phaseOn(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day);
    if (today.isBefore(start)) return TripPhase.upcoming;
    if (today.isAfter(end)) return TripPhase.past;
    return TripPhase.ongoing;
  }

  /// Days until the trip starts; negative once it has started.
  int daysUntilStart(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    return start.difference(today).inDays;
  }

  /// Itinerary items for a given trip day (0-based), sorted by time.
  List<ItineraryItem> itineraryForDay(int dayIndex) {
    final items = itinerary.where((i) => i.dayIndex == dayIndex).toList()
      ..sort((a, b) => a.minutesOfDay.compareTo(b.minutesOfDay));
    return items;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'destination': destination,
    'startDate': startDate.toIso8601String(),
    'endDate': endDate.toIso8601String(),
    'currency': currency,
    'travellers': travellers,
    'budget': budget,
    'colorValue': colorValue,
    'emoji': emoji,
    'notes': notes,
    'createdAt': createdAt.toIso8601String(),
    'itinerary': itinerary.map((i) => i.toJson()).toList(),
    'expenses': expenses.map((e) => e.toJson()).toList(),
    'packing': packing.map((p) => p.toJson()).toList(),
  };

  factory Trip.fromJson(Map<String, dynamic> json) => Trip(
    id: json['id'] as String,
    name: json['name'] as String? ?? 'Trip',
    destination: json['destination'] as String? ?? '',
    startDate: DateTime.parse(json['startDate'] as String),
    endDate: DateTime.parse(json['endDate'] as String),
    currency: json['currency'] as String? ?? 'USD',
    travellers: List<String>.from(json['travellers'] as List? ?? ['You']),
    budget: (json['budget'] as num?)?.toDouble() ?? 0,
    colorValue: json['colorValue'] as int? ?? 0xFF0B6E99,
    emoji: json['emoji'] as String? ?? '✈️',
    notes: json['notes'] as String? ?? '',
    createdAt: DateTime.tryParse(json['createdAt'] as String? ?? ''),
    itinerary: (json['itinerary'] as List? ?? [])
        .map((e) => ItineraryItem.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
    expenses: (json['expenses'] as List? ?? [])
        .map((e) => Expense.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
    packing: (json['packing'] as List? ?? [])
        .map((e) => PackingItem.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
  );
}

enum TripPhase { upcoming, ongoing, past }
