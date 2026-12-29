import 'package:aahwanam/data/banquet_menu.dart';
import 'package:aahwanam/models/booking.dart';
import 'package:aahwanam/models/menu_selection.dart';
import 'package:aahwanam/screens/bookings_screen.dart';
import 'package:aahwanam/services/auth_service.dart';
import 'package:aahwanam/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'booking_pdf_test.dart' show bookingData;
import 'fakes.dart';

void main() {
  late FakeBookings bookings;

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester, {String status = 'requested'}) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final soon = DateTime.now().add(const Duration(days: 30));
    bookings = FakeBookings()
      ..saved['u1/b1'] = {
        ...bookingData(menuPackages[0]),
        'eventDate': soon.toIso8601String().substring(0, 10),
        'status': status,
        'createdAt': 'original',
      };
    await tester.pumpWidget(
      MaterialApp(
        theme: buildBrochureTheme(),
        home: BookingsScreen(
          user: const AppUser('u1', 'guest@example.com'),
          bookings: bookings,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('STANDARD - ₹ 695'));
  }

  test('a saved selection is restored exactly', () {
    for (final custom in [false, true]) {
      final data = bookingData(menuPackages[2], custom: custom);
      final restored = MenuSelection.fromBooking(Booking.fromMap('b', data))!;
      for (final MapEntry(:key, :value) in restored.toMap().entries) {
        expect(value, data[key], reason: key);
      }
    }
  });

  testWidgets('editing changes the same booking', (tester) async {
    await open(tester);
    await tapVisible(tester, find.text('Edit'));
    expect(find.text('Edit your menu'), findsOneWidget);
    await tapVisible(
      tester,
      find.byKey(const ValueKey('WELCOME DRINK/Butter Milk')),
    );
    await tapVisible(tester, find.text('Continue'));
    expect(find.text('Review your changes'), findsOneWidget);
    expect(find.text('Test Host'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('Number of Pax')));
    await tester.enterText(find.byKey(const ValueKey('Number of Pax')), '120');
    await tester.ensureVisible(find.byKey(const ValueKey('Advance Paid')));
    await tester.enterText(find.byKey(const ValueKey('Advance Paid')), '20000');
    await tester.enterText(
      find.byKey(const ValueKey('Advance Receipt No')),
      'R-7',
    );
    await tester.enterText(find.byKey(const ValueKey('GST @')), '18');
    await tester.pumpAndSettle();
    expect(find.text('Rupees Twenty Thousand Only'), findsOneWidget);
    await tapVisible(tester, find.byKey(const Key('agree')));

    bookings.fail = true;
    await tapVisible(tester, find.text('Save changes'));
    expect(find.textContaining('could not be saved'), findsOneWidget);
    bookings.fail = false;
    await tapVisible(tester, find.text('Save changes'));
    expect(find.text('Booking updated'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(find.text('My bookings'), findsOneWidget);
    expect(find.textContaining('120 Pax'), findsOneWidget);
    expect(bookings.saved.keys, ['u1/b1']);
    final saved = bookings.saved['u1/b1']!;
    expect(saved['guests'], 120);
    expect(saved['advancePaid'], 20000);
    expect(saved['advanceReceiptNo'], 'R-7');
    expect(saved['gst'], '18%');
    expect(saved['status'], 'requested');
    expect(saved['createdAt'], 'original');
    expect(((saved['sections']! as List).first as Map)['items'], [
      'Butter Milk',
    ]);
  });

  testWidgets('deleting asks first', (tester) async {
    await open(tester);
    await tapVisible(tester, find.text('Delete'));
    await tester.tap(find.text('Keep booking'));
    await tester.pumpAndSettle();
    expect(bookings.saved, hasLength(1));

    bookings.fail = true;
    await tapVisible(tester, find.text('Delete'));
    await tester.tap(find.text('Delete booking'));
    await tester.pumpAndSettle();
    expect(find.textContaining('could not be deleted'), findsOneWidget);
    expect(bookings.saved, hasLength(1));

    bookings.fail = false;
    await tapVisible(tester, find.text('Delete'));
    await tester.tap(find.text('Delete booking'));
    await tester.pumpAndSettle();
    expect(bookings.saved, isEmpty);
    expect(find.textContaining('No bookings yet'), findsOneWidget);
  });

  testWidgets('a confirmed booking is locked', (tester) async {
    await open(tester, status: 'confirmed');
    expect(find.text('Confirmed'), findsOneWidget);
    expect(find.text('Download PDF'), findsOneWidget);
    expect(find.text('Edit'), findsNothing);
    expect(find.text('Delete'), findsNothing);
    expect(find.textContaining('call the hotel'), findsOneWidget);
  });
}
