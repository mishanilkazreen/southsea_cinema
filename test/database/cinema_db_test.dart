import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:southsea_cinema/database/cinema_db.dart';
import 'package:southsea_cinema/models/booking.dart';
import 'package:southsea_cinema/models/booking_item.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUp(() async {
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

  Booking buildBooking(int bookingNumber, String summary, double total) {
    return Booking(
      bookingNumber: bookingNumber,
      summary: summary,
      total: total,
      date: '01/01/2026 10:00',
    );
  }

  test('insertBooking stores a booking and returns its id', () async {
    final int id = await CinemaDatabase.instance.insertBooking(
      buildBooking(1001, '1 x Interstellar', 10.00),
    );
    expect(id, greaterThan(0));

    final List<Booking> bookings =
        await CinemaDatabase.instance.getAllBookings();
    expect(bookings.length, 1);
    expect(bookings[0].id, id);
    expect(bookings[0].summary, '1 x Interstellar');
    expect(bookings[0].total, 10.00);
  });

  test('getAllBookings returns an empty list when there are no bookings',
      () async {
    final List<Booking> bookings =
        await CinemaDatabase.instance.getAllBookings();
    expect(bookings, isEmpty);
  });

  test('getNextBookingNumber increments the current maximum', () async {
    expect(await CinemaDatabase.instance.getNextBookingNumber(), 1001);
    await CinemaDatabase.instance.insertBooking(
      buildBooking(1005, 'Booking', 10.0),
    );
    expect(await CinemaDatabase.instance.getNextBookingNumber(), 1006);
  });

  test('getAllBookings returns highest booking number first', () async {
    await CinemaDatabase.instance.insertBooking(
      buildBooking(1001, 'First', 10.0),
    );
    await CinemaDatabase.instance.insertBooking(
      buildBooking(1003, 'Third', 30.0),
    );
    await CinemaDatabase.instance.insertBooking(
      buildBooking(1002, 'Second', 20.0),
    );

    final List<Booking> bookings =
        await CinemaDatabase.instance.getAllBookings();
    expect(bookings[0].bookingNumber, 1003);
    expect(bookings[1].bookingNumber, 1002);
    expect(bookings[2].bookingNumber, 1001);
  });

  test('saveBookingWithItems saves the booking and all of its items', () async {
    final int bookingId = await CinemaDatabase.instance.saveBookingWithItems(
      buildBooking(1001, '2 x Interstellar, 1 x Dune', 34.00),
      const [
        BookingItem(
          movieId: 'interstellar',
          movieName: 'Interstellar',
          unitPrice: 10.00,
          quantity: 2,
        ),
        BookingItem(
          movieId: 'dune',
          movieName: 'Dune',
          unitPrice: 10.00,
          quantity: 1,
        ),
      ],
    );

    final List<Booking> bookings =
        await CinemaDatabase.instance.getAllBookings();
    expect(bookings.length, 1);
    expect(bookings[0].id, bookingId);

    final List<BookingItem> items =
        await CinemaDatabase.instance.getItemsForBooking(bookingId);
    expect(items.length, 2);
    expect(items[0].bookingId, bookingId);
    expect(items[0].movieName, 'Interstellar');
    expect(items[0].quantity, 2);
    expect(items[0].lineTotal, 20.00);
    expect(items[1].movieName, 'Dune');
    expect(items[1].quantity, 1);
  });

  test('getItemsForBooking only returns the items of that booking', () async {
    final int firstId = await CinemaDatabase.instance.saveBookingWithItems(
      buildBooking(1001, '1 x Interstellar', 14.00),
      const [
        BookingItem(
          movieId: 'interstellar',
          movieName: 'Interstellar',
          unitPrice: 10.00,
          quantity: 1,
        ),
      ],
    );
    final int secondId = await CinemaDatabase.instance.saveBookingWithItems(
      buildBooking(1002, '3 x Dune', 34.00),
      const [
        BookingItem(
          movieId: 'dune',
          movieName: 'Dune',
          unitPrice: 10.00,
          quantity: 3,
        ),
      ],
    );

    final List<BookingItem> firstItems =
        await CinemaDatabase.instance.getItemsForBooking(firstId);
    final List<BookingItem> secondItems =
        await CinemaDatabase.instance.getItemsForBooking(secondId);
    expect(firstItems.length, 1);
    expect(firstItems[0].movieName, 'Interstellar');
    expect(secondItems.length, 1);
    expect(secondItems[0].movieName, 'Dune');
  });

  test('A failed item insert leaves nothing half-saved', () async {
    await expectLater(
      CinemaDatabase.instance.saveBookingWithItems(
        buildBooking(1001, '1 x Interstellar', 14.00),
        const [
          BookingItem(
            movieId: 'interstellar',
            movieName: 'Interstellar',
            unitPrice: 10.00,
            quantity: 1,
          ),
          BookingItem(
            movieId: 'dune',
            movieName: 'Dune',
            unitPrice: 10.00,
            quantity: 0,
          ),
        ],
      ),
      throwsA(isA<DatabaseException>()),
    );

    final List<Booking> bookings =
        await CinemaDatabase.instance.getAllBookings();
    expect(bookings, isEmpty);

    final Database database = await CinemaDatabase.instance.database;
    final List<Map<String, Object?>> itemRows =
        await database.query('booking_items');
    expect(itemRows, isEmpty);
  });

  test('An item cannot point to a booking that does not exist', () async {
    final Database database = await CinemaDatabase.instance.database;
    await expectLater(
      database.insert('booking_items', <String, Object?>{
        'booking_id': 999,
        'movie_id': 'interstellar',
        'movie_name': 'Interstellar',
        'unit_price': 10.00,
        'quantity': 1,
      }),
      throwsA(isA<DatabaseException>()),
    );
  });

  test('Upgrading a version 1 database keeps its bookings', () async {
    final Directory folder =
        Directory.systemTemp.createTempSync('cinema_db_test');
    final String filePath = join(folder.path, 'cinema_data.db');

    final Database oldDatabase = await databaseFactoryFfiNoIsolate.openDatabase(
      filePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (Database db, int version) async {
          await db.execute('''
            CREATE TABLE bookings (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              booking_number INTEGER NOT NULL,
              summary TEXT NOT NULL,
              total REAL NOT NULL,
              date TEXT NOT NULL
            )
          ''');
          await db.insert('bookings', <String, Object?>{
            'booking_number': 1001,
            'summary': '3 x Interstellar',
            'total': 30.00,
            'date': '11/01/2026 20:00',
          });
          await db.insert('bookings', <String, Object?>{
            'booking_number': 1002,
            'summary': '1 x Dune',
            'total': 10.00,
            'date': '02/03/2026 17:15',
          });
        },
      ),
    );
    await oldDatabase.close();

    await CinemaDatabase.instance.close();
    final Database upgradedDatabase =
        await databaseFactoryFfiNoIsolate.openDatabase(
      filePath,
      options: OpenDatabaseOptions(
        version: 2,
        onConfigure: CinemaDatabase.instance.configureDB,
        onCreate: CinemaDatabase.instance.createTables,
        onUpgrade: CinemaDatabase.instance.upgradeDB,
      ),
    );
    CinemaDatabase.instance.setDatabase(upgradedDatabase);

    expect(await upgradedDatabase.getVersion(), 2);

    final List<Booking> bookings =
        await CinemaDatabase.instance.getAllBookings();
    expect(bookings.length, 2);
    expect(bookings[0].bookingNumber, 1002);
    expect(bookings[0].summary, '1 x Dune');
    expect(bookings[1].bookingNumber, 1001);
    expect(bookings[1].total, 30.00);

    final int? oldBookingId = bookings[1].id;
    expect(oldBookingId, isNotNull);
    if (oldBookingId != null) {
      final List<BookingItem> oldItems =
          await CinemaDatabase.instance.getItemsForBooking(oldBookingId);
      expect(oldItems, isEmpty);
    }

    final int newBookingId = await CinemaDatabase.instance.saveBookingWithItems(
      buildBooking(1003, '1 x Interstellar', 14.00),
      const [
        BookingItem(
          movieId: 'interstellar',
          movieName: 'Interstellar',
          unitPrice: 10.00,
          quantity: 1,
        ),
      ],
    );
    final List<BookingItem> newItems =
        await CinemaDatabase.instance.getItemsForBooking(newBookingId);
    expect(newItems.length, 1);

    await CinemaDatabase.instance.close();
    folder.deleteSync(recursive: true);
  });

  test('Opening the app database for the first time adds sample bookings',
      () async {
    await CinemaDatabase.instance.close();
    databaseFactory = databaseFactoryFfiNoIsolate;
    final String filePath = join(await getDatabasesPath(), 'cinema_data.db');
    await deleteDatabase(filePath);

    final List<Booking> bookings =
        await CinemaDatabase.instance.getAllBookings();
    expect(bookings.length, 3);
    expect(bookings[0].bookingNumber, 1003);
    expect(bookings[0].summary, '2 x Interstellar');
    expect(bookings[2].bookingNumber, 1001);
    expect(bookings[2].total, 30.00);
    expect(await CinemaDatabase.instance.getNextBookingNumber(), 1004);

    final Database database = await CinemaDatabase.instance.database;
    expect(await database.getVersion(), 2);

    await CinemaDatabase.instance.close();
    await deleteDatabase(filePath);
  });
}
