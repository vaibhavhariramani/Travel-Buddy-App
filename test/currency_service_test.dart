import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travel_buddy/services/currency_service.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('converts with fetched rates and serves them offline later', () async {
    final online = CurrencyService(
      client: MockClient((request) async {
        expect(request.url.queryParameters['base'], 'EUR');
        return http.Response(
          jsonEncode({
            'base': 'EUR',
            'date': '2026-12-09',
            'rates': {'USD': 1.1, 'INR': 92.5},
          }),
          200,
        );
      }),
    );
    final rates = await online.latest('EUR');
    expect(rates.convert(10, 'USD'), closeTo(11, 0.0001));
    expect(rates.convert(10, 'EUR'), 10);
    expect(rates.fromCache, isFalse);

    final offline = CurrencyService(
      client: MockClient((_) async => throw http.ClientException('offline')),
    );
    final cached = await offline.latest('EUR');
    expect(cached.fromCache, isTrue);
    expect(cached.convert(2, 'INR'), closeTo(185, 0.0001));
  });

  test('throws when offline with nothing cached', () async {
    final offline = CurrencyService(
      client: MockClient((_) async => http.Response('', 500)),
    );
    expect(offline.latest('USD'), throwsA(anything));
  });
}
