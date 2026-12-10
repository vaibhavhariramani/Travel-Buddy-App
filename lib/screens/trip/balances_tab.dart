import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/settlement.dart';
import '../../models/trip.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';

/// Who paid what, who owes whom, and the fewest payments to settle up.
class BalancesTab extends StatelessWidget {
  const BalancesTab({super.key, required this.trip});

  final Trip trip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (trip.travellers.length < 2) {
      return const EmptyState(
        emoji: '🤝',
        title: 'Travelling solo?',
        message: 'Add travel buddies to this trip (Edit trip) to split costs and settle up.',
      );
    }
    if (trip.expenses.isEmpty) {
      return const EmptyState(
        emoji: '⚖️',
        title: 'All square',
        message: 'Balances appear here as soon as someone pays for something.',
      );
    }

    final balances = SplitCalculator.balances(trip.travellers, trip.expenses);
    final shares = SplitCalculator.shareTotals(trip.travellers, trip.expenses);
    final transfers = SplitCalculator.settleUp(balances);
    final maxAbs = balances.values.fold<double>(
      0,
      (m, v) => v.abs() > m ? v.abs() : m,
    );

    return ListView(
      key: const PageStorageKey('balances'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [
        Text(
          'Settle up',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        if (transfers.isEmpty)
          Card(
            child: ListTile(
              leading: const Text('🎉', style: TextStyle(fontSize: 28)),
              title: const Text('Everyone is settled up'),
              subtitle: const Text('Nobody owes anything right now.'),
            ),
          )
        else
          Card(
            child: Column(
              children: [
                for (var i = 0; i < transfers.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  ListTile(
                    leading: PersonAvatar(transfers[i].from),
                    title: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: transfers[i].from,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const TextSpan(text: ' pays '),
                          TextSpan(
                            text: transfers[i].to,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                    trailing: Text(
                      formatMoney(transfers[i].amount, trip.currency),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                ],
                const Divider(height: 1),
                TextButton.icon(
                  onPressed: () async {
                    final text = transfers
                        .map(
                          (t) =>
                              '${t.from} → ${t.to}: ${formatMoney(t.amount, trip.currency)}',
                        )
                        .join('\n');
                    await Clipboard.setData(
                      ClipboardData(text: '${trip.name} – settle up\n$text'),
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Copied – share it with the group'),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.copy),
                  label: const Text('Copy to share'),
                ),
              ],
            ),
          ),
        const SizedBox(height: 24),
        Text(
          'Balances',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                for (final t in trip.travellers)
                  _BalanceRow(
                    name: t,
                    balance: balances[t] ?? 0,
                    share: shares[t] ?? 0,
                    maxAbs: maxAbs,
                    currency: trip.currency,
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Green means the group owes them money, red means they owe the group. '
          'Settle-up uses the fewest possible payments.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _BalanceRow extends StatelessWidget {
  const _BalanceRow({
    required this.name,
    required this.balance,
    required this.share,
    required this.maxAbs,
    required this.currency,
  });

  final String name;
  final double balance;
  final double share;
  final double maxAbs;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const positive = Color(0xFF2A9D8F);
    final negative = theme.colorScheme.error;
    final settled = balance.abs() < 0.005;
    final color = settled
        ? theme.colorScheme.outline
        : (balance > 0 ? positive : negative);
    final fraction = maxAbs == 0 ? 0.0 : balance.abs() / maxAbs;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          PersonAvatar(name),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
                Text(
                  'Share ${formatMoney(share, currency)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: fraction,
                    minHeight: 6,
                    color: color,
                    backgroundColor: color.withValues(alpha: 0.12),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          SizedBox(
            width: 100,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  settled ? 'settled' : (balance > 0 ? 'gets back' : 'owes'),
                  style: theme.textTheme.labelSmall?.copyWith(color: color),
                ),
                Text(
                  formatMoney(balance.abs(), currency),
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
