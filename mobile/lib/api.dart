import 'dart:convert';
import 'package:http/http.dart' as http;

const String baseUrl = String.fromEnvironment(
  'API_BASE',
  defaultValue: 'https://syria-hotel-booking.onrender.com',
);

class Hotel {
  final int id;
  final String name;
  final String nameAr;
  final String city;
  final double price;
  final double rating;
  final int? freeRooms;
  final String? map;

  Hotel({
    required this.id,
    required this.name,
    required this.nameAr,
    required this.city,
    required this.price,
    required this.rating,
    this.freeRooms,
    this.map,
  });

  factory Hotel.fromJson(Map<String, dynamic> j) => Hotel(
        id: j['id'] as int,
        name: j['name'] as String,
        nameAr: (j['name_ar'] ?? '') as String,
        city: j['city'] as String,
        price: (j['price'] as num).toDouble(),
        rating: (j['rating'] as num).toDouble(),
        freeRooms: j['free_rooms'] as int?,
        map: j['map'] as String?,
      );
}

class ApiError implements Exception {
  final String message;
  ApiError(this.message);
  @override
  String toString() => message;
}

dynamic _decode(http.Response r) {
  final body = r.body.isEmpty ? null : jsonDecode(utf8.decode(r.bodyBytes));
  if (r.statusCode >= 400) {
    var d = body is Map ? body['detail'] : null;
    if (d is List) d = d.map((e) => e is Map ? e['msg'] : e).join(', ');
    throw ApiError(d?.toString() ?? 'HTTP ${r.statusCode}');
  }
  return body;
}

const _timeout = Duration(seconds: 60);

Future<List<String>> fetchCities() async {
  final r = await http.get(Uri.parse('$baseUrl/api/cities')).timeout(_timeout);
  return (_decode(r) as List).cast<String>();
}

Future<List<Hotel>> searchHotels({
  String? city,
  double? maxPrice,
  double minRating = 0,
  String? checkIn,
  String? checkOut,
  String sort = 'price',
}) async {
  final q = <String, String>{'min_rating': '$minRating', 'sort': sort};
  if (city != null && city.isNotEmpty) q['city'] = city;
  if (maxPrice != null) q['max_price'] = '$maxPrice';
  if (checkIn != null && checkOut != null) {
    q['check_in'] = checkIn;
    q['check_out'] = checkOut;
  }
  final u = Uri.parse('$baseUrl/api/hotels').replace(queryParameters: q);
  final r = await http.get(u).timeout(_timeout);
  return (_decode(r) as List)
      .map((e) => Hotel.fromJson(e as Map<String, dynamic>))
      .toList();
}

Future<Map<String, dynamic>> book({
  required int hotelId,
  required String guest,
  required String checkIn,
  required String checkOut,
  required int rooms,
}) async {
  final r = await http
      .post(
        Uri.parse('$baseUrl/api/bookings'),
        headers: {'content-type': 'application/json'},
        body: jsonEncode({
          'hotel_id': hotelId,
          'guest': guest,
          'check_in': checkIn,
          'check_out': checkOut,
          'rooms': rooms,
        }),
      )
      .timeout(_timeout);
  return _decode(r) as Map<String, dynamic>;
}

Future<Map<String, dynamic>> lookup(String code) async {
  final r = await http
      .get(Uri.parse('$baseUrl/api/bookings/${Uri.encodeComponent(code.trim())}'))
      .timeout(_timeout);
  return _decode(r) as Map<String, dynamic>;
}

Future<Map<String, dynamic>> cancelBooking(String code) async {
  final r = await http
      .post(Uri.parse('$baseUrl/api/bookings/${Uri.encodeComponent(code.trim())}/cancel'))
      .timeout(_timeout);
  return _decode(r) as Map<String, dynamic>;
}
