import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/models/booking_item.dart';

void main() {
  const BookingItem item = BookingItem(
    movieId: 'interstellar',
    movieName: 'Interstellar',
    unitPrice: 10.00,
    quantity: 3,
  );

  test('lineTotal multiplies the unit price by the quantity', () {
    expect(item.lineTotal, 30.00);
  });

  test('New items omit their ids and convert to map', () {
    expect(item.id, isNull);
    expect(item.bookingId, isNull);
    expect(item.toMap(), <String, Object?>{
      'movie_id': 'interstellar',
      'movie_name': 'Interstellar',
      'unit_price': 10.00,
      'quantity': 3,
    });
  });

  test('A database map converts back into an item', () {
    final Map<String, Object?> row = <String, Object?>{
      'id': 4,
      'booking_id': 2,
      'movie_id': 'interstellar',
      'movie_name': 'Interstellar',
      'unit_price': 10.0,
      'quantity': 2,
    };
    final BookingItem restored = BookingItem.fromMap(row);
    expect(restored.id, 4);
    expect(restored.bookingId, 2);
    expect(restored.movieId, 'interstellar');
    expect(restored.movieName, 'Interstellar');
    expect(restored.unitPrice, 10.0);
    expect(restored.quantity, 2);
    expect(restored.toMap(), row);
  });

  test('Whole-number SQLite prices become doubles', () {
    final Map<String, Object?> row = item.toMap();
    row['unit_price'] = 10;
    final BookingItem restored = BookingItem.fromMap(row);
    expect(restored.unitPrice, 10.0);
    expect(restored.unitPrice, isA<double>());
  });
}
