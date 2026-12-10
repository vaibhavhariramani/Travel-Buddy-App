import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/expense.dart';
import '../../models/trip.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import 'expense_sheet.dart';

/// Every expense of the trip, grouped by day, with a search box.
class ExpensesTab extends StatefulWidget {
  const ExpensesTab({super.key, required this.trip});

  final Trip trip;

  @override
  State<ExpensesTab> createState() => _ExpensesTabState();
}

class _ExpensesTabState extends State<ExpensesTab> {
  String _query = '';
  ExpenseCategory? _filter;

  @override
  Widget build(BuildContext context) {
    final trip = widget.trip;
    final theme = Theme.of(context);
    if (trip.expenses.isEmpty) {
      return EmptyState(
        emoji: '🧾',
        title: 'No expenses yet',
        message: 'Log what you spend and Travel Buddy works out who owes whom.',
        actions: [
          FilledButton.tonalIcon(
            onPressed: () => showExpenseSheet(context, trip),
            icon: const Icon(Icons.add),
            label: const Text('Add the first one'),
          ),
        ],
      );
    }

    final q = _query.toLowerCase();
    final visible = trip.expenses.where((e) {
      if (_filter != null && e.category != _filter) return false;
      if (q.isEmpty) return true;
      return e.title.toLowerCase().contains(q) ||
          e.paidBy.toLowerCase().contains(q);
    }).toList()..sort((a, b) => b.date.compareTo(a.date));

    final groups = <DateTime, List<Expense>>{};
    for (final e in visible) {
      final day = DateTime(e.date.year, e.date.month, e.date.day);
      groups.putIfAbsent(day, () => []).add(e);
    }

    return ListView(
      key: const PageStorageKey('expenses'),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        TextField(
          decoration: const InputDecoration(
            hintText: 'Search expenses',
            prefixIcon: Icon(Icons.search),
            isDense: true,
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: FilterChip(
                  label: const Text('All'),
                  selected: _filter == null,
                  onSelected: (_) => setState(() => _filter = null),
                ),
              ),
              for (final c in ExpenseCategory.values)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: FilterChip(
                    avatar: Icon(c.icon, size: 16, color: c.color),
                    label: Text(c.label),
                    selected: _filter == c,
                    onSelected: (on) => setState(() => _filter = on ? c : null),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (visible.isEmpty)
          Padding(
            padding: const EdgeInsets.all(32),
            child: Center(
              child: Text(
                'No matching expenses',
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ),
        for (final entry in groups.entries) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
            child: Row(
              children: [
                Text(
                  DateFormat.MMMEd().format(entry.key),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Text(
                  formatMoney(
                    entry.value.fold(0.0, (s, e) => s + e.amount),
                    trip.currency,
                  ),
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Card(
            child: Column(
              children: [
                for (var i = 0; i < entry.value.length; i++) ...[
                  if (i > 0) const Divider(height: 1, indent: 72),
                  _ExpenseTile(trip: trip, expense: entry.value[i]),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _ExpenseTile extends StatelessWidget {
  const _ExpenseTile({required this.trip, required this.expense});

  final Trip trip;
  final Expense expense;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final everyone = expense.sharedBy.length == trip.travellers.length;
    final split = trip.travellers.length == 1
        ? ''
        : everyone
        ? ' · split with everyone'
        : expense.sharedBy.length == 1
        ? ' · for ${expense.sharedBy.first}'
        : ' · split ${expense.sharedBy.length} ways';
    return ListTile(
      onTap: () => showExpenseSheet(context, trip, expense: expense),
      leading: CircleAvatar(
        backgroundColor: expense.category.color.withValues(alpha: 0.16),
        child: Icon(expense.category.icon, color: expense.category.color),
      ),
      title: Text(
        expense.title,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text('${expense.paidBy} paid$split'),
      trailing: Text(
        formatMoney(expense.amount, trip.currency),
        style: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
