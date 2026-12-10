import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/packing_templates.dart';
import '../../models/packing_item.dart';
import '../../models/trip.dart';
import '../../state/trip_store.dart';

/// Checklist of things to pack, grouped by category, with templates.
class PackingTab extends StatefulWidget {
  const PackingTab({super.key, required this.trip});

  final Trip trip;

  @override
  State<PackingTab> createState() => _PackingTabState();
}

class _PackingTabState extends State<PackingTab> {
  final _controller = TextEditingController();
  String _category = 'Essentials';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    await context.read<TripStore>().addPackingItem(
      widget.trip,
      _controller.text,
      _category,
    );
    _controller.clear();
  }

  Future<void> _templates() async {
    final store = context.read<TripStore>();
    final messenger = ScaffoldMessenger.of(context);
    final template = await showModalBottomSheet<PackingTemplate>(
      context: context,
      showDragHandle: true,
      builder: (context) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text(
              'Add a packing list',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ),
          for (final t in packingTemplates)
            ListTile(
              leading: Text(t.emoji, style: const TextStyle(fontSize: 28)),
              title: Text(t.name),
              subtitle: Text(
                '${t.items.values.fold<int>(0, (s, l) => s + l.length)} items · '
                '${t.items.keys.join(', ')}',
              ),
              onTap: () => Navigator.pop(context, t),
            ),
        ],
      ),
    );
    if (template == null) return;
    final added = await store.applyTemplate(widget.trip, template);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          added == 0
              ? 'Everything from ${template.name} is already on your list'
              : 'Added $added items',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final trip = widget.trip;
    final theme = Theme.of(context);
    final store = context.read<TripStore>();
    final categories = <String, List<PackingItem>>{};
    for (final item in trip.packing) {
      categories.putIfAbsent(item.category, () => []).add(item);
    }
    final categoryNames = {
      'Essentials',
      ...categories.keys,
      'Documents',
      'Clothes',
      'Tech',
      'Toiletries',
    };

    return ListView(
      key: const PageStorageKey('packing'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                SizedBox(
                  width: 64,
                  height: 64,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CircularProgressIndicator(
                        value: trip.packingProgress,
                        strokeWidth: 7,
                        backgroundColor:
                            theme.colorScheme.surfaceContainerHighest,
                        color: const Color(0xFF2A9D8F),
                      ),
                      Center(
                        child: Text(
                          '${(trip.packingProgress * 100).round()}%',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        trip.packing.isEmpty
                            ? 'Start your list'
                            : trip.packedCount == trip.packing.length
                            ? 'All packed! 🎉'
                            : '${trip.packing.length - trip.packedCount} left to pack',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${trip.packedCount} of ${trip.packing.length} items',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (v) {
                    if (v == 'template') _templates();
                    if (v == 'reset') store.resetPacking(trip);
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'template',
                      child: Text('Add from template'),
                    ),
                    PopupMenuItem(
                      value: 'reset',
                      child: Text('Unpack everything'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                textCapitalization: TextCapitalization.sentences,
                onSubmitted: (_) => _add(),
                decoration: const InputDecoration(
                  hintText: 'Add an item',
                  prefixIcon: Icon(Icons.add),
                ),
              ),
            ),
            const SizedBox(width: 8),
            DropdownButton<String>(
              value: _category,
              underline: const SizedBox.shrink(),
              borderRadius: BorderRadius.circular(12),
              items: [
                for (final c in categoryNames)
                  DropdownMenuItem(value: c, child: Text(c)),
              ],
              onChanged: (v) => setState(() => _category = v ?? _category),
            ),
          ],
        ),
        if (trip.packing.isEmpty) ...[
          const SizedBox(height: 24),
          Center(
            child: FilledButton.tonalIcon(
              onPressed: _templates,
              icon: const Icon(Icons.auto_awesome),
              label: const Text('Start from a template'),
            ),
          ),
        ],
        for (final entry in categories.entries) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
            child: Text(
              '${entry.key}  ·  ${entry.value.where((i) => i.packed).length}/${entry.value.length}',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Card(
            child: Column(
              children: [
                for (final item in entry.value)
                  Dismissible(
                    key: ValueKey(item.id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      color: theme.colorScheme.errorContainer,
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      child: const Icon(Icons.delete),
                    ),
                    onDismissed: (_) => store.deletePackingItem(trip, item),
                    child: CheckboxListTile(
                      value: item.packed,
                      onChanged: (_) => store.togglePacked(trip, item),
                      controlAffinity: ListTileControlAffinity.leading,
                      title: Text(
                        item.name,
                        style: TextStyle(
                          decoration: item.packed
                              ? TextDecoration.lineThrough
                              : null,
                          color: item.packed
                              ? theme.colorScheme.onSurfaceVariant
                              : null,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
        if (trip.packing.isNotEmpty) ...[
          const SizedBox(height: 16),
          Center(
            child: TextButton.icon(
              onPressed: _templates,
              icon: const Icon(Icons.playlist_add),
              label: const Text('Add from a template'),
            ),
          ),
        ],
      ],
    );
  }
}
