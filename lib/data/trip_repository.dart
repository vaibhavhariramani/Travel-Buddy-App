import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/trip.dart';

/// Stores trips and settings on the device. No account or server needed.
class TripRepository {
  TripRepository(this._prefs);

  static const _tripsKey = 'travel_buddy.trips.v1';
  static const _themeKey = 'travel_buddy.theme_mode';
  static const _currencyKey = 'travel_buddy.home_currency';
  static const _nameKey = 'travel_buddy.your_name';
  static const _fareTokenKey = 'travel_buddy.travelpayouts_token';

  /// Token baked in at build time with
  /// `--dart-define=TRAVELPAYOUTS_TOKEN=...` (optional).
  static const _buildFareToken = String.fromEnvironment('TRAVELPAYOUTS_TOKEN');

  final SharedPreferences _prefs;

  static Future<TripRepository> create() async =>
      TripRepository(await SharedPreferences.getInstance());

  List<Trip> loadTrips() {
    final raw = _prefs.getString(_tripsKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      return decodeTrips(raw);
    } on FormatException {
      return [];
    }
  }

  Future<void> saveTrips(List<Trip> trips) =>
      _prefs.setString(_tripsKey, encodeTrips(trips));

  String? get themeMode => _prefs.getString(_themeKey);
  Future<void> setThemeMode(String value) => _prefs.setString(_themeKey, value);

  String get homeCurrency => _prefs.getString(_currencyKey) ?? 'USD';
  Future<void> setHomeCurrency(String value) =>
      _prefs.setString(_currencyKey, value);

  String get yourName => _prefs.getString(_nameKey) ?? 'You';
  Future<void> setYourName(String value) => _prefs.setString(_nameKey, value);

  /// Free Travelpayouts API token for live flight fares.
  String get fareToken => _prefs.getString(_fareTokenKey) ?? _buildFareToken;
  Future<void> setFareToken(String value) =>
      _prefs.setString(_fareTokenKey, value.trim());

  /// Serialises trips into a portable JSON backup.
  static String encodeTrips(List<Trip> trips) => jsonEncode({
    'app': 'travel_buddy',
    'version': 1,
    'trips': trips.map((t) => t.toJson()).toList(),
  });

  /// Reads a backup made by [encodeTrips]. Throws [FormatException] if the
  /// text is not a Travel Buddy backup.
  static List<Trip> decodeTrips(String raw) {
    final dynamic data;
    try {
      data = jsonDecode(raw);
    } catch (_) {
      throw const FormatException('Not valid JSON');
    }
    final list = data is Map ? data['trips'] : data;
    if (list is! List) throw const FormatException('No trips found');
    try {
      return list
          .map((e) => Trip.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      throw const FormatException('Backup is damaged');
    }
  }
}
