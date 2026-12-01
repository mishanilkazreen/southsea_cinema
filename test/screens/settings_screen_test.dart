import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:southsea_cinema/screens/settings_screen.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  final Finder newsSwitch = find.byKey(const Key('receive_news_switch'));
  final Finder darkModeSwitch = find.byKey(const Key('dark_mode_switch'));

  testWidgets('SettingsScreen displays the form fields switches and buttons', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await tester.pumpAndSettle();

    expect(find.text('MY SETTINGS'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(3));
    expect(find.byType(Switch), findsNWidgets(2));
    expect(find.text('Receive news by email'), findsOneWidget);
    expect(find.text('Dark mode'), findsOneWidget);
    expect(find.text('CANCEL'), findsOneWidget);
    expect(find.text('SAVE SETTINGS'), findsOneWidget);
  });

  testWidgets('Dark mode is on by default when nothing is saved', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await tester.pumpAndSettle();

    expect(tester.widget<Switch>(darkModeSwitch).value, isTrue);
  });

  testWidgets('SettingsScreen pre-fills saved settings on open', (
    WidgetTester tester,
  ) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData(<String, Object>{
      prefAddress: '123 Alphabet Road',
      prefEmail: 'johndoe@gmail.com',
      prefPatronNumber: '12345',
      prefReceiveNews: true,
      prefDarkMode: false,
    });

    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await tester.pumpAndSettle();

    expect(find.text('123 Alphabet Road'), findsOneWidget);
    expect(find.text('johndoe@gmail.com'), findsOneWidget);
    expect(find.text('12345'), findsOneWidget);
    expect(tester.widget<Switch>(newsSwitch).value, isTrue);
    expect(tester.widget<Switch>(darkModeSwitch).value, isFalse);
  });

  testWidgets('Toggling the switches and saving settings stores the values', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await tester.pumpAndSettle();

    final Finder addressField =
        find.widgetWithText(TextField, 'Enter your address');
    final Finder emailField =
        find.widgetWithText(TextField, 'Enter your email');
    final Finder patronNumberField =
        find.widgetWithText(TextField, 'Enter your patron number');

    await tester.enterText(addressField, '123 Alphabet Road');
    await tester.enterText(emailField, 'johndoe@gmail.com');
    await tester.enterText(patronNumberField, '12345');

    expect(tester.widget<Switch>(newsSwitch).value, isFalse);
    await tester.tap(newsSwitch);
    await tester.pump();
    expect(tester.widget<Switch>(newsSwitch).value, isTrue);

    expect(tester.widget<Switch>(darkModeSwitch).value, isTrue);
    await tester.tap(darkModeSwitch);
    await tester.pump();
    expect(tester.widget<Switch>(darkModeSwitch).value, isFalse);

    await tester.ensureVisible(find.text('SAVE SETTINGS'));
    await tester.tap(find.text('SAVE SETTINGS'));
    await tester.pumpAndSettle();

    expect(find.text('Your settings have been saved.'), findsOneWidget);

    final SharedPreferencesAsync prefs = SharedPreferencesAsync();
    expect(await prefs.getString(prefAddress), '123 Alphabet Road');
    expect(await prefs.getString(prefEmail), 'johndoe@gmail.com');
    expect(await prefs.getString(prefPatronNumber), '12345');
    expect(await prefs.getBool(prefReceiveNews), isTrue);
    expect(await prefs.getBool(prefDarkMode), isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await tester.pumpAndSettle();
    expect(find.text('123 Alphabet Road'), findsOneWidget);
    expect(find.text('johndoe@gmail.com'), findsOneWidget);
    expect(find.text('12345'), findsOneWidget);
    expect(tester.widget<Switch>(newsSwitch).value, isTrue);
    expect(tester.widget<Switch>(darkModeSwitch).value, isFalse);
  });

  testWidgets('Tapping cancel clears the form', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await tester.pumpAndSettle();

    final Finder emailField =
        find.widgetWithText(TextField, 'Enter your email');
    await tester.enterText(emailField, 'johndoe@gmail.com');
    await tester.tap(newsSwitch);
    await tester.tap(darkModeSwitch);
    await tester.pump();

    expect(find.text('johndoe@gmail.com'), findsOneWidget);
    expect(tester.widget<Switch>(darkModeSwitch).value, isFalse);

    await tester.ensureVisible(find.text('CANCEL'));
    await tester.tap(find.text('CANCEL'));
    await tester.pump();

    expect(find.text('johndoe@gmail.com'), findsNothing);
    expect(tester.widget<Switch>(newsSwitch).value, isFalse);
    expect(tester.widget<Switch>(darkModeSwitch).value, isTrue);
  });
}
