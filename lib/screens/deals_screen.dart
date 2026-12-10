import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/deal_links.dart';
import '../services/fare_service.dart';
import '../state/trip_store.dart';
import '../utils/format.dart';
import '../widgets/fare_token_dialog.dart';

/// Hunts for the cheapest flights, stays, trains and buses.
///
/// Flight prices are real recent fares from the Travelpayouts Data API.
/// Every mode also links to trusted comparison sites with the search
/// pre-filled, so the user can confirm and book the cheapest genuine offer.
class DealsScreen extends StatefulWidget {
  const DealsScreen({super.key, this.initial, this.showBack = false});

  /// Optional starting search, e.g. from a trip.
  final DealQuery? initial;
  final bool showBack;

  @override
  State<DealsScreen> createState() => _DealsScreenState();
}

class _DealsScreenState extends State<DealsScreen> {
  DealMode _mode = DealMode.flights;
  Place? _from;
  Place? _to;
  late final TextEditingController _fromText;
  late final TextEditingController _toText;
  late DateTime _depart;
  DateTime? _return;
  int _travellers = 1;
  bool _directOnly = false;

  DealQuery? _query;
  Future<List<FlightFare>>? _fares;
  Future<Map<DateTime, FlightFare>>? _calendar;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    final today = DateTime.now();
    _fromText = TextEditingController(text: initial?.fromCity ?? '');
    _toText = TextEditingController(text: initial?.toCity ?? '');
    _depart =
        initial?.depart ??
        DateTime(
          today.year,
          today.month,
          today.day,
        ).add(const Duration(days: 21));
    _return = initial?.returnDate;
    _travellers = initial?.travellers ?? 1;
    if (initial?.toCode != null) {
      _to = Place(
        code: initial!.toCode!,
        name: initial.toCity,
        countryName: '',
        type: 'city',
      );
    }
  }

  @override
  void dispose() {
    _fromText.dispose();
    _toText.dispose();
    super.dispose();
  }

  String get _fromCity => _from?.city ?? _fromText.text.trim();
  String get _toCity => _to?.city ?? _toText.text.trim();

  Future<void> _pickDate({required bool isReturn}) async {
    final first = isReturn ? _depart : DateTime.now();
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(first.year, first.month, first.day),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDate: isReturn
          ? (_return ?? _depart.add(const Duration(days: 4)))
          : _depart,
    );
    if (picked == null) return;
    setState(() {
      if (isReturn) {
        _return = picked;
      } else {
        _depart = picked;
        if (_return != null && _return!.isBefore(picked)) _return = null;
      }
    });
  }

  /// Resolves typed city names to IATA codes when no suggestion was picked.
  Future<Place?> _resolve(Place? picked, String text) async {
    if (picked != null || text.isEmpty) return picked;
    try {
      final places = await context.read<FareService>().searchPlaces(text);
      return places.isEmpty ? null : places.first;
    } catch (_) {
      return null;
    }
  }

  Future<void> _search() async {
    FocusScope.of(context).unfocus();
    if (_mode == DealMode.flights) {
      final from = await _resolve(_from, _fromText.text.trim());
      final to = await _resolve(_to, _toText.text.trim());
      if (!mounted) return;
      _from = from;
      _to = to;
    }
    final needsFrom = _mode != DealMode.stays;
    if ((needsFrom && _fromCity.isEmpty) || _toCity.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            needsFrom ? 'Enter where from and where to' : 'Enter a destination',
          ),
        ),
      );
      return;
    }
    final store = context.read<TripStore>();
    final fares = context.read<FareService>();
    final query = DealQuery(
      fromCity: _fromCity,
      toCity: _toCity,
      fromCode: _from?.code,
      toCode: _to?.code,
      depart: _depart,
      returnDate: _return,
      travellers: _travellers,
    );
    setState(() {
      _query = query;
      _fares = null;
      _calendar = null;
      if (_mode == DealMode.flights &&
          query.fromCode != null &&
          query.toCode != null) {
        final day = DateFormat('yyyy-MM-dd');
        _fares = fares.cheapestFares(
          token: store.fareToken,
          origin: query.fromCode!,
          destination: query.toCode!,
          departure: day.format(_depart),
          returnDate: _return == null ? null : day.format(_return!),
          currency: store.homeCurrency,
          directOnly: _directOnly,
        );
        _calendar = fares.fareCalendar(
          token: store.fareToken,
          origin: query.fromCode!,
          destination: query.toCode!,
          month: DateFormat('yyyy-MM').format(_depart),
          currency: store.homeCurrency,
        );
      }
    });
  }

  Future<void> _open(Uri uri) async {
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not open ${uri.host}')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final store = context.watch<TripStore>();
    final query = _query;

    return Scaffold(
      appBar: widget.showBack ? AppBar(title: const Text('Find deals')) : null,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
          children: [
            if (!widget.showBack) ...[
              Text(
                'Deal hunter',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
            ],
            Text(
              'Find the cheapest flights, stays, trains and buses, then compare them across trusted sites.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            SegmentedButton<DealMode>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: DealMode.flights,
                  label: Text('✈️ Flights'),
                ),
                ButtonSegment(value: DealMode.stays, label: Text('🏨 Stays')),
                ButtonSegment(
                  value: DealMode.ground,
                  label: Text('🚆 Train & bus'),
                ),
              ],
              selected: {_mode},
              onSelectionChanged: (s) => setState(() {
                _mode = s.first;
                _query = null;
              }),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    if (_mode != DealMode.stays) ...[
                      PlaceField(
                        key: const ValueKey('from'),
                        controller: _fromText,
                        label: 'From',
                        icon: Icons.flight_takeoff,
                        onSelected: (p) => setState(() => _from = p),
                        onEdited: () => _from = null,
                      ),
                      const SizedBox(height: 12),
                    ],
                    PlaceField(
                      key: const ValueKey('to'),
                      controller: _toText,
                      label: _mode == DealMode.stays ? 'Destination' : 'To',
                      icon: _mode == DealMode.stays
                          ? Icons.location_city
                          : Icons.flight_land,
                      onSelected: (p) => setState(() => _to = p),
                      onEdited: () => _to = null,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _DateButton(
                            label: _mode == DealMode.stays
                                ? 'Check-in'
                                : 'Depart',
                            date: _depart,
                            onTap: () => _pickDate(isReturn: false),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _DateButton(
                            label: _mode == DealMode.stays
                                ? 'Check-out'
                                : 'Return',
                            date: _return,
                            placeholder: _mode == DealMode.stays
                                ? 'Next day'
                                : 'One way',
                            onTap: () => _pickDate(isReturn: true),
                            onClear: _return == null
                                ? null
                                : () => setState(() => _return = null),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.group_outlined, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          _travellers == 1
                              ? '1 traveller'
                              : '$_travellers travellers',
                        ),
                        const Spacer(),
                        IconButton(
                          onPressed: _travellers > 1
                              ? () => setState(() => _travellers--)
                              : null,
                          icon: const Icon(Icons.remove_circle_outline),
                          tooltip: 'Fewer travellers',
                        ),
                        IconButton(
                          onPressed: _travellers < 9
                              ? () => setState(() => _travellers++)
                              : null,
                          icon: const Icon(Icons.add_circle_outline),
                          tooltip: 'More travellers',
                        ),
                      ],
                    ),
                    if (_mode == DealMode.flights)
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        title: const Text('Direct flights only'),
                        value: _directOnly,
                        onChanged: (v) => setState(() => _directOnly = v),
                      ),
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
                      onPressed: _search,
                      icon: const Icon(Icons.travel_explore),
                      label: const Text('Find the cheapest'),
                    ),
                  ],
                ),
              ),
            ),
            if (query != null) ...[
              if (_mode == DealMode.flights) ...[
                const SizedBox(height: 24),
                _LiveFares(
                  query: query,
                  fares: _fares,
                  calendar: _calendar,
                  hasToken: store.hasFareToken,
                  onOpen: _open,
                  onPickDay: (day) {
                    setState(() => _depart = day);
                    unawaited(_search());
                  },
                ),
              ],
              const SizedBox(height: 24),
              _CompareList(query: query, mode: _mode, onOpen: _open),
              const SizedBox(height: 16),
              Text(
                _mode == DealMode.flights
                    ? 'Travel Buddy never makes up prices. Live fares are real fares travellers '
                          'found in the last 48 hours and can change. The sites below show their own '
                          'live prices. Always confirm the final price before you pay.'
                    : 'Travel Buddy never makes up prices. Each site below shows its own live '
                          'prices for your search. Always confirm the final price before you pay.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Text field with city / airport suggestions (IATA codes for flights).
class PlaceField extends StatefulWidget {
  const PlaceField({
    super.key,
    required this.controller,
    required this.label,
    required this.icon,
    required this.onSelected,
    required this.onEdited,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final ValueChanged<Place> onSelected;
  final VoidCallback onEdited;

  @override
  State<PlaceField> createState() => _PlaceFieldState();
}

class _PlaceFieldState extends State<PlaceField> {
  Timer? _debounce;
  List<Place> _suggestions = const [];
  bool _selecting = false;
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (_focus.hasFocus) return;
      // Give a tap on a suggestion time to land before hiding the list.
      Future.delayed(const Duration(milliseconds: 250), () {
        if (mounted && !_focus.hasFocus) {
          _debounce?.cancel();
          setState(() => _suggestions = const []);
        }
      });
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _focus.dispose();
    super.dispose();
  }

  void _onChanged(String text) {
    if (_selecting) return;
    widget.onEdited();
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      try {
        final places = await context.read<FareService>().searchPlaces(text);
        if (mounted && _focus.hasFocus) setState(() => _suggestions = places);
      } catch (_) {
        if (mounted) setState(() => _suggestions = const []);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TextField(
          controller: widget.controller,
          focusNode: _focus,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            labelText: widget.label,
            hintText: 'City or airport',
            prefixIcon: Icon(widget.icon),
          ),
          onChanged: _onChanged,
        ),
        if (_suggestions.isNotEmpty)
          Material(
            elevation: 2,
            borderRadius: BorderRadius.circular(12),
            child: Column(
              children: [
                for (final p in _suggestions.take(5))
                  ListTile(
                    dense: true,
                    leading: Icon(
                      p.type == 'airport'
                          ? Icons.local_airport
                          : Icons.location_city,
                    ),
                    title: Text(
                      p.type == 'airport'
                          ? p.name
                          : '${p.name}, ${p.countryName}',
                    ),
                    trailing: Text(
                      p.code,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    onTap: () {
                      _selecting = true;
                      widget.controller.text = p.type == 'airport'
                          ? '${p.city} (${p.code})'
                          : p.name;
                      _selecting = false;
                      widget.onSelected(p);
                      setState(() => _suggestions = const []);
                    },
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _DateButton extends StatelessWidget {
  const _DateButton({
    required this.label,
    required this.date,
    required this.onTap,
    this.placeholder = '',
    this.onClear,
  });

  final String label;
  final DateTime? date;
  final String placeholder;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: const Icon(Icons.event),
          suffixIcon: onClear == null
              ? null
              : IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: onClear,
                  tooltip: 'Clear',
                ),
        ),
        child: Text(
          date == null ? placeholder : DateFormat.MMMd().format(date!),
          style: date == null
              ? TextStyle(color: theme.colorScheme.onSurfaceVariant)
              : null,
        ),
      ),
    );
  }
}

class _LiveFares extends StatelessWidget {
  const _LiveFares({
    required this.query,
    required this.fares,
    required this.calendar,
    required this.hasToken,
    required this.onOpen,
    required this.onPickDay,
  });

  final DealQuery query;
  final Future<List<FlightFare>>? fares;
  final Future<Map<DateTime, FlightFare>>? calendar;
  final bool hasToken;
  final ValueChanged<Uri> onOpen;
  final ValueChanged<DateTime> onPickDay;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget info(IconData icon, String text, {Widget? action}) => Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(child: Text(text)),
            ?action,
          ],
        ),
      ),
    );

    final header = Text(
      'Live fares',
      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
    );

    if (query.fromCode == null || query.toCode == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          header,
          const SizedBox(height: 8),
          info(
            Icons.info_outline,
            'We could not match these places to airports. Pick them from the suggestions to see live fares and more flight sites.',
          ),
        ],
      );
    }
    if (kIsWeb) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          header,
          const SizedBox(height: 8),
          info(
            Icons.phone_android,
            'Live fares are available in the Android, iOS and desktop apps. Use the comparison sites below on the web.',
          ),
        ],
      );
    }
    if (!hasToken) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          header,
          const SizedBox(height: 8),
          info(
            Icons.key,
            'Add your free Travelpayouts token to see real fares here.',
            action: TextButton(
              onPressed: () => showFareTokenDialog(context),
              child: const Text('Add'),
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: header),
            Text('found in the last 48 h', style: theme.textTheme.bodySmall),
          ],
        ),
        const SizedBox(height: 8),
        FutureBuilder<Map<DateTime, FlightFare>>(
          future: calendar,
          builder: (context, snap) {
            final days = snap.data;
            if (days == null || days.isEmpty) return const SizedBox.shrink();
            final sorted = days.entries.toList()
              ..sort((a, b) => a.key.compareTo(b.key));
            final cheapest = days.values
                .map((f) => f.price)
                .reduce((a, b) => a < b ? a : b);
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Cheapest days in ${DateFormat.MMMM().format(query.depart)}',
                    style: theme.textTheme.labelLarge,
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 66,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: sorted.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, i) {
                        final e = sorted[i];
                        final best = e.value.price == cheapest;
                        return ActionChip(
                          backgroundColor: best
                              ? const Color(0xFF2A9D8F)
                              : null,
                          labelStyle: best
                              ? const TextStyle(color: Colors.white)
                              : null,
                          label: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                DateFormat.MMMd().format(e.key),
                                style: const TextStyle(fontSize: 11),
                              ),
                              Text(
                                formatMoney(
                                  e.value.price,
                                  e.value.currency,
                                  compact: true,
                                ),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          onPressed: () => onPickDay(e.key),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        FutureBuilder<List<FlightFare>>(
          future: fares,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (snap.hasError) {
              return info(Icons.error_outline, snap.error.toString());
            }
            final list = snap.data ?? const [];
            if (list.isEmpty) {
              return info(
                Icons.search_off,
                'No recent fares for these dates. Try nearby days above or the comparison sites below.',
              );
            }
            return Card(
              child: Column(
                children: [
                  for (var i = 0; i < list.length && i < 10; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    _FareTile(fare: list[i], cheapest: i == 0, onOpen: onOpen),
                  ],
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _FareTile extends StatelessWidget {
  const _FareTile({
    required this.fare,
    required this.cheapest,
    required this.onOpen,
  });

  final FlightFare fare;
  final bool cheapest;
  final ValueChanged<Uri> onOpen;

  String _stops(int n) => n == 0 ? 'Direct' : '$n stop${n == 1 ? '' : 's'}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final when = DateFormat.MMMEd().add_jm().format(fare.departureAt.toLocal());
    final back = fare.returnAt == null
        ? ''
        : ' · back ${DateFormat.MMMd().format(fare.returnAt!)}';
    final duration = fare.durationMinutes == null
        ? ''
        : ' · ${fare.durationMinutes! ~/ 60}h ${fare.durationMinutes! % 60}m';
    return ListTile(
      onTap: () => onOpen(fare.bookingUri()),
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.network(
          'https://pics.avs.io/64/64/${fare.airline ?? ''}.png',
          width: 36,
          height: 36,
          errorBuilder: (_, _, _) => const Icon(Icons.flight, size: 30),
        ),
      ),
      title: Row(
        children: [
          Text(
            formatMoney(fare.price, fare.currency),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 8),
          if (cheapest)
            const _Badge('Cheapest', Color(0xFF2A9D8F))
          else if (fare.isDirect)
            const _Badge('Direct', Color(0xFF0B6E99)),
        ],
      ),
      subtitle: Text(
        '${fare.airline ?? ''} ${fare.origin}→${fare.destination} · $when$back\n'
        '${_stops(fare.transfers)}$duration',
      ),
      isThreeLine: true,
      trailing: const Icon(Icons.open_in_new, size: 18),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.text, this.color);
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(
      text,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 11,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class _CompareList extends StatelessWidget {
  const _CompareList({
    required this.query,
    required this.mode,
    required this.onOpen,
  });

  final DealQuery query;
  final DealMode mode;
  final ValueChanged<Uri> onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final providers = providersFor(mode)
        .where((p) => p.supports(query))
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Compare prices on',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Each opens with your search filled in. Check two or three to be sure you have the lowest price.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              for (var i = 0; i < providers.length; i++) ...[
                if (i > 0) const Divider(height: 1, indent: 72),
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: theme.colorScheme.primaryContainer,
                    child: Text(
                      providers[i].name.characters.first.toUpperCase(),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                  title: Text(
                    providers[i].name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${providers[i].tagline} · ${providers[i].region}'
                    '${providers[i].prefilled ? '' : ' · enter your route there'}',
                  ),
                  trailing: const Icon(Icons.open_in_new, size: 18),
                  onTap: () => onOpen(providers[i].build(query)),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
