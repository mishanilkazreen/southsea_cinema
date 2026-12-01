import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/database/cinema_db.dart';
import 'package:southsea_cinema/models/basket_item.dart';
import 'package:southsea_cinema/models/booking.dart';
import 'package:southsea_cinema/models/booking_item.dart';
import 'package:southsea_cinema/models/movie.dart';
import 'package:southsea_cinema/repositories/basket_repository.dart';
import 'package:southsea_cinema/screens/basket_screen.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const Movie testMovie = Movie(
  id: 'test_movie',
  name: 'Test Movie',
  ageRating: 'PG',
  publishedYear: 2020,
  description: 'A test movie.',
  imagePath: 'assets/images/interstellar.jpg',
  ticketPrice: 1000,
  screenings: ['Monday 1st Jan 2026, 18:00'],
);

void main() {
  setUp(() async {
    BasketRepository.instance.clear();
    sqfliteFfiInit();
    final Database database = await databaseFactoryFfiNoIsolate.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 2,
        onConfigure: CinemaDatabase.instance.configureDB,
        onCreate: CinemaDatabase.instance.createTables,
      ),
    );
    CinemaDatabase.instance.setDatabase(database);
  });

  tearDown(() async {
    await CinemaDatabase.instance.close();
  });

  testWidgets('BasketScreen displays empty message when basket has no items', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      await tester.pumpWidget(const MaterialApp(home: BasketScreen()));
      await tester.pumpAndSettle();
    });
    await tester.pump();

    expect(find.text('The basket is empty'), findsOneWidget);
    expect(find.text('BUY TICKETS'), findsNothing);
  });

  testWidgets(
    'BasketScreen renders items and removes item when remove pressed',
    (WidgetTester tester) async {
      const BasketItem item = BasketItem(movie: testMovie, quantity: 2);
      BasketRepository.instance.addItem(item);

      await tester.runAsync(() async {
        await tester.pumpWidget(const MaterialApp(home: BasketScreen()));
        await tester.pumpAndSettle();
      });
      await tester.pump();

      expect(find.text('MY ORDER'), findsOneWidget);
      expect(find.text('2 tickets'), findsOneWidget);
      expect(find.textContaining('Test Movie'), findsOneWidget);
      expect(find.text('£20.00'), findsOneWidget);
      expect(find.text('£4.00'), findsOneWidget);
      expect(find.text('£24.00'), findsOneWidget);
      expect(find.text('BUY TICKETS'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pump();

      expect(find.text('The basket is empty'), findsOneWidget);
    },
  );

  testWidgets('Checkout saves the booking, clears the basket and lists it', (
    WidgetTester tester,
  ) async {
    BasketRepository.instance.addItem(
      const BasketItem(movie: testMovie, quantity: 2),
    );

    await tester.runAsync(() async {
      await tester.pumpWidget(const MaterialApp(home: BasketScreen()));
      await tester.pumpAndSettle();
    });

    await tester.runAsync(() async {
      await tester.tap(find.text('BUY TICKETS'));
      await tester.pumpAndSettle();
    });
    await tester.pump();

    final List<Booking>? bookings = await tester.runAsync(() async {
      return await CinemaDatabase.instance.getAllBookings();
    });

    expect(bookings, isNotNull);
    if (bookings != null) {
      expect(bookings.length, 1);
      expect(bookings[0].bookingNumber, 1001);
      expect(bookings[0].summary, '2 x Test Movie');
      expect(bookings[0].total, 24.00);
    }
    expect(BasketRepository.instance.getItems(), isEmpty);
    expect(find.text('The basket is empty'), findsOneWidget);
    expect(find.textContaining('Booking 1001 confirmed'), findsOneWidget);
    expect(find.text('Booking #1001'), findsOneWidget);
  });

  testWidgets('Checkout keeps the basket when saving fails', (
    WidgetTester tester,
  ) async {
    BasketRepository.instance.addItem(
      const BasketItem(movie: testMovie, quantity: 2),
    );

    await tester.runAsync(() async {
      final Database database = await CinemaDatabase.instance.database;
      await database.execute('DROP TABLE bookings');
    });

    await tester.runAsync(() async {
      await tester.pumpWidget(const MaterialApp(home: BasketScreen()));
      await tester.pumpAndSettle();
    });

    await tester.runAsync(() async {
      await tester.tap(find.text('BUY TICKETS'));
      await tester.pumpAndSettle();
    });
    await tester.pump();

    expect(BasketRepository.instance.getItems().length, 1);
    expect(find.text('2 tickets'), findsOneWidget);
    expect(find.textContaining('Unable to save the booking'), findsOneWidget);
  });

  testWidgets('Past bookings are listed highest booking number first', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      await CinemaDatabase.instance.insertBooking(
        const Booking(
          bookingNumber: 1001,
          summary: '1 x Interstellar',
          total: 14.00,
          date: '01/01/2026 10:00',
        ),
      );
      await CinemaDatabase.instance.insertBooking(
        const Booking(
          bookingNumber: 1002,
          summary: '2 x Dune',
          total: 24.00,
          date: '02/01/2026 11:00',
        ),
      );
      await tester.pumpWidget(const MaterialApp(home: BasketScreen()));
      await tester.pumpAndSettle();
    });
    await tester.pump();

    expect(find.text('Booking #1002'), findsOneWidget);
    expect(find.text('Booking #1001'), findsOneWidget);
    expect(find.text('2 x Dune'), findsOneWidget);

    final double newestY = tester.getTopLeft(find.text('Booking #1002')).dy;
    final double oldestY = tester.getTopLeft(find.text('Booking #1001')).dy;
    expect(newestY, lessThan(oldestY));
  });

  testWidgets('Past bookings show a message when there are none', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      await tester.pumpWidget(const MaterialApp(home: BasketScreen()));
      await tester.pumpAndSettle();
    });
    await tester.pump();

    expect(find.text('No bookings yet'), findsOneWidget);
  });

  testWidgets('Deleting the middle film keeps the other two', (
    WidgetTester tester,
  ) async {
    const Movie firstMovie = Movie(
      id: 'first_movie',
      name: 'Movie 1',
      ageRating: 'PG',
      publishedYear: 2020,
      description: 'The first test film.',
      imagePath: 'assets/images/interstellar.jpg',
      ticketPrice: 1000,
      screenings: ['Monday 1st Jan 2026, 18:00'],
    );
    const Movie middleMovie = Movie(
      id: 'middle_movie',
      name: 'Movie 2',
      ageRating: 'PG',
      publishedYear: 2021,
      description: 'The second test film.',
      imagePath: 'assets/images/interstellar.jpg',
      ticketPrice: 1000,
      screenings: ['Tuesday 2nd Jan 2026, 18:00'],
    );
    const Movie lastMovie = Movie(
      id: 'last_movie',
      name: 'Movie 3',
      ageRating: 'PG',
      publishedYear: 2022,
      description: 'The last test film.',
      imagePath: 'assets/images/interstellar.jpg',
      ticketPrice: 1000,
      screenings: ['Wednesday 3rd Jan 2026, 18:00'],
    );

    BasketRepository.instance.addItem(
      const BasketItem(movie: firstMovie, quantity: 1),
    );
    BasketRepository.instance.addItem(
      const BasketItem(movie: middleMovie, quantity: 1),
    );
    BasketRepository.instance.addItem(
      const BasketItem(movie: lastMovie, quantity: 1),
    );

    await tester.runAsync(() async {
      await tester.pumpWidget(const MaterialApp(home: BasketScreen()));
      await tester.pumpAndSettle();
    });
    await tester.pump();

    expect(find.textContaining('Movie 1'), findsOneWidget);
    expect(find.textContaining('Movie 2'), findsOneWidget);
    expect(find.textContaining('Movie 3'), findsOneWidget);

    await tester.tap(find.byKey(const Key('delete_1')));
    await tester.pump();

    expect(find.textContaining('Movie 1'), findsOneWidget);
    expect(find.textContaining('Movie 2'), findsNothing);
    expect(find.textContaining('Movie 3'), findsOneWidget);
    expect(BasketRepository.instance.getItems().length, 2);
  });

  testWidgets('Checkout saves each film as an item and lists it', (
    WidgetTester tester,
  ) async {
    BasketRepository.instance.addItem(
      const BasketItem(movie: testMovie, quantity: 2),
    );

    await tester.runAsync(() async {
      await tester.pumpWidget(const MaterialApp(home: BasketScreen()));
      await tester.pumpAndSettle();
    });

    await tester.runAsync(() async {
      await tester.tap(find.text('BUY TICKETS'));
      await tester.pumpAndSettle();
    });
    await tester.pump();

    final List<Booking>? bookings = await tester.runAsync(() async {
      return await CinemaDatabase.instance.getAllBookings();
    });
    expect(bookings, isNotNull);
    if (bookings != null) {
      final int? bookingId = bookings[0].id;
      expect(bookingId, isNotNull);
      if (bookingId != null) {
        final List<BookingItem>? items = await tester.runAsync(() async {
          return await CinemaDatabase.instance.getItemsForBooking(bookingId);
        });
        expect(items, isNotNull);
        if (items != null) {
          expect(items.length, 1);
          expect(items[0].movieId, 'test_movie');
          expect(items[0].unitPrice, 10.00);
          expect(items[0].quantity, 2);
        }
      }
    }

    expect(find.text('2 x Test Movie (£10.00 each)'), findsOneWidget);
    expect(find.text('£20.00'), findsOneWidget);
    expect(find.text('£24.00'), findsOneWidget);
  });

  testWidgets('Checkout saves nothing and keeps the basket if items fail', (
    WidgetTester tester,
  ) async {
    BasketRepository.instance.addItem(
      const BasketItem(movie: testMovie, quantity: 2),
    );

    await tester.runAsync(() async {
      final Database database = await CinemaDatabase.instance.database;
      await database.execute('DROP TABLE booking_items');
    });

    await tester.runAsync(() async {
      await tester.pumpWidget(const MaterialApp(home: BasketScreen()));
      await tester.pumpAndSettle();
    });

    await tester.runAsync(() async {
      await tester.tap(find.text('BUY TICKETS'));
      await tester.pumpAndSettle();
    });
    await tester.pump();

    final List<Booking>? bookings = await tester.runAsync(() async {
      return await CinemaDatabase.instance.getAllBookings();
    });
    expect(bookings, isEmpty);
    expect(BasketRepository.instance.getItems().length, 1);
    expect(find.text('2 tickets'), findsOneWidget);
    expect(find.textContaining('Unable to save the booking'), findsOneWidget);
  });

  testWidgets('Bookings saved before the upgrade still show their summary', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      await CinemaDatabase.instance.insertBooking(
        const Booking(
          bookingNumber: 1001,
          summary: '3 x Interstellar',
          total: 34.00,
          date: '11/01/2026 20:00',
        ),
      );
      await tester.pumpWidget(const MaterialApp(home: BasketScreen()));
      await tester.pumpAndSettle();
    });
    await tester.pump();

    expect(find.text('Booking #1001'), findsOneWidget);
    expect(find.text('3 x Interstellar'), findsOneWidget);
    expect(find.textContaining('each)'), findsNothing);
  });
}
