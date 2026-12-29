import 'package:aahwanam/screens/booking_calendar_screen.dart';
import 'package:aahwanam/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  final now = DateTime.now();
  final next = DateTime(now.year, now.month + 1, 15);
  String iso(DateTime d) => d.toIso8601String().substring(0, 10);
  Map<String, Object?> data(String name, String session) => {
    'hostName': name,
    'session': session,
    'eventDate': iso(next),
    'package': 'Classic',
    'guests': 80,
    'status': 'requested',
  };

  for (final size in const [Size(360, 740), Size(1300, 900)]) {
    testWidgets('shows the events of a booked date at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final bookings = FakeBookings()
        ..saved['u1/a'] = data('Ravi Kumar', 'Lunch')
        ..saved['u1/b'] = data('Sita Devi', 'Dinner')
        ..saved['u2/c'] = data('Someone Else', 'Dinner');
      await tester.pumpWidget(
        MaterialApp(
          theme: buildBrochureTheme(),
          home: BookingCalendarScreen(userId: 'u1', bookings: bookings),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('No bookings on this date.'), findsOneWidget);

      await tester.tap(find.byTooltip('Next month'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel(RegExp(', 2 bookings')), findsOneWidget);
      await tester.tap(
        find.byKey(ValueKey('day/${next.year}-${next.month}-15')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Ravi Kumar'), findsOneWidget);
      expect(find.text('Lunch'), findsOneWidget);
      expect(find.text('Sita Devi'), findsOneWidget);
      expect(find.text('Dinner'), findsOneWidget);
      expect(find.text('Someone Else'), findsNothing);
    });
  }
}
