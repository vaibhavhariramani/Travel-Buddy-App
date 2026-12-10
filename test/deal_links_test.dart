import 'package:flutter_test/flutter_test.dart';
import 'package:travel_buddy/services/deal_links.dart';

DealProvider _p(String name) => dealProviders.firstWhere((p) => p.name == name);

void main() {
  final roundTrip = DealQuery(
    fromCity: 'Dublin',
    toCity: 'Lisbon',
    fromCode: 'DUB',
    toCode: 'LIS',
    depart: DateTime(2026, 12, 22),
    returnDate: DateTime(2026, 12, 26),
    travellers: 2,
  );

  test('flight links carry route, dates and travellers', () {
    expect(
      _p('Skyscanner').build(roundTrip).toString(),
      'https://www.skyscanner.net/transport/flights/dub/lis/261222/261226/?adultsv2=2&rtn=1',
    );
    expect(
      _p('Kayak').build(roundTrip).toString(),
      'https://www.kayak.com/flights/DUB-LIS/2026-12-22/2026-12-26/2adults?sort=price_a',
    );
    expect(
      _p('Aviasales').build(roundTrip).toString(),
      'https://www.aviasales.com/search/DUB2212LIS26122',
    );
    expect(
      _p('Google Flights').build(roundTrip).queryParameters['q'],
      'Flights from DUB to LIS on 2026-12-22 through 2026-12-26',
    );
  });

  test('flight sites that need IATA codes are hidden without them', () {
    final noCodes = DealQuery(
      fromCity: 'Dublin',
      toCity: 'Lisbon',
      depart: DateTime(2026, 12, 22),
    );
    final names = providersFor(DealMode.flights)
        .where((p) => p.supports(noCodes))
        .map((p) => p.name);
    expect(names, ['Google Flights']);
  });

  test('stay links default checkout to the next day', () {
    final q = DealQuery(
      fromCity: '',
      toCity: 'Lisbon',
      depart: DateTime(2026, 12, 22),
    );
    final uri = _p('Booking.com').build(q);
    expect(uri.queryParameters['checkin'], '2026-12-22');
    expect(uri.queryParameters['checkout'], '2026-12-23');
    expect(uri.queryParameters['order'], 'price');
  });

  test('ground links use readable slugs', () {
    final q = DealQuery(
      fromCity: 'Chiang Mai',
      toCity: 'Bangkok',
      depart: DateTime(2026, 12, 22),
    );
    expect(_p('12Go').build(q).path, '/en/travel/chiang-mai/bangkok');
    expect(_p('redBus').build(q).path, '/bus-tickets/chiang-mai-to-bangkok');
    expect(_p('Rome2Rio').build(q).path, '/map/Chiang-Mai/Bangkok');
  });

  test('every provider builds an https link', () {
    for (final p in dealProviders) {
      if (!p.supports(roundTrip)) continue;
      expect(p.build(roundTrip).scheme, 'https', reason: p.name);
    }
  });
}
