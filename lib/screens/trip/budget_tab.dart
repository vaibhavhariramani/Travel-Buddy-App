import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/settlement.dart';
import '../../models/trip.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import 'trip_form_screen.dart';

/// Budget progress, daily allowance and a spending-by-category chart.
class BudgetTab extends StatelessWidget {
  const BudgetTab({super.key, required this.trip});

  final Trip trip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final categories = SplitCalculator.byCategory(trip.expenses);
    final spent = trip.totalSpent;
    final hasBudget = trip.budget > 0;
    final over = hasBudget && spent > trip.budget;
    final now = DateTime.now();
    final daysLeft = switch (trip.phaseOn(now)) {
      TripPhase.upcoming => trip.dayCount,
      TripPhase.ongoing => trip.dayCount + trip.daysUntilStart(now),
      TripPhase.past => 0,
    };
    final perDay = trip.dayCount == 0 ? 0.0 : spent / trip.dayCount;
    final perPerson = trip.travellers.isEmpty
        ? 0.0
        : spent / trip.travellers.length;

    return ListView(
      key: const PageStorageKey('budget'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [
        Card(
          color: over
              ? theme.colorScheme.errorContainer
              : theme.colorScheme.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hasBudget
                      ? (over ? 'Over budget' : 'Left to spend')
                      : 'Total spent',
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  formatMoney(
                    hasBudget ? trip.remainingBudget.abs() : spent,
                    trip.currency,
                  ),
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (hasBudget) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: trip.budgetUsed.clamp(0, 1),
                      minHeight: 10,
                      color: over
                          ? theme.colorScheme.error
                          : theme.colorScheme.primary,
                      backgroundColor: theme.colorScheme.surface.withValues(
                        alpha: 0.6,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${formatMoney(spent, trip.currency)} of ${formatMoney(trip.budget, trip.currency)} '
                    '(${(trip.budgetUsed * 100).toStringAsFixed(0)}%)',
                    style: theme.textTheme.bodySmall,
                  ),
                  if (!over && daysLeft > 0) ...[
                    const SizedBox(height: 4),
                    Text(
                      'About ${formatMoney(trip.remainingBudget / daysLeft, trip.currency)} a day for the '
                      '$daysLeft ${daysLeft == 1 ? 'day' : 'days'} left',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ] else ...[
                  const SizedBox(height: 8),
                  TextButton.icon(
                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => TripFormScreen(trip: trip),
                        fullscreenDialog: true,
                      ),
                    ),
                    icon: const Icon(Icons.savings_outlined),
                    label: const Text('Set a budget'),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: StatTile(
                label: 'Per day',
                value: formatMoney(perDay, trip.currency),
                icon: Icons.today,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatTile(
                label: 'Per person',
                value: formatMoney(perPerson, trip.currency),
                icon: Icons.person_outline,
                color: const Color(0xFFE76F51),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text(
          'Where the money goes',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        if (categories.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('Add expenses to see a breakdown by category.'),
            ),
          )
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  SizedBox(
                    height: 200,
                    child: PieChart(
                      PieChartData(
                        sectionsSpace: 3,
                        centerSpaceRadius: 56,
                        sections: [
                          for (final c in categories)
                            PieChartSectionData(
                              value: c.value,
                              color: c.key.color,
                              radius: 34,
                              title: spent == 0
                                  ? ''
                                  : '${(c.value / spent * 100).round()}%',
                              titleStyle: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  for (final c in categories)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: c.key.color.withValues(
                              alpha: 0.16,
                            ),
                            child: Icon(
                              c.key.icon,
                              size: 16,
                              color: c.key.color,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(child: Text(c.key.label)),
                          Text(
                            formatMoney(c.value, trip.currency),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
