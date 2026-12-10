import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travel_buddy/data/trip_repository.dart';
import 'package:travel_buddy/main.dart';
import 'package:travel_buddy/services/currency_service.dart';
import 'package:travel_buddy/state/trip_store.dart';

Future<void> _pumpApp(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  final store = TripStore(await TripRepository.create());
  final currency = CurrencyService(
    client: MockClient(
      (_) async => http.Response(
        jsonEncode({
          'base': 'USD',
          'date': '2026-12-09',
          'rates': {'EUR': 0.9},
        }),
        200,
      ),
    ),
  );
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    TravelBuddyApp(store: store, currencyService: currency),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('first run shows the welcome screen', (tester) async {
    await _pumpApp(tester);
    expect(find.text('Where to next?'), findsOneWidget);
    expect(find.text('Plan a trip'), findsOneWidget);
  });

  testWidgets('sample trip opens and every tab renders', (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.text('Explore a sample trip'));
    await tester.pumpAndSettle();
    expect(find.text('Tram 28 ride'), findsNothing); // day 1 shown first
    expect(find.text('Fado dinner'), findsOneWidget);

    for (final tab in ['Expenses', 'Balances', 'Budget', 'Packing']) {
      await tester.tap(find.text(tab));
      await tester.pumpAndSettle();
    }
    expect(find.textContaining('left to pack'), findsOneWidget);

    await tester.tap(find.text('Balances'));
    await tester.pumpAndSettle();
    expect(find.text('Settle up'), findsOneWidget);
    expect(find.textContaining(' pays '), findsWidgets);
  });

  testWidgets('creating a trip from the form', (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.text('Plan a trip'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Trip name'),
      'Tokyo spring',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Destination'),
      'Tokyo, Japan',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Tokyo spring'), findsWidgets);
    expect(find.text('Nothing planned yet'), findsOneWidget);
  });

  testWidgets('tools tab converts currency', (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.text('Tools'));
    await tester.pumpAndSettle();
    expect(find.text('Currency converter'), findsOneWidget);
    expect(find.text('€90.00'), findsOneWidget);
  });
}
