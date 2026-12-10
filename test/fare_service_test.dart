import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:travel_buddy/services/fare_service.dart';

void main() {
  test('searchPlaces parses cities and airports without a token', () async {
    final service = FareService(
      client: MockClient((request) async {
        expect(request.url.path, '/places2');
        expect(request.url.queryParametersAll['types[]'], ['city', 'airport']);
        expect(request.headers.containsKey('X-Access-Token'), isFalse);
        return http.Response(
          jsonEncode([
            {
              'type': 'city',
              'code': 'LIS',
              'name': 'Lisbon',
              'country_name': 'Portugal',
            },
            {
              'type': 'airport',
              'code': 'LHR',
              'name': 'London Heathrow Airport',
              'country_name': 'United Kingdom',
              'city_name': 'London',
            },
          ]),
          200,
        );
      }),
    );
    final places = await service.searchPlaces('lis');
    expect(places.first.code, 'LIS');
    expect(places.first.city, 'Lisbon');
    expect(places.last.city, 'London');
    expect(places.last.label, 'London Heathrow Airport (LHR)');
    expect(await service.searchPlaces('l'), isEmpty);
  });

  test('cheapestFares sends the token and sorts by price', () async {
    late Uri seen;
    final service = FareService(
      client: MockClient((request) async {
        seen = request.url;
        expect(request.headers['X-Access-Token'], 'abc');
        return http.Response(
          jsonEncode({
            'success': true,
            'currency': 'eur',
            'data': [
              {
                'origin': 'DUB',
                'destination': 'LIS',
                'price': 140,
                'airline': 'TP',
                'departure_at': '2026-12-22T07:00:00+00:00',
                'transfers': 0,
                'duration': 170,
                'link': '/search/DUB2212LIS1',
              },
              {
                'origin': 'DUB',
                'destination': 'LIS',
                'price': 89,
                'airline': 'FR',
                'departure_at': '2026-12-22T06:10:00+00:00',
                'transfers': 1,
                'link': '/search/DUB2212LIS1?x=1',
              },
            ],
          }),
          200,
        );
      }),
    );
    final fares = await service.cheapestFares(
      token: 'abc',
      origin: 'DUB',
      destination: 'LIS',
      departure: '2026-12-22',
      currency: 'EUR',
    );
    expect(seen.path, '/aviasales/v3/prices_for_dates');
    expect(seen.queryParameters['one_way'], 'true');
    expect(seen.queryParameters['currency'], 'eur');
    expect(seen.queryParameters.containsKey('return_at'), isFalse);
    expect(fares.map((f) => f.price), [89, 140]);
    expect(fares.first.isDirect, isFalse);
    expect(fares.last.isDirect, isTrue);
    expect(fares.first.currency, 'EUR');
    expect(
      fares.first.bookingUri().toString(),
      'https://www.aviasales.com/search/DUB2212LIS1?x=1',
    );
  });

  test('missing token gives a helpful error without calling the API', () async {
    var called = false;
    final service = FareService(
      client: MockClient((_) async {
        called = true;
        return http.Response('{}', 200);
      }),
    );
    await expectLater(
      service.cheapestFares(
        token: ' ',
        origin: 'A',
        destination: 'B',
        departure: '2026-12',
      ),
      throwsA(isA<FareException>()),
    );
    expect(called, isFalse);
  });

  test('rejected token maps to a clear message', () async {
    final service = FareService(
      client: MockClient((_) async => http.Response('', 401)),
    );
    await expectLater(
      service.cheapestFares(
        token: 'bad',
        origin: 'A',
        destination: 'B',
        departure: '2026-12',
      ),
      throwsA(predicate((e) => e.toString().contains('token was rejected'))),
    );
  });

  test('fareCalendar returns the cheapest fare per day', () async {
    final service = FareService(
      client: MockClient((request) async {
        expect(request.url.path, '/v1/prices/calendar');
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              '2026-12-20': {
                'price': 120,
                'transfers': 0,
                'airline': 'TP',
                'departure_at': '2026-12-20T09:00:00Z',
              },
              '2026-12-21': {
                'price': 75,
                'transfers': 1,
                'airline': 'FR',
                'departure_at': '2026-12-21T06:00:00Z',
              },
            },
          }),
          200,
        );
      }),
    );
    final days = await service.fareCalendar(
      token: 't',
      origin: 'DUB',
      destination: 'LIS',
      month: '2026-12',
      currency: 'EUR',
    );
    expect(days.length, 2);
    expect(days[DateTime(2026, 12, 21)]!.price, 75);
    expect(days[DateTime(2026, 12, 21)]!.origin, 'DUB');
  });
}
