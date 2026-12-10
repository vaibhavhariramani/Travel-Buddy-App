import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travel_buddy/data/trip_repository.dart';
import 'package:travel_buddy/main.dart';
import 'package:travel_buddy/services/fare_service.dart';
import 'package:travel_buddy/state/trip_store.dart';

FareService _fakeFares() => FareService(
  client: MockClient((request) async {
    if (request.url.path == '/places2') {
      final term = request.url.queryParameters['term']!.toLowerCase();
      final place = term.startsWith('dub')
          ? {
              'type': 'city',
              'code': 'DUB',
              'name': 'Dublin',
              'country_name': 'Ireland',
            }
          : {
              'type': 'city',
              'code': 'LIS',
              'name': 'Lisbon',
              'country_name': 'Portugal',
            };
      return http.Response(jsonEncode([place]), 200);
    }
    if (request.url.path == '/v1/prices/calendar') {
      return http.Response(jsonEncode({'success': true, 'data': {}}), 200);
    }
    return http.Response(
      jsonEncode({
        'success': true,
        'data': [
          {
            'origin': 'DUB',
            'destination': 'LIS',
            'price': 64,
            'airline': 'FR',
            'departure_at': '2027-01-10T06:00:00Z',
            'transfers': 0,
            'link': '/search/x',
          },
          {
            'origin': 'DUB',
            'destination': 'LIS',
            'price': 99,
            'airline': 'TP',
            'departure_at': '2027-01-10T09:00:00Z',
            'transfers': 1,
            'link': '/search/y',
          },
        ],
      }),
      200,
    );
  }),
);

void main() {
  testWidgets(
    'deal hunter shows real fares cheapest first and comparison sites',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'flutter.travel_buddy.travelpayouts_token': 'test-token',
        'flutter.travel_buddy.home_currency': 'EUR',
      });
      final store = TripStore(await TripRepository.create());
      tester.view.physicalSize = const Size(1080, 4000);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        TravelBuddyApp(store: store, fareService: _fakeFares()),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Deals'));
      await tester.pumpAndSettle();
      expect(find.text('Deal hunter'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextField, 'From'), 'Dub');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      await tester.tap(find.text('DUB'));
      await tester.pumpAndSettle();

      await tester.enterText(find.widgetWithText(TextField, 'To'), 'Lis');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      await tester.tap(find.text('LIS'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Find the cheapest'));
      await tester.pumpAndSettle();

      expect(find.text('€64.00'), findsOneWidget);
      expect(find.text('€99.00'), findsOneWidget);
      expect(find.text('Cheapest'), findsOneWidget);
      expect(find.text('Skyscanner'), findsOneWidget);
      expect(find.text('Google Flights'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('€64.00')).dy,
        lessThan(tester.getTopLeft(find.text('€99.00')).dy),
      );

      await tester.tap(find.text('🚆 Train & bus'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Find the cheapest'));
      await tester.pumpAndSettle();
      expect(find.text('Rome2Rio'), findsOneWidget);
    },
  );
}
