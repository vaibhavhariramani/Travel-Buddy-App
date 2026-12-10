import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Latest exchange rates for one base currency.
class ExchangeRates {
  const ExchangeRates({
    required this.base,
    required this.date,
    required this.rates,
    this.fromCache = false,
  });

  final String base;
  final String date;

  /// target currency -> units of target per 1 [base]
  final Map<String, double> rates;
  final bool fromCache;

  double convert(double amount, String to) {
    if (to == base) return amount;
    final rate = rates[to];
    if (rate == null) throw ArgumentError('No rate for $to');
    return amount * rate;
  }

  Map<String, dynamic> toJson() => {'base': base, 'date': date, 'rates': rates};

  factory ExchangeRates.fromJson(
    Map<String, dynamic> json, {
    bool fromCache = false,
  }) => ExchangeRates(
    base: json['base'] as String,
    date: json['date'] as String? ?? '',
    rates: (json['rates'] as Map).map(
      (k, v) => MapEntry(k as String, (v as num).toDouble()),
    ),
    fromCache: fromCache,
  );
}

/// Fetches daily reference rates from the free, key-less Frankfurter API
/// (European Central Bank data) and caches the last result for offline use.
class CurrencyService {
  CurrencyService({
    http.Client? client,
    this.baseUrl = 'https://api.frankfurter.dev/v1',
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;

  static String _cacheKey(String base) => 'travel_buddy.rates.$base';

  Future<ExchangeRates> latest(String base) async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final response = await _client
          .get(Uri.parse('$baseUrl/latest?base=$base'))
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) {
        throw http.ClientException('HTTP ${response.statusCode}');
      }
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final rates = ExchangeRates.fromJson(json);
      await prefs.setString(_cacheKey(base), jsonEncode(rates.toJson()));
      return rates;
    } catch (_) {
      final cached = prefs.getString(_cacheKey(base));
      if (cached != null) {
        return ExchangeRates.fromJson(
          jsonDecode(cached) as Map<String, dynamic>,
          fromCache: true,
        );
      }
      rethrow;
    }
  }
}

/// Currencies supported by the converter (ECB reference set).
const supportedCurrencies = <String, String>{
  'AUD': 'Australian dollar',
  'BRL': 'Brazilian real',
  'CAD': 'Canadian dollar',
  'CHF': 'Swiss franc',
  'CNY': 'Chinese yuan',
  'CZK': 'Czech koruna',
  'DKK': 'Danish krone',
  'EUR': 'Euro',
  'GBP': 'British pound',
  'HKD': 'Hong Kong dollar',
  'HUF': 'Hungarian forint',
  'IDR': 'Indonesian rupiah',
  'ILS': 'Israeli shekel',
  'INR': 'Indian rupee',
  'ISK': 'Icelandic króna',
  'JPY': 'Japanese yen',
  'KRW': 'South Korean won',
  'MXN': 'Mexican peso',
  'MYR': 'Malaysian ringgit',
  'NOK': 'Norwegian krone',
  'NZD': 'New Zealand dollar',
  'PHP': 'Philippine peso',
  'PLN': 'Polish złoty',
  'RON': 'Romanian leu',
  'SEK': 'Swedish krona',
  'SGD': 'Singapore dollar',
  'THB': 'Thai baht',
  'TRY': 'Turkish lira',
  'USD': 'US dollar',
  'ZAR': 'South African rand',
};
