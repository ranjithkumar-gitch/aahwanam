import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/banquet_menu.dart';
import '../models/amount_in_words.dart';
import '../models/booking.dart';
import '../models/booking_sheet.dart';
import '../models/host_validation.dart';
import '../models/menu_selection.dart';
import '../services/auth_service.dart';
import '../services/booking_service.dart';
import '../theme.dart';
import '../widgets/brochure.dart';

/// Shows the chosen menu, then collects the host details and terms.
class ReviewScreen extends StatefulWidget {
  const ReviewScreen({
    super.key,
    required this.selection,
    required this.user,
    required this.bookings,
    this.editing,
  });

  final MenuSelection selection;
  final AppUser user;
  final BookingService bookings;

  /// The saved booking being changed, or null for a new one. After saving
  /// changes the screen pops with true.
  final Booking? editing;

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  late final Booking? _saved = widget.editing;
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: _saved?.hostName);
  late final _address = TextEditingController(text: _saved?.address);
  late final _mobile = TextEditingController(text: _saved?.mobile);
  late final _mobile2 = TextEditingController(text: _saved?.mobile2);
  late final _guests = TextEditingController(
    text: _saved == null ? null : '${_saved.guests}',
  );
  late final _advance = TextEditingController(
    text: (_saved?.advancePaid ?? 0) == 0 ? null : '${_saved!.advancePaid}',
  );
  late final _receipt = TextEditingController(text: _saved?.receiptNumber);
  late final _gst = TextEditingController(text: _saved?.gst);
  late final _instructions = TextEditingController(text: _saved?.instructions);
  late final _otherSession = TextEditingController(
    text: _session == 'Others' ? _saved?.session : null,
  );
  late final String _bookingId =
      _saved?.id ?? widget.bookings.newBookingId(widget.user.id);
  final _today = DateUtils.dateOnly(DateTime.now());
  late DateTime? _date = _saved?.eventDate;
  late String _session = switch (_saved?.session) {
    null || 'Lunch' => 'Lunch',
    'Dinner' => 'Dinner',
    _ => 'Others',
  };
  bool _agreed = false;

  /// After a failed attempt, errors update while the guest types.
  bool _tried = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [
      _name,
      _address,
      _mobile,
      _mobile2,
      _guests,
      _advance,
      _receipt,
      _gst,
      _instructions,
      _otherSession,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  int get _guestCount => int.tryParse(_guests.text) ?? 0;
  int get _advanceAmount => int.tryParse(_advance.text) ?? 0;
  int get _total => _guestCount * widget.selection.pricePerGuest;

  String? _validateGuests(String? value) {
    if (_guestCount <= 0) return 'Enter the number of guests';
    for (final extra in widget.selection.extras) {
      if (_guestCount < extra.minGuests) {
        return '${extra.name} needs at least ${extra.minGuests} guests';
      }
    }
    return null;
  }

  Future<void> _pickDate(FormFieldState<DateTime> field) async {
    final date = await showDatePicker(
      context: context,
      initialDate: _date == null || _date!.isBefore(_today) ? _today : _date,
      firstDate: _today,
      lastDate: DateTime(_today.year + 2, _today.month, _today.day),
    );
    if (date == null || !mounted) return;
    setState(() => _date = date);
    field.didChange(date);
  }

  Future<void> _submit() async {
    final invalid = _formKey.currentState!.validateGranularly();
    if (invalid.isNotEmpty) {
      setState(() {
        _tried = true;
        _error = 'Please check the highlighted details.';
      });
      await Scrollable.ensureVisible(
        invalid.first.context,
        alignment: 0.3,
        duration: const Duration(milliseconds: 300),
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final date = _date!;
      final data = {
        ...widget.selection.toMap(),
        'email': widget.user.email,
        'hostName': _name.text.trim(),
        'address': _address.text.trim(),
        'mobile': _mobile.text,
        'mobile2': _mobile2.text,
        'guests': _guestCount,
        // A plain date, so it can't shift between time zones.
        'eventDate':
            '${date.year}-${'${date.month}'.padLeft(2, '0')}-'
            '${'${date.day}'.padLeft(2, '0')}',
        'session': _session == 'Others' ? _otherSession.text.trim() : _session,
        'specialInstructions': _instructions.text.trim(),
        'estimatedTotal': _total,
        'advancePaid': _advanceAmount,
        'advanceReceiptNo': _receipt.text.trim(),
        'gst': formatGst(_gst.text),
        'termsAccepted': true,
      };
      if (_saved == null) {
        await widget.bookings.save(widget.user.id, _bookingId, {
          ...data,
          'status': 'requested',
        });
      } else {
        await widget.bookings.update(widget.user.id, _bookingId, data);
      }
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: Text(_saved == null ? 'Request sent' : 'Booking updated'),
          content: const Text(
            'Your menu and event details have been saved. '
            'The hotel still needs to confirm your booking.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Done'),
            ),
          ],
        ),
      );
      if (!mounted) return;
      if (_saved == null) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      } else {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      debugPrint('Saving the booking failed: $e');
      if (mounted) {
        setState(
          () => _error = 'Your request could not be saved. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  AutovalidateMode get _autovalidate =>
      _tried ? AutovalidateMode.onUserInteraction : AutovalidateMode.onUnfocus;

  /// A label, a colon and a ruled line, as on the printed form. On phones the
  /// label goes above the line.
  Widget _row(String label, Widget child) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: LayoutBuilder(
      builder: (context, constraints) {
        const style = TextStyle(fontSize: 16, color: AppColors.brochureInk);
        if (constraints.maxWidth < 520) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(label, style: style),
              child,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: SizedBox(width: 190, child: Text(label, style: style)),
            ),
            const Padding(
              padding: EdgeInsets.only(top: 3, right: 10),
              child: Text(':', style: style),
            ),
            Expanded(child: child),
          ],
        );
      },
    ),
  );

  Widget _input(
    String label,
    TextEditingController controller, {
    String? hint,
    String? Function(String?)? validator,
    List<TextInputFormatter>? formatters,
    TextInputType? keyboard,
    int? length,
    int lines = 1,
    ValueChanged<String>? onChanged,
  }) => Semantics(
    label: label,
    child: TextFormField(
      key: ValueKey(label),
      controller: controller,
      validator: validator,
      autovalidateMode: _autovalidate,
      onChanged: onChanged,
      minLines: 1,
      maxLines: lines,
      // Shows the count; the formatters do the limiting.
      maxLength: length,
      maxLengthEnforcement: MaxLengthEnforcement.none,
      keyboardType: keyboard,
      inputFormatters: formatters,
      style: const TextStyle(fontWeight: FontWeight.w600),
      decoration: InputDecoration(
        isDense: true,
        hintText: hint,
        hintStyle: const TextStyle(
          color: Colors.black38,
          fontWeight: FontWeight.normal,
        ),
      ),
    ),
  );

  Widget _filled(String text) => InputDecorator(
    decoration: const InputDecoration(isDense: true),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: AppColors.brochureMaroon,
      ),
    ),
  );

  Widget _dateField() => FormField<DateTime>(
    autovalidateMode: _autovalidate,
    validator: (_) => _date == null
        ? 'Choose the event date'
        : _date!.isBefore(_today)
        ? 'Choose a date that has not passed'
        : null,
    builder: (field) => InkWell(
      key: const Key('event-date'),
      onTap: () => _pickDate(field),
      child: InputDecorator(
        isEmpty: _date == null,
        decoration: InputDecoration(
          isDense: true,
          hintText: 'Choose a date',
          errorText: field.errorText,
          suffixIcon: const Icon(
            Icons.calendar_today,
            color: AppColors.brochureMaroon,
          ),
        ),
        child: _date == null
            ? null
            : Text(
                MaterialLocalizations.of(context).formatFullDate(_date!),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
      ),
    ),
  );

  /// The brochure's menu page with the choices ticked. Phones show only the
  /// chosen dishes, because the full list is very long in one column.
  Widget _menu(bool wide) {
    final selection = widget.selection;
    final sheet = bookingSheet(Booking.fromMap('', selection.toMap()));
    return Column(
      children: [
        BrochurePill(
          '${selection.package.name.toUpperCase()} - '
          '₹ ${selection.package.price}',
        ),
        const SizedBox(height: 24),
        BrochureMenuColumns([
          for (final s in sheet)
            if (wide)
              s
            else
              (
                title: s.title,
                limit: s.limit,
                note: s.items.any((i) => i.chosen) ? null : 'Not chosen',
                items: [
                  for (final i in s.items)
                    if (i.chosen) i,
                ],
              ),
        ]),
        if (selection.extras.isNotEmpty)
          BrochureMenuColumns([
            (
              title: 'EXTRA ITEMS',
              limit: '',
              note: null,
              items: [
                for (final e in selection.extras)
                  (name: '${e.name} - ₹\u00A0${e.price}/-', chosen: true),
              ],
            ),
          ]),
      ],
    );
  }

  Widget _terms(bool wide) => ExpansionTile(
    initiallyExpanded: wide,
    title: const Text(
      'TERMS & CONDITIONS',
      textAlign: TextAlign.center,
      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
    ),
    backgroundColor: AppColors.brochureMaroon,
    collapsedBackgroundColor: AppColors.brochureMaroon,
    textColor: Colors.white,
    collapsedTextColor: Colors.white,
    iconColor: Colors.white,
    collapsedIconColor: Colors.white,
    children: [
      ColoredBox(
        color: const Color(0xFFF1EEE8),
        child: _group([
          for (final term in termsAndConditions)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.label_important,
                    size: 18,
                    color: AppColors.brochureMaroon,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(term)),
                ],
              ),
            ),
        ]),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final selection = widget.selection;
    final wide = MediaQuery.sizeOf(context).width >= 700;
    return BrochureScaffold(
      title: _saved == null ? 'Review your menu' : 'Review your changes',
      body: SingleChildScrollView(
        padding: EdgeInsets.all(wide ? 24 : 12),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: BrochurePanel(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DecoratedBox(
                      decoration: const BoxDecoration(
                        gradient: RadialGradient(
                          radius: 0.9,
                          colors: [Colors.white, AppColors.brochurePaper],
                        ),
                      ),
                      child: _group([
                        _menu(wide),
                        const Text(
                          'Special Instructions if any:',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.brochureMaroon,
                          ),
                        ),
                        _input(
                          'Special Instructions if any',
                          _instructions,
                          lines: 3,
                        ),
                      ]),
                    ),
                    const BrochureBand('Host Details:'),
                    _group([
                      _row(
                        'Name',
                        _input(
                          'Name',
                          _name,
                          validator: validateHostName,
                          keyboard: TextInputType.name,
                        ),
                      ),
                      _row(
                        'Address',
                        _input(
                          'Address',
                          _address,
                          validator: validateAddress,
                          lines: 3,
                        ),
                      ),
                      _row(
                        'Mobile 1',
                        _input(
                          'Mobile 1',
                          _mobile,
                          hint: '10-digit number',
                          validator: validateMobile,
                          keyboard: TextInputType.phone,
                          formatters: [MobileInputFormatter()],
                          length: 10,
                        ),
                      ),
                      _row(
                        'Mobile 2',
                        _input(
                          'Mobile 2',
                          _mobile2,
                          hint: 'Optional',
                          validator: (v) =>
                              validateSecondMobile(v, _mobile.text),
                          keyboard: TextInputType.phone,
                          formatters: [MobileInputFormatter()],
                          length: 10,
                        ),
                      ),
                      _row(
                        'Number of Pax',
                        _input(
                          'Number of Pax',
                          _guests,
                          validator: _validateGuests,
                          keyboard: TextInputType.number,
                          formatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(5),
                          ],
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      _row(
                        'Package Selected',
                        _filled(
                          '${selection.package.name} - '
                          '₹ ${selection.package.price}',
                        ),
                      ),
                      _row(
                        'Total Amount',
                        _filled(
                          '$_guestCount Pax × ₹${selection.pricePerGuest} '
                          '= ₹$_total',
                        ),
                      ),
                      _row('Event Date', _dateField()),
                      _row(
                        'Lunch / Dinner / Others',
                        SegmentedButton<String>(
                          segments: const [
                            ButtonSegment(value: 'Lunch', label: Text('Lunch')),
                            ButtonSegment(
                              value: 'Dinner',
                              label: Text('Dinner'),
                            ),
                            ButtonSegment(
                              value: 'Others',
                              label: Text('Others'),
                            ),
                          ],
                          selected: {_session},
                          onSelectionChanged: (s) =>
                              setState(() => _session = s.first),
                        ),
                      ),
                      if (_session == 'Others')
                        _row(
                          'Specify',
                          _input(
                            'Specify',
                            _otherSession,
                            hint: 'For example, Breakfast',
                            validator: (v) => v == null || v.trim().isEmpty
                                ? 'Enter the session'
                                : null,
                          ),
                        ),
                      _row(
                        'Advance Paid',
                        _input(
                          'Advance Paid',
                          _advance,
                          hint: 'Optional, in ₹',
                          validator: (v) => validateAdvance(v, _total),
                          keyboard: TextInputType.number,
                          formatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(9),
                          ],
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      _row('In words', _filled(amountInWords(_advanceAmount))),
                      _row(
                        'Advance Receipt No',
                        _input(
                          'Advance Receipt No',
                          _receipt,
                          hint: 'Optional',
                          formatters: [LengthLimitingTextInputFormatter(30)],
                        ),
                      ),
                      _row(
                        'GST @',
                        _input(
                          'GST @',
                          _gst,
                          hint: 'Optional: 18% or GST number',
                          validator: validateGst,
                          formatters: [LengthLimitingTextInputFormatter(15)],
                        ),
                      ),
                      if (selection.hasCustomItems)
                        const Text(
                          'The hotel will confirm the charge for your custom items.',
                        ),
                      const SizedBox(height: 24),
                      Center(
                        child: Image.asset(
                          'assets/pdf/flourish.png',
                          width: 320,
                          excludeFromSemantics: true,
                        ),
                      ),
                    ]),
                    _terms(wide),
                    _group([
                      CheckboxListTile(
                        key: const Key('agree'),
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        value: _agreed,
                        onChanged: (v) => setState(() => _agreed = v ?? false),
                        title: const Text(
                          'I Had Read the above Terms and Conditions & Agree',
                        ),
                      ),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.all(8),
                          child: Text(
                            _error!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      const SizedBox(height: 8),
                      FilledButton(
                        key: const Key('submit'),
                        onPressed: _agreed && !_busy ? _submit : null,
                        child: Text(
                          _busy
                              ? 'Saving…'
                              : _saved == null
                              ? 'Send booking request'
                              : 'Save changes',
                        ),
                      ),
                    ]),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _group(List<Widget> children) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}
