import 'package:aahwanam/data/banquet_menu.dart';
import 'package:aahwanam/data/restaurant_menu.dart';
import 'package:aahwanam/main.dart';
import 'package:aahwanam/models/menu.dart';
import 'package:aahwanam/models/menu_selection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> signIn(WidgetTester tester, {String password = 'secret1'}) async {
  await tester.enterText(find.byKey(const Key('email')), 'guest@example.com');
  await tester.enterText(find.byKey(const Key('password')), password);
  await tapVisible(tester, find.text('Sign in'));
}

void main() {
  late FakeBookings bookings;

  Future<void> start(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    bookings = FakeBookings();
    await tester.pumpWidget(MyApp(auth: FakeAuth(), bookings: bookings));
    await tester.pumpAndSettle();
  }

  test('menus match the printed prices and limits', () {
    expect(menuPackages.map((p) => p.price), [695, 825, 1075]);
    for (final package in menuPackages) {
      final titles = package.sections.map((s) => s.title);
      expect(titles.toSet().length, titles.length);
      for (final s in package.sections) {
        expect(s.items.toSet().length, s.items.length, reason: s.title);
        expect(s.items.length, greaterThan(s.choose));
      }
    }
    expect(restaurantMenu.length, 15);
  });

  test('Any-1 replaces the choice and Any-2 stops at two', () {
    final standard = MenuSelection(menuPackages[0]);
    final drink = standard.package.sections.first;
    standard.toggle(drink, 'Blue Lagoon');
    standard.toggle(drink, 'Butter Milk');
    expect(standard.picksFor(drink), {'Butter Milk'});

    final premium = MenuSelection(menuPackages[2]);
    final drinks = premium.package.sections.first;
    expect(premium.toggle(drinks, 'Lassi'), isTrue);
    expect(premium.isComplete(drinks), isFalse);
    expect(premium.toggle(drinks, 'Fruit Punch'), isTrue);
    expect(premium.toggle(drinks, 'Butter Milk'), isFalse);
    expect(premium.toggle(drinks, 'Lassi'), isTrue);
    expect(premium.picksFor(drinks), {'Fruit Punch'});

    // Custom items count towards the same limits.
    const soda = CustomItem(name: 'LIME SODA', source: 'Restaurant: DRINKS');
    standard.setCustom(drink, [soda]);
    expect(standard.picksFor(drink), isEmpty);
    expect(standard.isComplete(drink), isTrue);
    standard.toggle(drink, 'Butter Milk');
    expect(standard.customFor(drink), isEmpty);
    premium.setCustom(drinks, [soda]);
    expect(premium.picksFor(drinks), {'Fruit Punch'});
    expect(premium.toggle(drinks, 'Lassi'), isFalse);
  });

  testWidgets('login validates and reports a wrong password', (tester) async {
    await start(tester, const Size(390, 844));
    await tapVisible(tester, find.text('Sign in'));
    expect(find.text('Enter a valid email address'), findsOneWidget);
    await signIn(tester, password: 'wrong');
    expect(find.text('Incorrect email or password.'), findsOneWidget);
    await signIn(tester);
    expect(find.text('Choose your package'), findsOneWidget);
    await tester.tap(find.byTooltip('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets('bookings page handles empty and failed loads', (tester) async {
    await start(tester, const Size(390, 844));
    await signIn(tester);
    await tester.tap(find.byTooltip('My bookings'));
    await tester.pumpAndSettle();
    expect(find.textContaining('No bookings yet'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    bookings.fail = true;
    await tester.tap(find.byTooltip('My bookings'));
    await tester.pumpAndSettle();
    expect(find.textContaining('could not be loaded'), findsOneWidget);
  });

  testWidgets('Classic can take dishes from Standard and Premium', (
    tester,
  ) async {
    await start(tester, const Size(390, 844));
    await signIn(tester);
    await tapVisible(tester, find.text('Select Classic'));

    Future<void> openPicker(String section) =>
        tapVisible(tester, find.byKey(ValueKey('custom/$section')));

    await openPicker('SALADS');
    expect(find.widgetWithText(Tab, 'Standard'), findsOneWidget);
    expect(find.widgetWithText(Tab, 'Classic'), findsNothing);
    await tester.tap(find.text('Blue Lagoon'));
    await tester.tap(find.widgetWithText(Tab, 'Premium'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('search')), 'papidi');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Papidi Chaat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save custom items (2)'));
    await tester.pumpAndSettle();
    expect(find.text('Custom · Standard: WELCOME DRINK'), findsOneWidget);
    expect(find.text('Custom · Premium: SALADS'), findsOneWidget);
  });

  for (final size in const [Size(390, 844), Size(1400, 900)]) {
    testWidgets('books Standard with custom items at $size', (tester) async {
      await start(tester, size);
      await signIn(tester);
      await tapVisible(tester, find.text('Select Standard'));
      await tapVisible(
        tester,
        find.byKey(const ValueKey('WELCOME DRINK/Blue Lagoon')),
      );

      // Add one dish from another category and one from the restaurant menu.
      await tapVisible(
        tester,
        find.byKey(const ValueKey('custom/WELCOME DRINK')),
      );
      await tester.tap(find.text('Premium'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('search')), 'apricot');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apricot Delight'));
      await tester.tap(find.text('Restaurant menu'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('search')), 'lime soda');
      await tester.pumpAndSettle();
      await tester.tap(find.text('LIME SODA'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save custom items (1)'));
      await tester.pumpAndSettle();
      expect(find.text('Custom · Restaurant: DRINKS'), findsOneWidget);

      await tapVisible(tester, find.textContaining('TIFFINS - ₹180'));
      expect(find.text('₹875 per guest'), findsOneWidget);

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue anyway'));
      await tester.pumpAndSettle();

      Future<void> fill(String label, String text) async {
        await tester.ensureVisible(find.byKey(ValueKey(label)));
        await tester.enterText(find.byKey(ValueKey(label)), text);
        await tester.pumpAndSettle();
      }

      await fill('Name', 'Test Host');
      await fill('Name', 'Host 123');
      await fill('Address', 'Hyd');
      await fill('Mobile 1', '90000');
      await tapVisible(tester, find.byKey(const Key('agree')));
      await tapVisible(tester, find.byKey(const Key('submit')));
      expect(find.text('Use letters only, without numbers'), findsOneWidget);
      expect(find.text('Enter the full address'), findsOneWidget);
      expect(find.text('Mobile number must be 10 digits'), findsOneWidget);
      expect(find.text('Choose the event date'), findsOneWidget);
      expect(bookings.saved, isEmpty);
      await tapVisible(tester, find.byKey(const Key('agree')));

      await fill('Name', 'Test Host');
      await fill('Address', 'Vanasthalipuram, Hyderabad');
      await fill('Mobile 1', '+91 90000 00000');
      expect(find.text('Mobile number must be 10 digits'), findsNothing);
      await fill('Number of Pax', '10');
      await tapVisible(tester, find.byKey(const Key('event-date')));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byKey(const Key('agree')));
      await tapVisible(tester, find.byKey(const Key('submit')));
      expect(find.text('TIFFINS needs at least 50 guests'), findsOneWidget);
      expect(bookings.saved, isEmpty);

      await fill('Number of Pax', '100');
      bookings.fail = true;
      await tapVisible(tester, find.byKey(const Key('submit')));
      expect(find.textContaining('could not be saved'), findsOneWidget);

      bookings.fail = false;
      await tapVisible(tester, find.byKey(const Key('submit')));
      expect(find.text('Request sent'), findsOneWidget);
      final booking = bookings.saved['u1/b1']!;
      expect(booking['estimatedTotal'], 87500);
      final drink = (booking['sections']! as List).first as Map;
      expect(drink['items'], isEmpty);
      expect((drink['customItems'] as List).map((i) => (i as Map)['name']), [
        'LIME SODA',
      ]);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('Review your menu'), findsNothing);
      expect(find.text('Select Standard'), findsOneWidget);

      await tester.tap(find.byTooltip('My bookings'));
      await tester.pumpAndSettle();
      expect(find.text('Awaiting confirmation'), findsNothing);
      expect(find.textContaining('100 Pax · ₹87500'), findsOneWidget);
      await tester.tap(find.text('STANDARD - ₹ 695'));
      await tester.pumpAndSettle();
      expect(find.text('Test Host'), findsOneWidget);
      expect(find.text('LIME SODA (custom)'), findsOneWidget);
      expect(find.text('Download PDF'), findsOneWidget);
    });
  }
}
