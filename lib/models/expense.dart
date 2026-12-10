import 'package:material_ui/material_ui.dart';

enum ExpenseCategory {
  food('Food & drinks', Icons.restaurant, Color(0xFFE76F51)),
  transport('Transport', Icons.directions_transit, Color(0xFF2A9D8F)),
  stay('Stay', Icons.hotel, Color(0xFF264653)),
  activities('Activities', Icons.local_activity, Color(0xFFE9C46A)),
  shopping('Shopping', Icons.shopping_bag, Color(0xFF8E7DBE)),
  other('Other', Icons.receipt_long, Color(0xFF8D99AE));

  const ExpenseCategory(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;

  static ExpenseCategory fromName(String? name) => ExpenseCategory.values
      .firstWhere((c) => c.name == name, orElse: () => ExpenseCategory.other);
}

/// Money spent on a trip, paid by one traveller and shared by some of them.
class Expense {
  Expense({
    required this.id,
    required this.title,
    required this.amount,
    required this.paidBy,
    required this.sharedBy,
    required this.date,
    this.category = ExpenseCategory.other,
    this.note = '',
  });

  final String id;
  String title;
  double amount;
  String paidBy;

  /// Travellers who share this cost equally. Must not be empty.
  List<String> sharedBy;
  DateTime date;
  ExpenseCategory category;
  String note;

  double get sharePerPerson => sharedBy.isEmpty ? 0 : amount / sharedBy.length;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'amount': amount,
    'paidBy': paidBy,
    'sharedBy': sharedBy,
    'date': date.toIso8601String(),
    'category': category.name,
    'note': note,
  };

  factory Expense.fromJson(Map<String, dynamic> json) => Expense(
    id: json['id'] as String,
    title: json['title'] as String? ?? '',
    amount: (json['amount'] as num?)?.toDouble() ?? 0,
    paidBy: json['paidBy'] as String? ?? '',
    sharedBy: List<String>.from(json['sharedBy'] as List? ?? []),
    date: DateTime.parse(json['date'] as String),
    category: ExpenseCategory.fromName(json['category'] as String?),
    note: json['note'] as String? ?? '',
  );
}
