import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'data/trip_repository.dart';
import 'screens/shell_screen.dart';
import 'services/currency_service.dart';
import 'services/fare_service.dart';
import 'state/trip_store.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final repository = await TripRepository.create();
  runApp(TravelBuddyApp(store: TripStore(repository)));
}

class TravelBuddyApp extends StatelessWidget {
  const TravelBuddyApp({
    super.key,
    required this.store,
    this.currencyService,
    this.fareService,
  });

  final TripStore store;
  final CurrencyService? currencyService;
  final FareService? fareService;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: store),
        Provider<CurrencyService>(
          create: (_) => currencyService ?? CurrencyService(),
        ),
        Provider<FareService>(create: (_) => fareService ?? FareService()),
      ],
      child: Consumer<TripStore>(
        builder: (context, store, _) => MaterialApp(
          title: 'Travel Buddy',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          themeMode: store.themeMode,
          home: const ShellScreen(),
        ),
      ),
    );
  }
}
