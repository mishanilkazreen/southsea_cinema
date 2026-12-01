import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/screens/menu_screen.dart';
import 'package:southsea_cinema/widgets/movie_card.dart';

void main() {
  setUp(() {
    rootBundle.clear();
  });

  testWidgets('MovieScreen shows a card for each film in movies.json', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: MovieScreen()));
    await tester.pumpAndSettle();

    expect(find.byType(MovieCard), findsNWidgets(2));
    expect(find.textContaining('Could not load the films'), findsNothing);
  });

  testWidgets('MovieScreen shows an error when the films cannot be loaded', (
    WidgetTester tester,
  ) async {
    tester.binding.defaultBinaryMessenger.setMockMessageHandler(
      'flutter/assets',
      (ByteData? message) async {
        return null;
      },
    );
    addTearDown(() {
      tester.binding.defaultBinaryMessenger.setMockMessageHandler(
        'flutter/assets',
        null,
      );
    });

    await tester.pumpWidget(const MaterialApp(home: MovieScreen()));
    await tester.pumpAndSettle();

    expect(find.textContaining('Could not load the films'), findsOneWidget);
    expect(find.byType(MovieCard), findsNothing);
  });
}
