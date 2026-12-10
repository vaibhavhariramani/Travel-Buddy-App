import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/trip.dart';
import '../../services/currency_service.dart';
import '../../state/trip_store.dart';
import '../../utils/format.dart';
import '../../utils/ids.dart';
import '../../widgets/common.dart';

const tripEmojis = [
  '✈️',
  '🏖️',
  '🏔️',
  '🏙️',
  '🏕️',
  '🚗',
  '🚆',
  '🛳️',
  '🎒',
  '🌴',
  '🗽',
  '🗼',
  '🏯',
  '🇵🇹',
  '🇯🇵',
  '🇮🇳',
];
const tripColors = [
  0xFF0B6E99,
  0xFFE76F51,
  0xFF2A9D8F,
  0xFF8E7DBE,
  0xFFE9A23B,
  0xFFD1495B,
  0xFF3D5A80,
  0xFF264653,
];

/// Create a new trip, or edit an existing one when [trip] is given.
class TripFormScreen extends StatefulWidget {
  const TripFormScreen({super.key, this.trip});

  final Trip? trip;

  @override
  State<TripFormScreen> createState() => _TripFormScreenState();
}

class _TripFormScreenState extends State<TripFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _destination;
  late final TextEditingController _budget;
  late final TextEditingController _notes;
  final _newTraveller = TextEditingController();
  late DateTimeRange _dates;
  late String _currency;
  late String _emoji;
  late int _color;
  late List<String> _travellers;

  bool get _editing => widget.trip != null;

  @override
  void initState() {
    super.initState();
    final store = context.read<TripStore>();
    final trip = widget.trip;
    final today = DateTime.now();
    final start = DateTime(
      today.year,
      today.month,
      today.day,
    ).add(const Duration(days: 14));
    _name = TextEditingController(text: trip?.name ?? '');
    _destination = TextEditingController(text: trip?.destination ?? '');
    _budget = TextEditingController(
      text: trip == null || trip.budget == 0
          ? ''
          : trip.budget.toStringAsFixed(0),
    );
    _notes = TextEditingController(text: trip?.notes ?? '');
    _dates = trip == null
        ? DateTimeRange(start: start, end: start.add(const Duration(days: 4)))
        : DateTimeRange(start: trip.startDate, end: trip.endDate);
    _currency = trip?.currency ?? store.homeCurrency;
    _emoji = trip?.emoji ?? tripEmojis.first;
    _color = trip?.colorValue ?? tripColors.first;
    _travellers = [...?trip?.travellers];
    if (_travellers.isEmpty) _travellers.add(store.yourName);
  }

  @override
  void dispose() {
    for (final c in [_name, _destination, _budget, _notes, _newTraveller]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDates() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      initialDateRange: _dates,
    );
    if (range != null) setState(() => _dates = range);
  }

  void _addTraveller() {
    final name = _newTraveller.text.trim();
    if (name.isEmpty) return;
    if (_travellers.any((t) => t.toLowerCase() == name.toLowerCase())) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('$name is already on this trip')));
      return;
    }
    setState(() {
      _travellers.add(name);
      _newTraveller.clear();
    });
  }

  void _removeTraveller(String name) {
    final trip = widget.trip;
    if (trip != null &&
        context.read<TripStore>().travellerHasExpenses(trip, name)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$name has expenses on this trip. Remove those first.'),
        ),
      );
      return;
    }
    if (_travellers.length == 1) return;
    setState(() => _travellers.remove(name));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final store = context.read<TripStore>();
    final navigator = Navigator.of(context);
    final budget = double.tryParse(_budget.text.replaceAll(',', '')) ?? 0;

    if (_editing) {
      final trip = widget.trip!
        ..name = _name.text.trim()
        ..destination = _destination.text.trim()
        ..startDate = _dates.start
        ..endDate = _dates.end
        ..currency = _currency
        ..budget = budget
        ..emoji = _emoji
        ..colorValue = _color
        ..notes = _notes.text.trim()
        ..travellers = _travellers;
      // Keep plan items inside the (possibly shorter) trip.
      for (final item in trip.itinerary) {
        if (item.dayIndex >= trip.dayCount) item.dayIndex = trip.dayCount - 1;
      }
      await store.updateTrip(trip);
      navigator.pop(trip);
    } else {
      final trip = await store.addTrip(
        Trip(
          id: newId(),
          name: _name.text.trim(),
          destination: _destination.text.trim(),
          startDate: _dates.start,
          endDate: _dates.end,
          currency: _currency,
          travellers: _travellers,
          budget: budget,
          emoji: _emoji,
          colorValue: _color,
          notes: _notes.text.trim(),
        ),
      );
      navigator.pop(trip);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final days = _dates.end.difference(_dates.start).inDays + 1;

    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? 'Edit trip' : 'New trip'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton(onPressed: _save, child: const Text('Save')),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
          children: [
            Center(
              child: Container(
                width: 96,
                height: 96,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Color(_color),
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Text(_emoji, style: const TextStyle(fontSize: 48)),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final e in tripEmojis)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(e, style: const TextStyle(fontSize: 20)),
                        selected: e == _emoji,
                        onSelected: (_) => setState(() => _emoji = e),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              children: [
                for (final c in tripColors)
                  GestureDetector(
                    onTap: () => setState(() => _color = c),
                    child: CircleAvatar(
                      radius: 16,
                      backgroundColor: Color(c),
                      child: c == _color
                          ? const Icon(
                              Icons.check,
                              color: Colors.white,
                              size: 18,
                            )
                          : null,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Trip name',
                hintText: 'Summer in Lisbon',
                prefixIcon: Icon(Icons.edit_outlined),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Give your trip a name'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _destination,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Destination',
                hintText: 'City, country',
                prefixIcon: Icon(Icons.place_outlined),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Where are you going?'
                  : null,
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              tileColor: theme.colorScheme.surfaceContainerHighest.withValues(
                alpha: 0.5,
              ),
              leading: const Icon(Icons.date_range),
              title: Text(formatDateRange(_dates.start, _dates.end)),
              subtitle: Text('$days ${days == 1 ? 'day' : 'days'}'),
              trailing: const Icon(Icons.chevron_right),
              onTap: _pickDates,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: DropdownButtonFormField<String>(
                    initialValue: _currency,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Currency'),
                    items: [
                      for (final code in supportedCurrencies.keys)
                        DropdownMenuItem(value: code, child: Text(code)),
                    ],
                    onChanged: (v) =>
                        setState(() => _currency = v ?? _currency),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    controller: _budget,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Budget (optional)',
                      prefixIcon: Icon(Icons.savings_outlined),
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return null;
                      final n = double.tryParse(v.replaceAll(',', ''));
                      return n == null || n < 0 ? 'Enter a number' : null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text('Travellers', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in _travellers)
                  InputChip(
                    avatar: PersonAvatar(t, radius: 12),
                    label: Text(t),
                    onDeleted: _travellers.length > 1
                        ? () => _removeTraveller(t)
                        : null,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _newTraveller,
              textCapitalization: TextCapitalization.words,
              onSubmitted: (_) => _addTraveller(),
              decoration: InputDecoration(
                hintText: 'Add a travel buddy',
                prefixIcon: const Icon(Icons.person_add_alt),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.add_circle),
                  onPressed: _addTraveller,
                  tooltip: 'Add traveller',
                ),
              ),
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _notes,
              maxLines: 4,
              minLines: 2,
              decoration: const InputDecoration(
                labelText: 'Notes',
                hintText: 'Booking codes, tips, addresses…',
                alignLabelWithHint: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
