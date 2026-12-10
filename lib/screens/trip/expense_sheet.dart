import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/expense.dart';
import '../../models/trip.dart';
import '../../state/trip_store.dart';
import '../../utils/format.dart';
import '../../utils/ids.dart';
import '../../widgets/common.dart';

Future<void> showExpenseSheet(
  BuildContext context,
  Trip trip, {
  Expense? expense,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => ChangeNotifierProvider.value(
      value: context.read<TripStore>(),
      child: _ExpenseSheet(trip: trip, expense: expense),
    ),
  );
}

class _ExpenseSheet extends StatefulWidget {
  const _ExpenseSheet({required this.trip, this.expense});

  final Trip trip;
  final Expense? expense;

  @override
  State<_ExpenseSheet> createState() => _ExpenseSheetState();
}

class _ExpenseSheetState extends State<_ExpenseSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.expense?.title ?? '');
  late final _amount = TextEditingController(
    text: widget.expense == null
        ? ''
        : widget.expense!.amount.toStringAsFixed(2),
  );
  late ExpenseCategory _category =
      widget.expense?.category ?? ExpenseCategory.food;
  late String _paidBy = widget.expense?.paidBy ?? widget.trip.travellers.first;
  late Set<String> _sharedBy = {...?widget.expense?.sharedBy};
  late DateTime _date = widget.expense?.date ?? _defaultDate();

  DateTime _defaultDate() {
    final now = DateTime.now();
    final trip = widget.trip;
    if (now.isBefore(trip.startDate)) return trip.startDate;
    if (now.isAfter(trip.endDate.add(const Duration(days: 1)))) {
      return trip.endDate;
    }
    return now;
  }

  @override
  void initState() {
    super.initState();
    if (_sharedBy.isEmpty) _sharedBy = {...widget.trip.travellers};
    if (!widget.trip.travellers.contains(_paidBy)) {
      _paidBy = widget.trip.travellers.first;
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    super.dispose();
  }

  double get _parsedAmount =>
      double.tryParse(_amount.text.replaceAll(',', '')) ?? 0;

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_sharedBy.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pick at least one person to split with')),
      );
      return;
    }
    final store = context.read<TripStore>();
    final navigator = Navigator.of(context);
    await store.upsertExpense(
      widget.trip,
      Expense(
        id: widget.expense?.id ?? newId(),
        title: _title.text.trim(),
        amount: _parsedAmount,
        paidBy: _paidBy,
        sharedBy: widget.trip.travellers.where(_sharedBy.contains).toList(),
        date: _date,
        category: _category,
      ),
    );
    navigator.pop();
  }

  Future<void> _delete() async {
    final store = context.read<TripStore>();
    final navigator = Navigator.of(context);
    if (await confirm(
      context,
      title: 'Delete expense?',
      message: '"${widget.expense!.title}" will be removed.',
    )) {
      await store.deleteExpense(widget.trip, widget.expense!);
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final trip = widget.trip;
    final each = _sharedBy.isEmpty ? 0.0 : _parsedAmount / _sharedBy.length;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Form(
        key: _formKey,
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.expense == null ? 'Add expense' : 'Edit expense',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (widget.expense != null)
                  IconButton(
                    onPressed: _delete,
                    icon: const Icon(Icons.delete_outline),
                    tooltip: 'Delete expense',
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _amount,
              autofocus: widget.expense == null,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
              decoration: InputDecoration(
                labelText: 'Amount',
                prefixText:
                    '${NumberFormat.simpleCurrency(name: trip.currency).currencySymbol} ',
              ),
              onChanged: (_) => setState(() {}),
              validator: (v) {
                final n = double.tryParse((v ?? '').replaceAll(',', ''));
                return n == null || n <= 0
                    ? 'Enter an amount above zero'
                    : null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'What for',
                hintText: 'Dinner, taxi, tickets…',
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Add a description' : null,
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in ExpenseCategory.values)
                  ChoiceChip(
                    avatar: Icon(c.icon, size: 18, color: c.color),
                    label: Text(c.label),
                    selected: c == _category,
                    onSelected: (_) => setState(() => _category = c),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _paidBy,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Paid by'),
                    items: [
                      for (final t in trip.travellers)
                        DropdownMenuItem(
                          value: t,
                          child: Row(
                            children: [
                              PersonAvatar(t, radius: 11),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(t, overflow: TextOverflow.ellipsis),
                              ),
                            ],
                          ),
                        ),
                    ],
                    onChanged: (v) => setState(() => _paidBy = v ?? _paidBy),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(56),
                    ),
                    onPressed: _pickDate,
                    icon: const Icon(Icons.event),
                    label: Text(DateFormat.MMMd().format(_date)),
                  ),
                ),
              ],
            ),
            if (trip.travellers.length > 1) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Text(
                    'Split equally between',
                    style: theme.textTheme.titleSmall,
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => setState(() {
                      _sharedBy = _sharedBy.length == trip.travellers.length
                          ? {_paidBy}
                          : {...trip.travellers};
                    }),
                    child: Text(
                      _sharedBy.length == trip.travellers.length
                          ? 'Only payer'
                          : 'Everyone',
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final t in trip.travellers)
                    FilterChip(
                      avatar: PersonAvatar(t, radius: 11),
                      label: Text(t),
                      selected: _sharedBy.contains(t),
                      onSelected: (on) => setState(
                        () => on ? _sharedBy.add(t) : _sharedBy.remove(t),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                _sharedBy.isEmpty
                    ? 'Nobody selected'
                    : '${formatMoney(each, trip.currency)} each',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 20),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              onPressed: _save,
              child: Text(
                widget.expense == null ? 'Add expense' : 'Save changes',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
