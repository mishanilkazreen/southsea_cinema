import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/models/basket_item.dart';
import 'package:southsea_cinema/models/movie.dart';
import 'package:southsea_cinema/repositories/basket_repository.dart';
import 'package:southsea_cinema/screens/movie_listing.dart';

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
  setUp(() {
    BasketRepository.instance.clear();
  });

  testWidgets('MovieListing shows the film details and ticket price', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: MovieListing(movie: testMovie)),
    );

    expect(find.text('Test Movie (2020) (PG)'), findsOneWidget);
    expect(find.text('A test movie.'), findsOneWidget);
    expect(find.textContaining('Monday 1st Jan 2026, 18:00'), findsOneWidget);
    expect(find.text('Adults (£10.00)'), findsOneWidget);
  });

  testWidgets('Adding 0 tickets does not change the basket', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: MovieListing(movie: testMovie)),
    );

    await tester.tap(find.text('ADD TO ORDER'));
    await tester.pump();

    expect(find.text('0 adult tickets added to order'), findsOneWidget);
    expect(BasketRepository.instance.getItems(), isEmpty);
  });

  testWidgets('Choosing 2 tickets and adding them puts them in the basket', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: MovieListing(movie: testMovie)),
    );

    await tester.tap(find.byType(DropdownMenu<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('ADD TO ORDER'));
    await tester.pump();

    expect(find.text('2 adult tickets added to order'), findsOneWidget);
    final List<BasketItem> items = BasketRepository.instance.getItems();
    expect(items.length, 1);
    expect(items[0].movie.id, 'test_movie');
    expect(items[0].quantity, 2);
  });

  testWidgets('On a narrow screen the ticket price goes under the dropdown', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(280, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MaterialApp(home: MovieListing(movie: testMovie)),
    );

    final double dropdownY =
        tester.getTopLeft(find.byType(DropdownMenu<int>)).dy;
    final double priceY = tester.getTopLeft(find.text('Adults (£10.00)')).dy;
    expect(priceY, greaterThan(dropdownY));
  });
}
