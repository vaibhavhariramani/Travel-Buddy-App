import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../state/trip_store.dart';

final travelpayoutsSignup = Uri.parse('https://www.travelpayouts.com/');

/// Lets the user paste their free Travelpayouts API token.
Future<void> showFareTokenDialog(BuildContext context) async {
  final store = context.read<TripStore>();
  final controller = TextEditingController(text: store.fareToken);
  final token = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Live flight fares'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Travel Buddy shows real fares that travellers found on Aviasales '
            'in the last 48 hours, using the free Travelpayouts Data API.\n\n'
            '1. Create a free Travelpayouts account.\n'
            '2. Copy your API token from Profile → API token.\n'
            '3. Paste it here. It stays on this device.',
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () => launchUrl(
              travelpayoutsSignup,
              mode: LaunchMode.externalApplication,
            ),
            icon: const Icon(Icons.open_in_new, size: 18),
            label: const Text('Open travelpayouts.com'),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            autocorrect: false,
            decoration: const InputDecoration(
              labelText: 'API token',
              prefixIcon: Icon(Icons.key),
            ),
          ),
        ],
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
  if (token != null) await store.setFareToken(token);
}
