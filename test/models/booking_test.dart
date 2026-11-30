import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/models/booking.dart';

void main() {
  const Booking booking = Booking(
    bookingNumber: 1004,
    summary: '2 x Inception',
    total: 16.50,
    date: '01/01/2026 09:05',
  );

  test('New bookings ignore database ids and convert to map', () {
    expect(booking.id, isNull);
    expect(booking.toMap(), <String, Object?>{
      'booking_number': 1004,
      'summary': '2 x Inception',
      'total': 16.50,
      'date': '01/01/2026 09:05',
    });
  });

  test('A booking with an id includes it in the map', () {
    const Booking savedBooking = Booking(
      id: 3,
      bookingNumber: 1005,
      summary: '1 x Dune',
      total: 8.25,
      date: '03/01/2026 19:30',
    );
    expect(savedBooking.toMap()['id'], 3);
  });

  test('A database map converts back into a booking', () {
    final Map<String, Object?> row = <String, Object?>{
      'id': 7,
      'booking_number': 1010,
      'summary': '1 x Dune',
      'total': 6.0,
      'date': '02/01/2026 10:20',
    };
    final Booking restored = Booking.fromMap(row);
    expect(restored.id, 7);
    expect(restored.bookingNumber, 1010);
    expect(restored.summary, '1 x Dune');
    expect(restored.total, 6.0);
    expect(restored.date, '02/01/2026 10:20');
    expect(restored.toMap(), row);
  });
}
