import 'package:flutter/material.dart';

import '../data/banquet_menu.dart';
import '../models/amount_in_words.dart';
import '../models/booking.dart';
import '../models/booking_sheet.dart';
import '../models/menu_selection.dart';
import '../services/auth_service.dart';
import '../services/booking_pdf.dart';
import '../services/booking_service.dart';
import '../theme.dart';
import '../widgets/brochure.dart';
import 'package_menu_screen.dart';

/// The signed-in user's booking requests, newest first, laid out like the
/// brochure they were chosen from.
class BookingsScreen extends StatefulWidget {
  const BookingsScreen({
    super.key,
    required this.user,
    required this.bookings,
    this.savePdf = savePdfFile,
  });

  final AppUser user;
  final BookingService bookings;
  final SavePdf savePdf;

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> {
  late final Stream<List<Booking>> _stream = widget.bookings.watch(
    widget.user.id,
  );

  @override
  Widget build(BuildContext context) {
    return BrochureScaffold(
      title: 'My bookings',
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
          if (bookings.isEmpty) {
            return const BrochureMessage(
              icon: Icons.event_note,
              text: 'No bookings yet. Choose a package to send your first one.',
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: bookings.length,
            itemBuilder: (context, index) => Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: _BookingCard(
                  bookings[index],
                  user: widget.user,
                  bookings: widget.bookings,
                  savePdf: widget.savePdf,
                  key: ValueKey(bookings[index].id),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  const _BookingCard(
    this.booking, {
    super.key,
    required this.user,
    required this.bookings,
    required this.savePdf,
  });

  final Booking booking;
  final AppUser user;
  final BookingService bookings;
  final SavePdf savePdf;

  void _edit(BuildContext context, MenuSelection selection) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PackageMenuScreen(
            selection: selection,
            user: user,
            bookings: bookings,
            editing: booking,
          ),
        ),
      );

  Future<void> _delete(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final date = booking.eventDate;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this booking?'),
        content: Text(
          '${booking.hostName} · ${booking.package} package\n'
          '${date == null ? 'No date' : MaterialLocalizations.of(context).formatFullDate(date)}'
          ' · ${booking.session}\n\n'
          'This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep booking'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete booking'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    String message;
    try {
      await bookings.delete(user.id, booking.id);
      message = 'Booking deleted.';
    } catch (e) {
      debugPrint('Deleting the booking failed: $e');
      message = 'The booking could not be deleted. Please try again.';
    }
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final date = booking.eventDate;
    // Its package may have left the menu since.
    final editable =
        booking.canEdit && menuPackages.any((p) => p.name == booking.package);
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      clipBehavior: Clip.antiAlias,
      // A shadow would show through the translucent card and turn it grey.
      elevation: 0,
      color: Colors.white.withValues(alpha: 0.6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.brochurePaper, width: 1.5),
      ),
      child: ExpansionTile(
        key: PageStorageKey(booking.id),
        shape: const Border(),
        tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        title: Wrap(
          spacing: 12,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            BrochurePill(
              '${booking.package.toUpperCase()} - ₹ ${booking.packagePrice}',
            ),
            if (booking.isDecided) BookingStatusLabel(booking),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            '${date == null ? 'No date' : MaterialLocalizations.of(context).formatFullDate(date)}'
            ' · ${booking.session}\n'
            '${booking.guests} Pax · ₹${booking.total}\n'
            'Open to see, edit or download',
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: Wrap(
              spacing: 12,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _DownloadButton(booking, savePdf),
                if (editable)
                  OutlinedButton.icon(
                    onPressed: () =>
                        _edit(context, MenuSelection.fromBooking(booking)!),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                    ),
                    icon: const Icon(Icons.edit),
                    label: const Text('Edit'),
                  ),
                if (booking.canDelete)
                  OutlinedButton.icon(
                    onPressed: () => _delete(context),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                    ),
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Delete'),
                  )
                else
                  const Text('To change a confirmed booking, call the hotel.'),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: BrochureMenuColumns(bookingSheet(booking)),
          ),
          if (booking.extras.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: BrochureSection((
                title: 'EXTRA ITEMS',
                limit: '',
                note: null,
                items: [
                  for (final extra in booking.extras)
                    (name: extra, chosen: true),
                ],
              )),
            ),
          const BrochureBand('Host Details:'),
          ColoredBox(
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              child: Column(
                children: [
                  BrochureField('Name', booking.hostName),
                  BrochureField('Address', booking.address),
                  BrochureField('Mobile 1', booking.mobile),
                  if (booking.mobile2.isNotEmpty)
                    BrochureField('Mobile 2', booking.mobile2),
                  BrochureField('Number of Pax', '${booking.guests}'),
                  BrochureField('Package Selected', booking.package),
                  BrochureField('Total Amount', '₹${booking.total}'),
                  BrochureField(
                    'Event Date',
                    '${formatEventDate(date)}  ${booking.session}',
                  ),
                  if (booking.advancePaid > 0) ...[
                    BrochureField('Advance Paid', '₹${booking.advancePaid}'),
                    BrochureField(
                      'In words',
                      amountInWords(booking.advancePaid),
                    ),
                  ],
                  if (booking.receiptNumber.isNotEmpty)
                    BrochureField('Advance Receipt No', booking.receiptNumber),
                  if (booking.gst.isNotEmpty)
                    BrochureField('GST @', booking.gst),
                  if (booking.instructions.isNotEmpty)
                    BrochureField('Special Instructions', booking.instructions),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DownloadButton extends StatefulWidget {
  const _DownloadButton(this.booking, this.savePdf);

  final Booking booking;
  final SavePdf savePdf;

  @override
  State<_DownloadButton> createState() => _DownloadButtonState();
}

class _DownloadButtonState extends State<_DownloadButton> {
  bool _busy = false;

  Future<void> _download() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      // Let the button repaint first: building the PDF blocks the web page.
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final bytes = await buildBookingPdf(widget.booking);
      await widget.savePdf(bookingPdfName(widget.booking), bytes);
    } catch (e) {
      debugPrint('Creating the booking PDF failed: $e');
      messenger.showSnackBar(
        const SnackBar(
          content: Text('The PDF could not be created. Please try again.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    onPressed: _busy ? null : _download,
    icon: const Icon(Icons.picture_as_pdf),
    label: Text(_busy ? 'Preparing PDF…' : 'Download PDF'),
  );
}
