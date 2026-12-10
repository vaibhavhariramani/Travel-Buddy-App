import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/itinerary_item.dart';
import '../../models/trip.dart';
import '../../state/trip_store.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import 'itinerary_sheet.dart';

/// Day-by-day plan with a timeline of activities.
class ItineraryTab extends StatefulWidget {
  const ItineraryTab({super.key, required this.trip});

  final Trip trip;

  @override
  State<ItineraryTab> createState() => _ItineraryTabState();
}

class _ItineraryTabState extends State<ItineraryTab> {
  late int _day = _initialDay();

  int _initialDay() {
    final trip = widget.trip;
    if (trip.phaseOn(DateTime.now()) != TripPhase.ongoing) return 0;
    return (-trip.daysUntilStart(DateTime.now())).clamp(0, trip.dayCount - 1);
  }

  @override
  Widget build(BuildContext context) {
    final trip = widget.trip;
    final theme = Theme.of(context);
    final day = _day.clamp(0, trip.dayCount - 1);
    final items = trip.itineraryForDay(day);
    final date = trip.startDate.add(Duration(days: day));

    return CustomScrollView(
      key: const PageStorageKey('itinerary'),
      slivers: [
        SliverToBoxAdapter(
          child: SizedBox(
            height: 84,
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              scrollDirection: Axis.horizontal,
              itemCount: trip.dayCount,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final d = trip.startDate.add(Duration(days: i));
                final selected = i == day;
                final count = trip.itineraryForDay(i).length;
                return _DayChip(
                  label: 'Day ${i + 1}',
                  sub: DateFormat.E().add_d().format(d),
                  selected: selected,
                  dot: count > 0,
                  onTap: () => setState(() => _day = i),
                );
              },
            ),
          ),
        ),
        if (trip.notes.isNotEmpty && day == 0)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            sliver: SliverToBoxAdapter(
              child: Card(
                color: theme.colorScheme.tertiaryContainer,
                child: ListTile(
                  leading: Icon(
                    Icons.lightbulb_outline,
                    color: theme.colorScheme.onTertiaryContainer,
                  ),
                  title: Text(
                    'Trip notes',
                    style: TextStyle(
                      color: theme.colorScheme.onTertiaryContainer,
                    ),
                  ),
                  subtitle: Text(
                    trip.notes,
                    style: TextStyle(
                      color: theme.colorScheme.onTertiaryContainer,
                    ),
                  ),
                ),
              ),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
          sliver: SliverToBoxAdapter(
            child: Text(
              DateFormat.yMMMMEEEEd().format(date),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        if (items.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              emoji: '🗺️',
              title: 'Nothing planned yet',
              message:
                  'Add flights, sights, food stops and check-ins for day ${day + 1}.',
              actions: [
                FilledButton.tonalIcon(
                  onPressed: () =>
                      showItinerarySheet(context, trip, dayIndex: day),
                  icon: const Icon(Icons.add),
                  label: const Text('Add a stop'),
                ),
              ],
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
            sliver: SliverList.builder(
              itemCount: items.length,
              itemBuilder: (context, i) => _TimelineEntry(
                trip: trip,
                item: items[i],
                isFirst: i == 0,
                isLast: i == items.length - 1,
              ),
            ),
          ),
      ],
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.label,
    required this.sub,
    required this.selected,
    required this.dot,
    required this.onTap,
  });

  final String label;
  final String sub;
  final bool selected;
  final bool dot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = selected ? scheme.primary : scheme.surfaceContainerHigh;
    final fg = selected ? scheme.onPrimary : scheme.onSurface;
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          width: 76,
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: TextStyle(color: fg, fontWeight: FontWeight.w700),
              ),
              Text(
                sub,
                style: TextStyle(
                  color: fg.withValues(alpha: 0.8),
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  color: dot
                      ? (selected ? fg : scheme.primary)
                      : Colors.transparent,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TimelineEntry extends StatelessWidget {
  const _TimelineEntry({
    required this.trip,
    required this.item,
    required this.isFirst,
    required this.isLast,
  });

  final Trip trip;
  final ItineraryItem item;
  final bool isFirst;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = Color(trip.colorValue);
    final store = context.read<TripStore>();

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 64,
            child: Padding(
              padding: const EdgeInsets.only(top: 18),
              child: Text(
                formatMinutes(item.minutesOfDay),
                textAlign: TextAlign.right,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          SizedBox(
            width: 36,
            child: Column(
              children: [
                Container(
                  width: 2,
                  height: 16,
                  color: isFirst
                      ? Colors.transparent
                      : color.withValues(alpha: 0.3),
                ),
                CircleAvatar(
                  radius: 10,
                  backgroundColor: item.done
                      ? color
                      : color.withValues(alpha: 0.18),
                  child: Icon(
                    item.done ? Icons.check : item.kind.icon,
                    size: 12,
                    color: item.done ? Colors.white : color,
                  ),
                ),
                Expanded(
                  child: Container(
                    width: 2,
                    color: isLast
                        ? Colors.transparent
                        : color.withValues(alpha: 0.3),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Dismissible(
                key: ValueKey(item.id),
                direction: DismissDirection.endToStart,
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(
                    Icons.delete,
                    color: theme.colorScheme.onErrorContainer,
                  ),
                ),
                onDismissed: (_) {
                  store.deleteItinerary(trip, item);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Removed "${item.title}"'),
                      action: SnackBarAction(
                        label: 'Undo',
                        onPressed: () => store.upsertItinerary(trip, item),
                      ),
                    ),
                  );
                },
                child: Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
                    onTap: () => showItinerarySheet(context, trip, item: item),
                    title: Text(
                      item.title,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        decoration: item.done
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    subtitle: Text(
                      [
                        item.kind.label,
                        if (item.place.isNotEmpty) item.place,
                        if (item.notes.isNotEmpty) item.notes,
                      ].join(' · '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: Checkbox(
                      value: item.done,
                      onChanged: (_) => store.toggleItineraryDone(trip, item),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
