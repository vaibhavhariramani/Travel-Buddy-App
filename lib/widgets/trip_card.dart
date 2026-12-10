import 'package:material_ui/material_ui.dart';

import '../models/trip.dart';
import '../utils/format.dart';
import 'common.dart';

/// Colourful summary card for a trip on the home screen.
class TripCard extends StatelessWidget {
  const TripCard({super.key, required this.trip, required this.onTap});

  final Trip trip;
  final VoidCallback onTap;

  String _countdown(DateTime now) {
    switch (trip.phaseOn(now)) {
      case TripPhase.ongoing:
        final day = -trip.daysUntilStart(now) + 1;
        return 'Day $day of ${trip.dayCount}';
      case TripPhase.past:
        return 'Completed';
      case TripPhase.upcoming:
        final days = trip.daysUntilStart(now);
        return days == 1 ? 'Tomorrow' : 'In $days days';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = Color(trip.colorValue);
    final now = DateTime.now();
    final phase = trip.phaseOn(now);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [color, Color.lerp(color, Colors.black, 0.25)!],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Pill(
                          _countdown(now),
                          icon: phase == TripPhase.ongoing
                              ? Icons.flight_takeoff
                              : phase == TripPhase.past
                              ? Icons.check_circle
                              : Icons.schedule,
                          color: Colors.white.withValues(alpha: 0.22),
                          foreground: Colors.white,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          trip.name,
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(
                              Icons.place,
                              size: 16,
                              color: Colors.white70,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                trip.destination,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.white70),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Text(trip.emoji, style: const TextStyle(fontSize: 44)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.calendar_month,
                        size: 16,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          formatDateRange(trip.startDate, trip.endDate),
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                      _AvatarStack(names: trip.travellers),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _ProgressRow(
                    label: trip.budget > 0
                        ? '${formatMoney(trip.totalSpent, trip.currency)} of ${formatMoney(trip.budget, trip.currency)}'
                        : '${formatMoney(trip.totalSpent, trip.currency)} spent',
                    icon: Icons.account_balance_wallet_outlined,
                    value: trip.budget > 0 ? trip.budgetUsed : null,
                    color: trip.budgetUsed > 1
                        ? theme.colorScheme.error
                        : color,
                  ),
                  if (trip.packing.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    _ProgressRow(
                      label:
                          '${trip.packedCount}/${trip.packing.length} packed',
                      icon: Icons.backpack_outlined,
                      value: trip.packingProgress,
                      color: const Color(0xFF2A9D8F),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressRow extends StatelessWidget {
  const _ProgressRow({
    required this.label,
    required this.icon,
    required this.color,
    this.value,
  });

  final String label;
  final IconData icon;
  final double? value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, size: 16, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 6),
        SizedBox(
          width: 150,
          child: Text(
            label,
            style: theme.textTheme.bodySmall,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (value != null) ...[
          const SizedBox(width: 8),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: value!.clamp(0, 1),
                minHeight: 6,
                color: color,
                backgroundColor: color.withValues(alpha: 0.15),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _AvatarStack extends StatelessWidget {
  const _AvatarStack({required this.names});

  final List<String> names;

  @override
  Widget build(BuildContext context) {
    final shown = names.take(4).toList();
    final surface = Theme.of(context).colorScheme.surfaceContainerLow;
    return SizedBox(
      height: 28,
      width: 18.0 * shown.length + 10,
      child: Stack(
        children: [
          for (var i = 0; i < shown.length; i++)
            Positioned(
              left: i * 18.0,
              child: Container(
                padding: const EdgeInsets.all(1.5),
                decoration: BoxDecoration(
                  color: surface,
                  shape: BoxShape.circle,
                ),
                child: PersonAvatar(shown[i], radius: 12.5),
              ),
            ),
        ],
      ),
    );
  }
}
