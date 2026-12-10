import 'package:intl/intl.dart';

/// What the traveller wants to compare.
enum DealMode { flights, stays, ground }

/// One trip request, shared by every provider link.
class DealQuery {
  const DealQuery({
    required this.fromCity,
    required this.toCity,
    required this.depart,
    this.returnDate,
    this.fromCode,
    this.toCode,
    this.travellers = 1,
  });

  final String fromCity;
  final String toCity;

  /// IATA codes, needed only for flight sites.
  final String? fromCode;
  final String? toCode;
  final DateTime depart;
  final DateTime? returnDate;
  final int travellers;

  DateTime get checkout => returnDate ?? depart.add(const Duration(days: 1));
}

/// A booking or comparison site that opens with the search already filled in.
class DealProvider {
  const DealProvider({
    required this.name,
    required this.tagline,
    required this.mode,
    required this.build,
    this.region = 'Worldwide',
    this.needsCodes = false,
    this.prefilled = true,
  });

  final String name;
  final String tagline;
  final DealMode mode;
  final String region;

  /// Whether the link needs IATA codes (flight sites).
  final bool needsCodes;

  /// False when the site has no public search URL, so it opens its home page.
  final bool prefilled;
  final Uri Function(DealQuery q) build;

  bool supports(DealQuery q) =>
      !needsCodes || (q.fromCode != null && q.toCode != null);
}

String _iso(DateTime d) => DateFormat('yyyy-MM-dd').format(d);
String _yymmdd(DateTime d) => DateFormat('yyMMdd').format(d);
String _ddmm(DateTime d) => DateFormat('ddMM').format(d);
String _slug(String s) => s
    .trim()
    .toLowerCase()
    .replaceAll(RegExp(r"[^a-z0-9\s-]"), '')
    .replaceAll(RegExp(r'\s+'), '-');

/// Every provider Travel Buddy can open. Each one shows its own live prices,
/// so the traveller can compare and pick the cheapest genuine offer.
final List<DealProvider> dealProviders = [
  // ---- Flights ------------------------------------------------------------
  DealProvider(
    name: 'Google Flights',
    tagline: 'Price graph and date grid',
    mode: DealMode.flights,
    build: (q) => Uri.https('www.google.com', '/travel/flights', {
      'q':
          'Flights from ${q.fromCode ?? q.fromCity} to ${q.toCode ?? q.toCity} '
          'on ${_iso(q.depart)}'
          '${q.returnDate == null ? ' one way' : ' through ${_iso(q.returnDate!)}'}',
    }),
  ),
  DealProvider(
    name: 'Skyscanner',
    tagline: 'Hundreds of airlines and agents',
    mode: DealMode.flights,
    needsCodes: true,
    build: (q) => Uri.https(
      'www.skyscanner.net',
      '/transport/flights/${q.fromCode!.toLowerCase()}/${q.toCode!.toLowerCase()}/'
          '${_yymmdd(q.depart)}/${q.returnDate == null ? '' : '${_yymmdd(q.returnDate!)}/'}',
      {'adultsv2': '${q.travellers}', 'rtn': q.returnDate == null ? '0' : '1'},
    ),
  ),
  DealProvider(
    name: 'Kayak',
    tagline: 'Sorted cheapest first',
    mode: DealMode.flights,
    needsCodes: true,
    build: (q) => Uri.https(
      'www.kayak.com',
      '/flights/${q.fromCode}-${q.toCode}/${_iso(q.depart)}'
          '${q.returnDate == null ? '' : '/${_iso(q.returnDate!)}'}'
          '${q.travellers > 1 ? '/${q.travellers}adults' : ''}',
      {'sort': 'price_a'},
    ),
  ),
  DealProvider(
    name: 'Momondo',
    tagline: 'Often finds cheaper agents',
    mode: DealMode.flights,
    needsCodes: true,
    build: (q) => Uri.https(
      'www.momondo.com',
      '/flight-search/${q.fromCode}-${q.toCode}/${_iso(q.depart)}'
          '${q.returnDate == null ? '' : '/${_iso(q.returnDate!)}'}'
          '${q.travellers > 1 ? '/${q.travellers}adults' : ''}',
      {'sort': 'price_a'},
    ),
  ),
  DealProvider(
    name: 'Aviasales',
    tagline: 'Source of the live fares above',
    mode: DealMode.flights,
    needsCodes: true,
    build: (q) => Uri.https(
      'www.aviasales.com',
      '/search/${q.fromCode}${_ddmm(q.depart)}${q.toCode}'
          '${q.returnDate == null ? '' : _ddmm(q.returnDate!)}${q.travellers}',
    ),
  ),
  // ---- Stays --------------------------------------------------------------
  DealProvider(
    name: 'Booking.com',
    tagline: 'Hotels, sorted by lowest price',
    mode: DealMode.stays,
    build: (q) => Uri.https('www.booking.com', '/searchresults.html', {
      'ss': q.toCity,
      'checkin': _iso(q.depart),
      'checkout': _iso(q.checkout),
      'group_adults': '${q.travellers}',
      'no_rooms': '1',
      'order': 'price',
    }),
  ),
  DealProvider(
    name: 'Google Hotels',
    tagline: 'Compares many booking sites',
    mode: DealMode.stays,
    build: (q) => Uri.https('www.google.com', '/travel/search', {
      'q': 'hotels in ${q.toCity} ${_iso(q.depart)} to ${_iso(q.checkout)}',
    }),
  ),
  DealProvider(
    name: 'Airbnb',
    tagline: 'Homes and rooms',
    mode: DealMode.stays,
    build: (q) => Uri.https('www.airbnb.com', '/s/${q.toCity}/homes', {
      'checkin': _iso(q.depart),
      'checkout': _iso(q.checkout),
      'adults': '${q.travellers}',
    }),
  ),
  DealProvider(
    name: 'Hostelworld',
    tagline: 'Budget hostels and dorms',
    mode: DealMode.stays,
    build: (q) => Uri.https('www.hostelworld.com', '/search', {
      'search_keywords': q.toCity,
      'date_from': _iso(q.depart),
      'date_to': _iso(q.checkout),
      'number_of_guests': '${q.travellers}',
    }),
  ),
  // ---- Trains & buses -----------------------------------------------------
  DealProvider(
    name: 'Rome2Rio',
    tagline: 'Every way to get there, with price ranges',
    mode: DealMode.ground,
    build: (q) => Uri.https(
      'www.rome2rio.com',
      '/map/${q.fromCity.replaceAll(' ', '-')}/${q.toCity.replaceAll(' ', '-')}',
    ),
  ),
  DealProvider(
    name: 'Google Maps transit',
    tagline: 'Trains and buses with times',
    mode: DealMode.ground,
    build: (q) => Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'origin': q.fromCity,
      'destination': q.toCity,
      'travelmode': 'transit',
    }),
  ),
  DealProvider(
    name: '12Go',
    tagline: 'Trains, buses and ferries',
    region: 'Asia',
    mode: DealMode.ground,
    build: (q) => Uri.https(
      '12go.asia',
      '/en/travel/${_slug(q.fromCity)}/${_slug(q.toCity)}',
      {'date': _iso(q.depart), 'people': '${q.travellers}'},
    ),
  ),
  DealProvider(
    name: 'redBus',
    tagline: 'Intercity buses',
    region: 'India & SE Asia',
    mode: DealMode.ground,
    build: (q) => Uri.https(
      'www.redbus.in',
      '/bus-tickets/${_slug(q.fromCity)}-to-${_slug(q.toCity)}',
    ),
  ),
  DealProvider(
    name: 'Omio',
    prefilled: false,
    tagline: 'Trains, buses and flights',
    region: 'Europe & US',
    mode: DealMode.ground,
    build: (q) => Uri.https('www.omio.com', '/'),
  ),
  DealProvider(
    name: 'Trainline',
    prefilled: false,
    tagline: 'Rail tickets',
    region: 'UK & Europe',
    mode: DealMode.ground,
    build: (q) => Uri.https('www.thetrainline.com', '/'),
  ),
  DealProvider(
    name: 'FlixBus',
    prefilled: false,
    tagline: 'Low-cost buses',
    region: 'Europe & Americas',
    mode: DealMode.ground,
    build: (q) => Uri.https('global.flixbus.com', '/'),
  ),
];

List<DealProvider> providersFor(DealMode mode) =>
    dealProviders.where((p) => p.mode == mode).toList();
