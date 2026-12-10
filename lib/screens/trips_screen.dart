import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/trip.dart';
import '../state/trip_store.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import '../widgets/trip_card.dart';
import 'trip/trip_detail_screen.dart';
import 'trip/trip_form_screen.dart';

class TripsScreen extends StatelessWidget {
  const TripsScreen({super.key});

  Future<void> _newTrip(BuildContext context) async {
    final trip = await Navigator.of(context).push<Trip>(
      MaterialPageRoute(
        builder: (_) => const TripFormScreen(),
        fullscreenDialog: true,
      ),
    );
    if (trip != null && context.mounted) _open(context, trip);
  }

  void _open(BuildContext context, Trip trip) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => TripDetailScreen(tripId: trip.id)),
    );
  }

  Future<void> _sample(BuildContext context) async {
    final trip = await context.read<TripStore>().addSampleTrip();
    if (context.mounted) _open(context, trip);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<TripStore>();
    final trips = store.trips;
    final theme = Theme.of(context);
    final now = DateTime.now();
    final upcoming = trips
        .where((t) => t.phaseOn(now) != TripPhase.past)
        .length;

    return Scaffold(
      floatingActionButton: trips.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _newTrip(context),
              icon: const Icon(Icons.add),
              label: const Text('New trip'),
            ),
      body: SafeArea(
        child: trips.isEmpty
            ? EmptyState(
                emoji: '🧳',
                title: 'Where to next?',
                message:
                    'Plan your itinerary, split costs with friends, keep an eye on '
                    'your budget and never forget your charger again.',
                actions: [
                  FilledButton.icon(
                    onPressed: () => _newTrip(context),
                    icon: const Icon(Icons.add),
                    label: const Text('Plan a trip'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _sample(context),
                    icon: const Icon(Icons.auto_awesome),
                    label: const Text('Explore a sample trip'),
                  ),
                ],
              )
            : CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hi ${store.yourName} 👋',
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Your trips',
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: StatTile(
                                  label: 'Upcoming',
                                  value: '$upcoming',
                                  icon: Icons.flight_takeoff,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: StatTile(
                                  label: 'Trips planned',
                                  value: '${trips.length}',
                                  icon: Icons.public,
                                  color: const Color(0xFF2A9D8F),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: StatTile(
                                  label: 'Days of travel',
                                  value:
                                      '${trips.fold<int>(0, (s, t) => s + t.dayCount)}',
                                  icon: Icons.wb_sunny_outlined,
                                  color: const Color(0xFFE76F51),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
                    sliver: SliverList.separated(
                      itemCount: trips.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 16),
                      itemBuilder: (context, i) => TripCard(
                        key: ValueKey(trips[i].id),
                        trip: trips[i],
                        onTap: () => _open(context, trips[i]),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Short human summary, used when sharing a trip.
String tripSummary(Trip trip) {
  final buffer = StringBuffer()
    ..writeln('${trip.emoji} ${trip.name}')
    ..writeln('📍 ${trip.destination}')
    ..writeln('📅 ${formatDateRange(trip.startDate, trip.endDate)}')
    ..writeln('👥 ${trip.travellers.join(', ')}');
  for (var d = 0; d < trip.dayCount; d++) {
    final items = trip.itineraryForDay(d);
    if (items.isEmpty) continue;
    buffer.writeln('\nDay ${d + 1}');
    for (final i in items) {
      buffer.writeln(
        '  ${formatMinutes(i.minutesOfDay)}  ${i.title}'
        '${i.place.isEmpty ? '' : ' @ ${i.place}'}',
      );
    }
  }
  buffer.writeln(
    '\n💰 Spent ${formatMoney(trip.totalSpent, trip.currency)}'
    '${trip.budget > 0 ? ' of ${formatMoney(trip.budget, trip.currency)}' : ''}',
  );
  return buffer.toString();
}
