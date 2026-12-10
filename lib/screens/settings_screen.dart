import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/trip_repository.dart';
import '../services/currency_service.dart';
import '../state/trip_store.dart';
import '../widgets/common.dart';
import '../widgets/fare_token_dialog.dart';

const repoUrl = 'https://github.com/vaibhavhariramani/Travel-Buddy-App';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _editName(BuildContext context, TripStore store) async {
    final controller = TextEditingController(text: store.yourName);
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Your name'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (name != null) await store.setYourName(name);
  }

  Future<void> _export(BuildContext context, TripStore store) async {
    await Clipboard.setData(ClipboardData(text: store.exportTrips()));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Backup copied. Paste it into a note or file to keep it safe.',
          ),
        ),
      );
    }
  }

  Future<void> _import(BuildContext context, TripStore store) async {
    final controller = TextEditingController();
    final messenger = ScaffoldMessenger.of(context);
    final text = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restore backup'),
        content: TextField(
          controller: controller,
          maxLines: 6,
          decoration: const InputDecoration(
            hintText: 'Paste your Travel Buddy backup here',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
    if (text == null || text.trim().isEmpty) return;
    try {
      final trips = TripRepository.decodeTrips(text.trim());
      final added = await store.importTrips(trips);
      messenger.showSnackBar(
        SnackBar(content: Text('Restored ${trips.length} trips ($added new)')),
      );
    } on FormatException catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('That does not look like a backup: ${e.message}'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<TripStore>();
    final theme = Theme.of(context);

    Widget section(String title, List<Widget> children) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Text(
              title,
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
          ),
          Card(child: Column(children: children)),
        ],
      ),
    );

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
          children: [
            Text(
              'Settings',
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 16),
            section('You', [
              ListTile(
                leading: PersonAvatar(store.yourName),
                title: Text(store.yourName),
                subtitle: const Text('Used for new trips and the greeting'),
                trailing: const Icon(Icons.edit_outlined),
                onTap: () => _editName(context, store),
              ),
              ListTile(
                leading: const Icon(Icons.payments_outlined),
                title: const Text('Home currency'),
                subtitle: Text(
                  supportedCurrencies[store.homeCurrency] ?? store.homeCurrency,
                ),
                trailing: DropdownButton<String>(
                  value: store.homeCurrency,
                  underline: const SizedBox.shrink(),
                  items: [
                    for (final code in supportedCurrencies.keys)
                      DropdownMenuItem(value: code, child: Text(code)),
                  ],
                  onChanged: (v) => v == null ? null : store.setHomeCurrency(v),
                ),
              ),
            ]),
            section('Deals', [
              ListTile(
                leading: const Icon(Icons.flight_class_outlined),
                title: const Text('Live flight fares'),
                subtitle: Text(
                  store.hasFareToken
                      ? 'Travelpayouts token saved'
                      : 'Add a free Travelpayouts token to see real fares',
                ),
                trailing: Icon(
                  store.hasFareToken ? Icons.check_circle : Icons.chevron_right,
                  color: store.hasFareToken ? const Color(0xFF2A9D8F) : null,
                ),
                onTap: () => showFareTokenDialog(context),
              ),
            ]),
            section('Appearance', [
              Padding(
                padding: const EdgeInsets.all(16),
                child: SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(
                      value: ThemeMode.system,
                      icon: Icon(Icons.brightness_auto),
                      label: Text('System'),
                    ),
                    ButtonSegment(
                      value: ThemeMode.light,
                      icon: Icon(Icons.light_mode),
                      label: Text('Light'),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      icon: Icon(Icons.dark_mode),
                      label: Text('Dark'),
                    ),
                  ],
                  selected: {store.themeMode},
                  onSelectionChanged: (s) => store.setThemeMode(s.first),
                ),
              ),
            ]),
            section('Your data', [
              const ListTile(
                leading: Icon(Icons.lock_outline),
                title: Text('Private by design'),
                subtitle: Text(
                  'Trips stay on this device. No account, no tracking, no ads.',
                ),
              ),
              ListTile(
                leading: const Icon(Icons.auto_awesome),
                title: const Text('Add a sample trip'),
                onTap: () async {
                  await store.addSampleTrip();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Sample trip added to Trips'),
                      ),
                    );
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.upload_outlined),
                title: const Text('Back up trips'),
                subtitle: const Text('Copies all trips as text'),
                onTap: () => _export(context, store),
              ),
              ListTile(
                leading: const Icon(Icons.download_outlined),
                title: const Text('Restore from backup'),
                onTap: () => _import(context, store),
              ),
              ListTile(
                leading: Icon(
                  Icons.delete_forever_outlined,
                  color: theme.colorScheme.error,
                ),
                title: Text(
                  'Delete all trips',
                  style: TextStyle(color: theme.colorScheme.error),
                ),
                onTap: () async {
                  if (await confirm(
                    context,
                    title: 'Delete all trips?',
                    message: 'This removes every trip from this device. Back up first if unsure.',
                  )) {
                    await store.deleteAll();
                  }
                },
              ),
            ]),
            section('About', [
              ListTile(
                leading: Image.asset(
                  'assets/branding/logo.png',
                  width: 36,
                  height: 36,
                ),
                title: const Text('Travel Buddy'),
                subtitle: const Text(
                  'Free and open source under the MIT license',
                ),
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: 'Travel Buddy',
                  applicationIcon: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Image.asset(
                      'assets/branding/logo.png',
                      width: 64,
                      height: 64,
                    ),
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.code),
                title: const Text('Source code & issues'),
                subtitle: const Text(repoUrl),
                trailing: const Icon(Icons.copy, size: 18),
                onTap: () async {
                  await Clipboard.setData(const ClipboardData(text: repoUrl));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Link copied')),
                    );
                  }
                },
              ),
            ]),
          ],
        ),
      ),
    );
  }
}
