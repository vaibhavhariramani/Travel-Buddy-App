import 'expense.dart';

/// A single "A pays B" transfer that settles part of the group's debts.
class Settlement {
  const Settlement({
    required this.from,
    required this.to,
    required this.amount,
  });

  final String from;
  final String to;
  final double amount;

  @override
  bool operator ==(Object other) =>
      other is Settlement &&
      other.from == from &&
      other.to == to &&
      (other.amount - amount).abs() < 0.005;

  @override
  int get hashCode => Object.hash(from, to, amount.toStringAsFixed(2));

  @override
  String toString() => '$from → $to: ${amount.toStringAsFixed(2)}';
}

/// Pure functions that turn a list of expenses into balances and payments.
class SplitCalculator {
  SplitCalculator._();

  static const double _epsilon = 0.005;

  /// Net balance per traveller: positive means they are owed money,
  /// negative means they owe the group.
  static Map<String, double> balances(
    List<String> travellers,
    List<Expense> expenses,
  ) {
    final result = {for (final t in travellers) t: 0.0};
    for (final expense in expenses) {
      final sharers = expense.sharedBy.isEmpty ? travellers : expense.sharedBy;
      if (sharers.isEmpty) continue;
      result[expense.paidBy] = (result[expense.paidBy] ?? 0) + expense.amount;
      final share = expense.amount / sharers.length;
      for (final person in sharers) {
        result[person] = (result[person] ?? 0) - share;
      }
    }
    return result;
  }

  /// How much each traveller consumed (their share of all expenses).
  static Map<String, double> shareTotals(
    List<String> travellers,
    List<Expense> expenses,
  ) {
    final result = {for (final t in travellers) t: 0.0};
    for (final expense in expenses) {
      final sharers = expense.sharedBy.isEmpty ? travellers : expense.sharedBy;
      if (sharers.isEmpty) continue;
      final share = expense.amount / sharers.length;
      for (final person in sharers) {
        result[person] = (result[person] ?? 0) + share;
      }
    }
    return result;
  }

  /// A short list of transfers that brings every balance to zero.
  ///
  /// Uses the greedy "largest debtor pays largest creditor" strategy, which
  /// needs at most n-1 transfers for n people.
  static List<Settlement> settleUp(Map<String, double> balances) {
    final creditors = <MapEntry<String, double>>[];
    final debtors = <MapEntry<String, double>>[];
    balances.forEach((name, value) {
      if (value > _epsilon) creditors.add(MapEntry(name, value));
      if (value < -_epsilon) debtors.add(MapEntry(name, -value));
    });

    final transfers = <Settlement>[];
    while (creditors.isNotEmpty && debtors.isNotEmpty) {
      creditors.sort((a, b) => b.value.compareTo(a.value));
      debtors.sort((a, b) => b.value.compareTo(a.value));
      final creditor = creditors.first;
      final debtor = debtors.first;
      final amount = creditor.value < debtor.value
          ? creditor.value
          : debtor.value;
      transfers.add(
        Settlement(
          from: debtor.key,
          to: creditor.key,
          amount: double.parse(amount.toStringAsFixed(2)),
        ),
      );

      creditors.removeAt(0);
      debtors.removeAt(0);
      final creditorLeft = creditor.value - amount;
      final debtorLeft = debtor.value - amount;
      if (creditorLeft > _epsilon) {
        creditors.add(MapEntry(creditor.key, creditorLeft));
      }
      if (debtorLeft > _epsilon) {
        debtors.add(MapEntry(debtor.key, debtorLeft));
      }
    }
    return transfers;
  }

  /// Spending per category, largest first.
  static List<MapEntry<ExpenseCategory, double>> byCategory(
    List<Expense> expenses,
  ) {
    final totals = <ExpenseCategory, double>{};
    for (final e in expenses) {
      totals[e.category] = (totals[e.category] ?? 0) + e.amount;
    }
    final entries = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entries;
  }
}
