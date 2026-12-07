import 'package:flutter_test/flutter_test.dart';
import 'package:syria_hotels/api.dart';

void main() {
  test('Hotel.fromJson reads the service payload', () {
    final h = Hotel.fromJson({
      'id': 3,
      'name': 'Hotel A',
      'name_ar': 'فندق',
      'city': 'Damascus',
      'price': 80,
      'rating': 4.5,
      'rooms': 10,
      'free_rooms': 7,
      'map': null,
    });
    expect(h.id, 3);
    expect(h.price, 80.0);
    expect(h.freeRooms, 7);
    expect(h.map, isNull);
  });
}
