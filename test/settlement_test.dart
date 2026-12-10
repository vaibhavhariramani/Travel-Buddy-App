import 'package:flutter_test/flutter_test.dart';
import 'package:travel_buddy/models/expense.dart';
import 'package:travel_buddy/models/settlement.dart';

Expense _e(
  double amount,
  String paidBy,
  List<String> sharedBy, {
  ExpenseCategory category = ExpenseCategory.food,
}) => Expense(
  id: '$amount$paidBy',
  title: 'x',
  amount: amount,
  paidBy: paidBy,
  sharedBy: sharedBy,
  date: DateTime(2026, 1, 1),
  category: category,
);

void main() {
  const people = ['A', 'B', 'C'];

  test('balances sum to zero and reflect who paid', () {
    final balances = SplitCalculator.balances(people, [
      _e(90, 'A', people),
      _e(30, 'B', ['B', 'C']),
    ]);
    expect(balances['A'], closeTo(60, 0.001));
    expect(balances['B'], closeTo(-15, 0.001));
    expect(balances['C'], closeTo(-45, 0.001));
    expect(balances.values.reduce((a, b) => a + b), closeTo(0, 0.001));
  });

  test('settle up produces the minimal transfers', () {
    final transfers = SplitCalculator.settleUp({'A': 60, 'B': -15, 'C': -45});
    expect(transfers, hasLength(2));
    expect(
      transfers,
      contains(const Settlement(from: 'C', to: 'A', amount: 45)),
    );
    expect(
      transfers,
      contains(const Settlement(from: 'B', to: 'A', amount: 15)),
    );
  });

  test('settle up is empty when everyone is square', () {
    expect(SplitCalculator.settleUp({'A': 0, 'B': 0.001}), isEmpty);
  });

  test('settle up clears every balance', () {
    final balances = SplitCalculator.balances(
      ['A', 'B', 'C', 'D'],
      [
        _e(100, 'A', ['A', 'B', 'C', 'D']),
        _e(45, 'B', ['A', 'B', 'C']),
        _e(12.5, 'D', ['C', 'D']),
        _e(70, 'C', ['A', 'D']),
      ],
    );
    final left = Map.of(balances);
    for (final t in SplitCalculator.settleUp(balances)) {
      left[t.from] = left[t.from]! + t.amount;
      left[t.to] = left[t.to]! - t.amount;
    }
    for (final v in left.values) {
      expect(v.abs(), lessThan(0.02));
    }
  });

  test('share totals add up to total spend', () {
    final expenses = [
      _e(90, 'A', people),
      _e(30, 'B', ['B', 'C']),
    ];
    final shares = SplitCalculator.shareTotals(people, expenses);
    expect(shares.values.reduce((a, b) => a + b), closeTo(120, 0.001));
    expect(shares['C'], closeTo(45, 0.001));
  });

  test('byCategory sorts largest first', () {
    final result = SplitCalculator.byCategory([
      _e(10, 'A', people, category: ExpenseCategory.food),
      _e(50, 'A', people, category: ExpenseCategory.stay),
      _e(15, 'A', people, category: ExpenseCategory.food),
    ]);
    expect(result.first.key, ExpenseCategory.stay);
    expect(result.last.value, 25);
  });
}
