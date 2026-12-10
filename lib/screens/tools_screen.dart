import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../services/currency_service.dart';
import '../state/trip_store.dart';
import '../utils/format.dart';

/// Handy travel calculators: currency converter and bill splitter.
class ToolsScreen extends StatelessWidget {
  const ToolsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
          children: [
            Text(
              'Travel tools',
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 16),
            const CurrencyConverterCard(),
            const SizedBox(height: 16),
            const BillSplitterCard(),
          ],
        ),
      ),
    );
  }
}

class CurrencyConverterCard extends StatefulWidget {
  const CurrencyConverterCard({super.key});

  @override
  State<CurrencyConverterCard> createState() => _CurrencyConverterCardState();
}

class _CurrencyConverterCardState extends State<CurrencyConverterCard> {
  final _amount = TextEditingController(text: '100');
  late String _from = context.read<TripStore>().homeCurrency;
  late String _to = _from == 'EUR' ? 'USD' : 'EUR';
  ExchangeRates? _rates;
  String? _error;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rates = await context.read<CurrencyService>().latest(_from);
      if (!mounted) return;
      setState(() => _rates = rates);
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _error =
            'Could not load rates. Check your connection and try again.',
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _swap() {
    setState(() {
      final t = _from;
      _from = _to;
      _to = t;
      _rates = null;
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final amount = double.tryParse(_amount.text.replaceAll(',', '')) ?? 0;
    final rates = _rates;
    double? result;
    if (rates != null && rates.base == _from) {
      try {
        result = rates.convert(amount, _to);
      } catch (_) {
        result = null;
      }
    }

    DropdownButtonFormField<String> picker(
      String value,
      ValueChanged<String> onChanged,
    ) => DropdownButtonFormField<String>(
      initialValue: value,
      key: ValueKey(value),
      isExpanded: true,
      decoration: const InputDecoration(isDense: true),
      items: [
        for (final e in supportedCurrencies.entries)
          DropdownMenuItem(
            value: e.key,
            child: Text(
              '${e.key} · ${e.value}',
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: (v) => v == null ? null : onChanged(v),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.currency_exchange),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Currency converter',
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (_loading)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  IconButton(
                    onPressed: _load,
                    icon: const Icon(Icons.refresh),
                    tooltip: 'Refresh rates',
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(labelText: 'Amount'),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: picker(_from, (v) {
                    setState(() {
                      _from = v;
                      _rates = null;
                    });
                    _load();
                  }),
                ),
                IconButton(
                  onPressed: _swap,
                  icon: const Icon(Icons.swap_horiz),
                  tooltip: 'Swap',
                ),
                Expanded(child: picker(_to, (v) => setState(() => _to = v))),
              ],
            ),
            const SizedBox(height: 16),
            if (_error != null)
              Text(_error!, style: TextStyle(color: theme.colorScheme.error))
            else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      result == null ? '…' : formatMoney(result, _to),
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                    if (rates != null &&
                        rates.base == _from &&
                        rates.rates[_to] != null)
                      Text(
                        '1 $_from = ${rates.rates[_to]!.toStringAsFixed(4)} $_to · '
                        '${rates.fromCache ? 'offline, ' : ''}ECB rate ${rates.date}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onPrimaryContainer,
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class BillSplitterCard extends StatefulWidget {
  const BillSplitterCard({super.key});

  @override
  State<BillSplitterCard> createState() => _BillSplitterCardState();
}

class _BillSplitterCardState extends State<BillSplitterCard> {
  final _bill = TextEditingController(text: '120');
  double _tip = 10;
  int _people = 4;

  @override
  void dispose() {
    _bill.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currency = context.watch<TripStore>().homeCurrency;
    final bill = double.tryParse(_bill.text.replaceAll(',', '')) ?? 0;
    final tip = bill * _tip / 100;
    final each = (bill + tip) / _people;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.calculate_outlined),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Bill & tip splitter',
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _bill,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: 'Bill',
                suffixText: currency,
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            Text('Tip ${_tip.round()}%', style: theme.textTheme.labelLarge),
            Slider(
              value: _tip,
              max: 30,
              divisions: 30,
              label: '${_tip.round()}%',
              onChanged: (v) => setState(() => _tip = v),
            ),
            Row(
              children: [
                Text('People', style: theme.textTheme.labelLarge),
                const Spacer(),
                IconButton.filledTonal(
                  onPressed: _people > 1
                      ? () => setState(() => _people--)
                      : null,
                  icon: const Icon(Icons.remove),
                  tooltip: 'Fewer people',
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text('$_people', style: theme.textTheme.titleLarge),
                ),
                IconButton.filledTonal(
                  onPressed: () => setState(() => _people++),
                  icon: const Icon(Icons.add),
                  tooltip: 'More people',
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.secondaryContainer,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${formatMoney(each, currency)} each',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'Tip ${formatMoney(tip, currency)} · total ${formatMoney(bill + tip, currency)}',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
