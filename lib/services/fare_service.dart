import 'dart:convert';

import 'package:http/http.dart' as http;

/// A city or airport that flights can be searched from or to.
class Place {
  const Place({
    required this.code,
    required this.name,
    required this.countryName,
    required this.type,
    this.cityName,
  });

  /// IATA city or airport code, e.g. `LIS`.
  final String code;
  final String name;
  final String countryName;

  /// `city` or `airport`.
  final String type;
  final String? cityName;

  /// The plain city name, useful for hotel / train / bus searches.
  String get city => cityName ?? name;

  String get label =>
      type == 'airport' ? '$name ($code)' : '$name, $countryName ($code)';

  factory Place.fromJson(Map<String, dynamic> json) => Place(
    code: json['code'] as String,
    name: json['name'] as String? ?? json['code'] as String,
    countryName: json['country_name'] as String? ?? '',
    type: json['type'] as String? ?? 'city',
    cityName: json['city_name'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'code': code,
    'name': name,
    'country_name': countryName,
    'type': type,
    'city_name': cityName,
  };
}

/// A real fare that a traveller found on Aviasales recently.
class FlightFare {
  const FlightFare({
    required this.origin,
    required this.destination,
    required this.price,
    required this.currency,
    required this.departureAt,
    required this.transfers,
    this.returnAt,
    this.returnTransfers,
    this.airline,
    this.flightNumber,
    this.durationMinutes,
    this.link,
  });

  final String origin;
  final String destination;
  final double price;
  final String currency;
  final DateTime departureAt;
  final DateTime? returnAt;
  final int transfers;
  final int? returnTransfers;

  /// IATA airline code, e.g. `TP`.
  final String? airline;
  final String? flightNumber;
  final int? durationMinutes;

  /// Path on aviasales.com that reopens this exact search.
  final String? link;

  bool get isDirect => transfers == 0 && (returnTransfers ?? 0) == 0;

  Uri bookingUri() => Uri.parse('https://www.aviasales.com${link ?? ''}');

  factory FlightFare.fromJson(Map<String, dynamic> json, String currency) =>
      FlightFare(
        origin: json['origin'] as String? ?? '',
        destination: json['destination'] as String? ?? '',
        price: (json['price'] as num).toDouble(),
        currency: currency.toUpperCase(),
        departureAt: DateTime.parse(json['departure_at'] as String),
        returnAt: json['return_at'] == null || json['return_at'] == ''
            ? null
            : DateTime.tryParse(json['return_at'] as String),
        transfers: (json['transfers'] as num?)?.toInt() ?? 0,
        returnTransfers: (json['return_transfers'] as num?)?.toInt(),
        airline: json['airline'] as String?,
        flightNumber: json['flight_number']?.toString(),
        durationMinutes: (json['duration'] as num?)?.toInt(),
        link: json['link'] as String?,
      );
}

/// Thrown when live fares can't be loaded, with a message for the user.
class FareException implements Exception {
  const FareException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Real flight prices from the free Travelpayouts (Aviasales) Data API.
///
/// Prices are genuine fares that travellers found on Aviasales in the last
/// 48 hours. They are cached, so always confirm on the booking site.
/// A free token from https://www.travelpayouts.com is required for prices;
/// place search works without one.
class FareService {
  FareService({
    http.Client? client,
    this.apiBase = 'https://api.travelpayouts.com',
    this.autocompleteBase = 'https://autocomplete.travelpayouts.com',
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final String apiBase;
  final String autocompleteBase;

  /// Cities and airports matching [term], best match first.
  Future<List<Place>> searchPlaces(String term, {String locale = 'en'}) async {
    final query = term.trim();
    if (query.length < 2) return const [];
    final uri = Uri.parse('$autocompleteBase/places2').replace(
      queryParameters: {
        'term': query,
        'locale': locale,
        'types[]': ['city', 'airport'],
      },
    );
    final response = await _get(uri);
    final list = jsonDecode(response.body);
    if (list is! List) return const [];
    return list
        .whereType<Map>()
        .map((e) => Place.fromJson(Map<String, dynamic>.from(e)))
        .take(8)
        .toList();
  }

  /// Cheapest fares for a route, sorted by price.
  ///
  /// [departure] and [returnDate] may be a day (`2026-12-22`) or a month
  /// (`2026-12`). Leave [returnDate] null for one-way.
  Future<List<FlightFare>> cheapestFares({
    required String token,
    required String origin,
    required String destination,
    required String departure,
    String? returnDate,
    String currency = 'USD',
    bool directOnly = false,
    int limit = 30,
  }) async {
    final params = {
      'origin': origin,
      'destination': destination,
      'departure_at': departure,
      'return_at': ?returnDate,
      'one_way': (returnDate == null).toString(),
      'direct': directOnly.toString(),
      'sorting': 'price',
      'unique': 'false',
      'currency': currency.toLowerCase(),
      'limit': '$limit',
      'page': '1',
    };
    final json = await _getJson(
      Uri.parse('$apiBase/aviasales/v3/prices_for_dates')
          .replace(queryParameters: params),
      token,
    );
    final data = json['data'];
    if (data is! List) return const [];
    final fares =
        data
            .whereType<Map>()
            .map(
              (e) =>
                  FlightFare.fromJson(Map<String, dynamic>.from(e), currency),
            )
            .toList()
          ..sort((a, b) => a.price.compareTo(b.price));
    return fares;
  }

  /// Cheapest fare per departure day of a month (`2026-12`).
  Future<Map<DateTime, FlightFare>> fareCalendar({
    required String token,
    required String origin,
    required String destination,
    required String month,
    String currency = 'USD',
  }) async {
    final json = await _getJson(
      Uri.parse('$apiBase/v1/prices/calendar').replace(
        queryParameters: {
          'origin': origin,
          'destination': destination,
          'depart_date': month,
          'calendar_type': 'departure_date',
          'currency': currency.toLowerCase(),
        },
      ),
      token,
    );
    final data = json['data'];
    if (data is! Map) return const {};
    final result = <DateTime, FlightFare>{};
    data.forEach((key, value) {
      final day = DateTime.tryParse(key as String);
      if (day == null || value is! Map) return;
      final fare = Map<String, dynamic>.from(value);
      fare.putIfAbsent('origin', () => origin);
      fare.putIfAbsent('destination', () => destination);
      result[day] = FlightFare.fromJson(fare, currency);
    });
    return result;
  }

  Future<Map<String, dynamic>> _getJson(Uri uri, String token) async {
    if (token.trim().isEmpty) {
      throw const FareException(
        'Add your free Travelpayouts token in Settings to see live fares.',
      );
    }
    final response = await _get(uri, token: token.trim());
    final body = jsonDecode(response.body);
    if (body is! Map) throw const FareException('Unexpected response');
    if (body['success'] == false) {
      throw FareException(
        'The fare service said: ${body['error'] ?? 'request failed'}',
      );
    }
    return Map<String, dynamic>.from(body);
  }

  Future<http.Response> _get(Uri uri, {String? token}) async {
    final http.Response response;
    try {
      response = await _client
          .get(
            uri,
            headers: {'Accept': 'application/json', 'X-Access-Token': ?token},
          )
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      throw const FareException(
        'Could not reach the fare service. Check your connection.',
      );
    }
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw const FareException(
        'Your Travelpayouts token was rejected. Check it in Settings.',
      );
    }
    if (response.statusCode == 429) {
      throw const FareException('Too many searches. Try again in a minute.');
    }
    if (response.statusCode != 200) {
      throw FareException('Fare service error (HTTP ${response.statusCode}).');
    }
    return response;
  }
}
