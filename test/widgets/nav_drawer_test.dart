import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/widgets/nav_drawer.dart';

Widget buildTestApp() {
  return MaterialApp(
    routes: {
      '/': (context) => Scaffold(
            appBar: AppBar(),
            drawer: const NavDrawer(),
            body: const Text('Home page'),
          ),
      '/basket': (context) => const Scaffold(body: Text('Basket page')),
      '/settings': (context) => const Scaffold(body: Text('Settings page')),
    },
  );
}

void main() {
  testWidgets('NavDrawer lists the three pages', (WidgetTester tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('My Basket'), findsOneWidget);
    expect(find.text('My Settings'), findsOneWidget);
  });

  testWidgets('The close button closes the drawer', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(buildTestApp());
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    expect(find.text('My Basket'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    expect(find.text('My Basket'), findsNothing);
    expect(find.text('Home page'), findsOneWidget);
  });

  testWidgets('Tapping a page closes the drawer and opens that page', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(buildTestApp());
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('My Settings'));
    await tester.pumpAndSettle();

    expect(find.text('Settings page'), findsOneWidget);
    expect(find.text('My Settings'), findsNothing);
  });
}
