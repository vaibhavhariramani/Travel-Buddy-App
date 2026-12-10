import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/itinerary_item.dart';
import '../../models/trip.dart';
import '../../state/trip_store.dart';
import '../../utils/format.dart';
import '../../utils/ids.dart';

Future<void> showItinerarySheet(
  BuildContext context,
  Trip trip, {
  ItineraryItem? item,
  int dayIndex = 0,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => ChangeNotifierProvider.value(
      value: context.read<TripStore>(),
      child: _ItinerarySheet(trip: trip, item: item, dayIndex: dayIndex),
    ),
  );
}

class _ItinerarySheet extends StatefulWidget {
  const _ItinerarySheet({
    required this.trip,
    this.item,
    required this.dayIndex,
  });

  final Trip trip;
  final ItineraryItem? item;
  final int dayIndex;

  @override
  State<_ItinerarySheet> createState() => _ItinerarySheetState();
}

class _ItinerarySheetState extends State<_ItinerarySheet> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.item?.title ?? '');
  late final _place = TextEditingController(text: widget.item?.place ?? '');
  late final _notes = TextEditingController(text: widget.item?.notes ?? '');
  late int _day = (widget.item?.dayIndex ?? widget.dayIndex).clamp(
    0,
    widget.trip.dayCount - 1,
  );
  late int _minutes = widget.item?.minutesOfDay ?? 9 * 60;
  late ItineraryKind _kind = widget.item?.kind ?? ItineraryKind.sight;

  @override
  void dispose() {
    _title.dispose();
    _place.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _minutes ~/ 60, minute: _minutes % 60),
    );
    if (picked != null) {
      setState(() => _minutes = picked.hour * 60 + picked.minute);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final store = context.read<TripStore>();
    final navigator = Navigator.of(context);
    final item = ItineraryItem(
      id: widget.item?.id ?? newId(),
      dayIndex: _day,
      minutesOfDay: _minutes,
      title: _title.text.trim(),
      place: _place.text.trim(),
      notes: _notes.text.trim(),
      kind: _kind,
      done: widget.item?.done ?? false,
    );
    await store.upsertItinerary(widget.trip, item);
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Form(
        key: _formKey,
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            Text(
              widget.item == null ? 'Add to plan' : 'Edit plan item',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final k in ItineraryKind.values)
                  ChoiceChip(
                    avatar: Icon(k.icon, size: 18),
                    label: Text(k.label),
                    selected: k == _kind,
                    onSelected: (_) => setState(() => _kind = k),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _title,
              autofocus: widget.item == null,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'What',
                hintText: 'Visit the old town',
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Add a title' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _place,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Where (optional)',
                prefixIcon: Icon(Icons.place_outlined),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _day,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Day'),
                    items: [
                      for (var i = 0; i < widget.trip.dayCount; i++)
                        DropdownMenuItem(
                          value: i,
                          child: Text(
                            'Day ${i + 1} · ${DateFormat.MMMd().format(widget.trip.startDate.add(Duration(days: i)))}',
                          ),
                        ),
                    ],
                    onChanged: (v) => setState(() => _day = v ?? _day),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(56),
                    ),
                    onPressed: _pickTime,
                    icon: const Icon(Icons.schedule),
                    label: Text(formatMinutes(_minutes)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notes,
              minLines: 1,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Notes (optional)'),
            ),
            const SizedBox(height: 20),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              onPressed: _save,
              child: Text(widget.item == null ? 'Add to plan' : 'Save changes'),
            ),
          ],
        ),
      ),
    );
  }
}
