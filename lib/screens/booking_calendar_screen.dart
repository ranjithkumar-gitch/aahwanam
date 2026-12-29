import 'package:flutter/material.dart';

import '../models/booking.dart';
import '../services/booking_service.dart';
import '../theme.dart';
import '../widgets/brochure.dart';

/// A month calendar with the signed-in user's event dates marked. Choosing a
/// date shows the events on it.
class BookingCalendarScreen extends StatefulWidget {
  const BookingCalendarScreen({
    super.key,
    required this.userId,
    required this.bookings,
  });

  final String userId;
  final BookingService bookings;

  @override
  State<BookingCalendarScreen> createState() => _BookingCalendarScreenState();
}

class _BookingCalendarScreenState extends State<BookingCalendarScreen> {
  late final Stream<List<Booking>> _stream = widget.bookings.watch(
    widget.userId,
  );
  final _today = DateUtils.dateOnly(DateTime.now());
  late DateTime _month = DateTime(_today.year, _today.month);
  late DateTime _selected = _today;

  void _changeMonth(int by) =>
      setState(() => _month = DateTime(_month.year, _month.month + by));

  @override
  Widget build(BuildContext context) => BrochureScaffold(
    title: 'Booking calendar',
    body: StreamBuilder<List<Booking>>(
      stream: _stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          debugPrint('Loading bookings failed: ${snapshot.error}');
          return const BrochureMessage(
            icon: Icons.cloud_off,
            text: 'Your bookings could not be loaded. Please try again.',
          );
        }
        final bookings = snapshot.data;
        if (bookings == null) {
          return const Center(child: CircularProgressIndicator());
        }
        final byDate = <DateTime, List<Booking>>{};
        for (final booking in bookings) {
          final date = booking.eventDate;
          if (date == null) continue;
          byDate.putIfAbsent(DateUtils.dateOnly(date), () => []).add(booking);
        }
        return LayoutBuilder(
          builder: (context, constraints) {
            final calendar = BrochurePanel(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: _calendar(context, byDate),
              ),
            );
            final events = _events(context, byDate[_selected] ?? const []);
            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1000),
                  child: constraints.maxWidth >= 800
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 24,
                          children: [
                            Expanded(flex: 5, child: calendar),
                            Expanded(flex: 4, child: events),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: 20,
                          children: [calendar, events],
                        ),
                ),
              ),
            );
          },
        );
      },
    ),
  );

  Widget _calendar(BuildContext context, Map<DateTime, List<Booking>> byDate) {
    final l10n = MaterialLocalizations.of(context);
    final blanks = DateUtils.firstDayOffset(_month.year, _month.month, l10n);
    final days = DateUtils.getDaysInMonth(_month.year, _month.month);
    final cells = <Widget>[
      for (var i = 0; i < blanks; i++) const SizedBox(),
      for (var day = 1; day <= days; day++)
        _day(
          l10n,
          DateTime(_month.year, _month.month, day),
          byDate[DateTime(_month.year, _month.month, day)]?.length ?? 0,
        ),
    ];
    while (cells.length % 7 != 0) {
      cells.add(const SizedBox());
    }

    return Column(
      children: [
        Row(
          children: [
            IconButton(
              tooltip: 'Previous month',
              icon: const Icon(Icons.chevron_left),
              onPressed: () => _changeMonth(-1),
            ),
            Expanded(
              child: Text(
                l10n.formatMonthYear(_month),
                textAlign: TextAlign.center,
                style: displayStyle.copyWith(
                  fontSize: 24,
                  color: AppColors.brochureMaroon,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Next month',
              icon: const Icon(Icons.chevron_right),
              onPressed: () => _changeMonth(1),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: Text(
                  l10n.narrowWeekdays[(l10n.firstDayOfWeekIndex + i) % 7],
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.goldDeep,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < cells.length; i += 7)
          Row(
            children: [
              for (final cell in cells.skip(i).take(7)) Expanded(child: cell),
            ],
          ),
        const SizedBox(height: 12),
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.circle, size: 14, color: AppColors.brochureMaroon),
            SizedBox(width: 6),
            Text('Booked date'),
          ],
        ),
      ],
    );
  }

  Widget _day(MaterialLocalizations l10n, DateTime date, int count) {
    final booked = count > 0;
    final selected = date == _selected;
    return Semantics(
      button: true,
      selected: selected,
      label:
          '${l10n.formatFullDate(date)}'
          '${booked ? ', $count ${count == 1 ? 'booking' : 'bookings'}' : ''}',
      excludeSemantics: true,
      onTap: () => setState(() => _selected = date),
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: InkWell(
          key: ValueKey('day/${date.year}-${date.month}-${date.day}'),
          customBorder: const CircleBorder(),
          onTap: () => setState(() => _selected = date),
          child: Container(
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: booked ? AppColors.brochureMaroon : null,
              border: selected
                  ? Border.all(color: AppColors.goldDeep, width: 3)
                  : date == _today
                  ? Border.all(color: AppColors.brochureMaroon)
                  : null,
            ),
            child: Text(
              '${date.day}',
              style: TextStyle(
                color: booked ? Colors.white : AppColors.brochureInk,
                fontWeight: booked || selected
                    ? FontWeight.bold
                    : FontWeight.normal,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _events(BuildContext context, List<Booking> events) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        MaterialLocalizations.of(context).formatFullDate(_selected),
        style: displayStyle.copyWith(
          fontSize: 22,
          color: AppColors.brochureMaroon,
        ),
      ),
      const SizedBox(height: 12),
      if (events.isEmpty)
        const Text('No bookings on this date.')
      else
        for (final booking in events)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: BrochurePanel(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      booking.hostName,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.brochureMaroon,
                      ),
                    ),
                    if (booking.isDecided) ...[
                      const SizedBox(height: 8),
                      BookingStatusLabel(booking),
                    ],
                    const SizedBox(height: 12),
                    for (final (icon, text) in [
                      (
                        Icons.event,
                        MaterialLocalizations.of(
                          context,
                        ).formatFullDate(_selected),
                      ),
                      (Icons.schedule, booking.session),
                      (Icons.groups, '${booking.guests} Pax'),
                      (Icons.restaurant_menu, '${booking.package} package'),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            Icon(icon, size: 20, color: AppColors.goldDeep),
                            const SizedBox(width: 10),
                            Expanded(child: Text(text)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
    ],
  );
}
