import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:southsea_cinema/constants.dart';
import 'package:southsea_cinema/database/cinema_db.dart';
import 'package:southsea_cinema/main.dart';
import 'package:southsea_cinema/main.dart' as app;
import 'package:southsea_cinema/screens/basket_screen.dart';
import 'package:southsea_cinema/screens/menu_screen.dart';
import 'package:southsea_cinema/screens/movie_listing.dart';
import 'package:southsea_cinema/screens/settings_screen.dart';
import 'package:southsea_cinema/widgets/movie_card.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUp(() {
    rootBundle.clear();
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  group('App tests', () {
    testWidgets('App displays MovieScreen as home',
        (WidgetTester tester) async {
      await tester.pumpWidget(const SouthseaCinemaApp());
      await tester.pumpAndSettle();

      expect(find.byType(MovieScreen), findsOneWidget);
      expect(find.text(appTitle), findsOneWidget);
    });

    testWidgets('Home page displays the movie titles',
        (WidgetTester tester) async {
      await tester.pumpWidget(const SouthseaCinemaApp());
      await tester.pumpAndSettle();

      expect(find.byType(MovieCard), findsNWidgets(2));
      expect(
        find.text('Interstellar (PG-13)', findRichText: true),
        findsOneWidget,
      );
      expect(
        find.text('Harry Potter and the Prisoner of Azkaban (PG)',
            findRichText: true),
        findsOneWidget,
      );
    });

    testWidgets('Home page displays the booking buttons',
        (WidgetTester tester) async {
      await tester.pumpWidget(const SouthseaCinemaApp());
      await tester.pumpAndSettle();

      expect(find.text('BOOK NOW'), findsNWidgets(2));
    });

    testWidgets(
        'tapping book now navigates to MovieListing with a selected movie',
        (WidgetTester tester) async {
      await tester.pumpWidget(const SouthseaCinemaApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('BOOK NOW').first);
      await tester.pumpAndSettle();

      expect(find.byType(MovieListing), findsOneWidget);
      expect(find.text('Interstellar (2014) (PG-13)'), findsOneWidget);
      expect(find.text('Adults (£10.00)'), findsOneWidget);

      await tester.tap(find.text('ADD TO ORDER'));
      await tester.pump();

      expect(find.text('0 adult tickets added to order'), findsOneWidget);
    });
  });

  group('Theme tests', () {
    testWidgets('App uses dark mode when nothing is saved',
        (WidgetTester tester) async {
      await tester.pumpWidget(const SouthseaCinemaApp());
      await tester.pumpAndSettle();

      final MaterialApp app = tester.widget<MaterialApp>(
        find.byType(MaterialApp),
      );
      expect(app.themeMode, ThemeMode.dark);
    });

    testWidgets('App uses light mode when light mode was saved',
        (WidgetTester tester) async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.withData(<String, Object>{
        prefDarkMode: false,
      });

      await tester.pumpWidget(const SouthseaCinemaApp());
      await tester.pumpAndSettle();

      final MaterialApp app = tester.widget<MaterialApp>(
        find.byType(MaterialApp),
      );
      expect(app.themeMode, ThemeMode.light);
    });

    testWidgets('Saving dark mode off in settings switches the app to light',
        (WidgetTester tester) async {
      await tester.pumpWidget(const SouthseaCinemaApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('My Settings'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('dark_mode_switch')));
      await tester.pump();
      await tester.ensureVisible(find.text('SAVE SETTINGS'));
      await tester.tap(find.text('SAVE SETTINGS'));
      await tester.pumpAndSettle();

      final MaterialApp app = tester.widget<MaterialApp>(
        find.byType(MaterialApp),
      );
      expect(app.themeMode, ThemeMode.light);

      final RenderParagraph title = tester.renderObject<RenderParagraph>(
        find.text('MY SETTINGS'),
      );
      expect(title.text.style?.color, cinemaFontDark);
    });
  });

  test('Android is supported', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(isSupportedPlatform(), isTrue);
    debugDefaultTargetPlatformOverride = null;
  });

  test('Other platforms are not supported', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(isSupportedPlatform(), isFalse);
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    expect(isSupportedPlatform(), isFalse);
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    expect(isSupportedPlatform(), isFalse);
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    expect(isSupportedPlatform(), isFalse);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('The unsupported platform screen explains what to do',
      (WidgetTester tester) async {
    await tester.pumpWidget(const UnsupportedPlatformApp());
    expect(find.textContaining('Android emulator'), findsOneWidget);
  });

  testWidgets('main starts the cinema app on Android',
      (WidgetTester tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    app.main();
    await tester.pumpAndSettle();

    expect(find.byType(SouthseaCinemaApp), findsOneWidget);
    expect(find.byType(UnsupportedPlatformApp), findsNothing);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('main shows the unsupported screen on other platforms',
      (WidgetTester tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    app.main();
    await tester.pump();

    expect(find.byType(UnsupportedPlatformApp), findsOneWidget);
    expect(find.byType(SouthseaCinemaApp), findsNothing);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('The drawer opens the basket page', (WidgetTester tester) async {
    await tester.runAsync(() async {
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
    addTearDown(() async {
      await CinemaDatabase.instance.close();
    });

    await tester.pumpWidget(const SouthseaCinemaApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();

    await tester.runAsync(() async {
      await tester.tap(find.text('My Basket'));
      await tester.pumpAndSettle();
    });
    await tester.pump();

    expect(find.byType(BasketScreen), findsOneWidget);
    expect(find.text('The basket is empty'), findsOneWidget);
    expect(find.text('No bookings yet'), findsOneWidget);
  });
}
