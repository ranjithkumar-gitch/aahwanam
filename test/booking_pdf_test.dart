import 'dart:io';
import 'dart:typed_data';

import 'package:aahwanam/data/banquet_menu.dart';
import 'package:aahwanam/models/booking.dart';
import 'package:aahwanam/models/booking_sheet.dart';
import 'package:aahwanam/models/menu.dart';
import 'package:aahwanam/models/menu_selection.dart';
import 'package:aahwanam/screens/bookings_screen.dart';
import 'package:aahwanam/services/auth_service.dart';
import 'package:aahwanam/services/booking_pdf.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

/// A booking saved the way the review screen saves it, with every section
/// filled using custom items instead of package dishes if [custom].
Map<String, Object?> bookingData(
  MenuPackage package, {
  bool custom = false,
  String name = 'Test Host',
  String instructions = 'Stage decoration in red',
}) {
  final selection = MenuSelection(package);
  for (final section in package.sections) {
    if (custom) {
      selection.setCustom(section, [
        for (var i = 0; i < section.choose; i++)
          CustomItem(name: 'CHICKEN DUM BIRYANI FAMILY PACK $i', source: 'x'),
      ]);
    } else {
      section.items
          .take(section.choose)
          .forEach((item) => selection.toggle(section, item));
    }
  }
  selection
    ..toggleExtra(extraItems[1])
    ..toggleExtra(extraItems.last);
  if (custom) selection.toggleExtra(liquorMenu);
  return {
    ...selection.toMap(),
    'hostName': name,
    'address': 'Plot 12, Road No. 4,\nVanasthalipuram, Hyderabad 500070',
    'mobile': '9000000000',
    'mobile2': '9000000001',
    'guests': 100,
    'eventDate': '2027-01-15',
    'session': 'Dinner',
    'specialInstructions': instructions,
    'estimatedTotal': 100 * selection.pricePerGuest,
    if (custom) ...{
      'advancePaid': 123456,
      'advanceReceiptNo': 'GVR/2026/118',
      'gst': '36ABCDE1234F1Z5',
    },
    'status': 'requested',
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('sheet ticks exactly what was booked', () {
    final booking = Booking.fromMap('b', bookingData(menuPackages[2]));
    final sheet = bookingSheet(booking);
    for (final (i, section) in menuPackages[2].sections.indexed) {
      expect(sheet[i].title, section.title);
      expect(sheet[i].items.map((x) => x.name), section.items);
      expect(sheet[i].items.where((x) => x.chosen).length, section.choose);
    }
    expect(sheet.last.title, 'INCLUDED ITEMS');
  });

  test('sheet keeps choices that left the printed menu', () {
    final booking = Booking.fromMap('b', {
      'package': 'Old',
      'sections': [
        {
          'title': 'SOUPS',
          'items': ['Old Soup'],
        },
      ],
    });
    expect(bookingSheet(booking).single.items, [
      (name: 'Old Soup', chosen: true),
    ]);
  });

  // Set PDF_OUT to a folder to keep the files and look at them.
  final out = Platform.environment['PDF_OUT'];
  for (final package in menuPackages) {
    for (final custom in [false, true]) {
      test('builds the ${package.name} PDF, custom: $custom', () async {
        final booking = Booking.fromMap(
          'b',
          bookingData(
            package,
            custom: custom,
            name: custom ? 'శ్రీనివాస్ Rao' : 'Test Host',
            instructions: custom
                ? 'Please keep the stage ready by 5 pm. ' * 12
                : 'Stage decoration in red',
          ),
        );
        final bytes = await buildBookingPdf(booking);
        expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
        if (out != null) {
          File('$out/${package.name}-$custom.pdf').writeAsBytesSync(bytes);
        }
      });
    }
  }

  test('builds a PDF with few choices and no extras', () async {
    final data = bookingData(menuPackages[1])..['extras'] = <Object?>[];
    data['sections'] = (data['sections']! as List).take(2).toList();
    final bytes = await buildBookingPdf(Booking.fromMap('b', data));
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    if (out != null) File('$out/few.pdf').writeAsBytesSync(bytes);
  });

  testWidgets('Download PDF saves the opened booking', (tester) async {
    final bookings = FakeBookings()
      ..saved['u1/b1'] = bookingData(menuPackages[1]);
    String? name;
    Uint8List? bytes;
    await tester.pumpWidget(
      MaterialApp(
        home: BookingsScreen(
          user: const AppUser('u1', 'guest@example.com'),
          bookings: bookings,
          savePdf: (n, b) async {
            name = n;
            bytes = b;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('CLASSIC - ₹ 825'));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text('Download PDF'));
      for (var i = 0; i < 100 && bytes == null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    });
    await tester.pumpAndSettle();
    expect(name, 'Aahwanam-Classic-Booking-15-01-2027.pdf');
    expect(String.fromCharCodes(bytes!.take(5)), '%PDF-');
    expect(find.text('Download PDF'), findsOneWidget);
  });
}
