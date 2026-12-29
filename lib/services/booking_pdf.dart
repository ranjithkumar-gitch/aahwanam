import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/painting.dart' as fp;
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../data/banquet_menu.dart';
import '../models/amount_in_words.dart';
import '../models/booking.dart';
import '../models/booking_sheet.dart';

typedef SavePdf = Future<void> Function(String fileName, Uint8List bytes);

/// Downloads the file on the web; elsewhere asks where to save it.
Future<void> savePdfFile(String fileName, Uint8List bytes) async {
  await FilePicker.saveFile(
    fileName: fileName,
    bytes: bytes,
    mimeType: 'application/pdf',
  );
}

String bookingPdfName(Booking booking) {
  final date = formatEventDate(booking.eventDate);
  final name = [
    'Aahwanam',
    booking.package,
    'Booking',
    if (date.isNotEmpty) date,
  ].join('-');
  return '${name.replaceAll(RegExp(r'[^\w-]+'), '_')}.pdf';
}

const _maroon = PdfColor.fromInt(0xFF731207);
const _paper = PdfColor.fromInt(0xFFDDD6CA);
const _lightPaper = PdfColor.fromInt(0xFFE8E4DB);
const _ink = PdfColor.fromInt(0xFF1E1C1A);

/// Chosen items are black, to stand apart from the maroon headings.
const _chosen = PdfColors.black;
const _grey = PdfColor.fromInt(0xFF9A9A9A);

/// Builds the booking in the style of "Menu - Non Veg Final.pdf": cover, the
/// chosen menu items, chosen extras with host details, then the terms.
Future<Uint8List> buildBookingPdf(Booking booking) async {
  Future<Uint8List> bytes(String asset) async {
    final data = await rootBundle.load(asset);
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

  Future<pw.Font> font(String weight) async =>
      pw.Font.ttf(await rootBundle.load('assets/fonts/Rubik-$weight.ttf'));

  final regular = await font('Regular');
  final bold = await font('Bold');
  final cover = pw.MemoryImage(await bytes('assets/pdf/cover.jpg'));
  final contact = pw.MemoryImage(await bytes('assets/pdf/contact.jpg'));
  final flourish = pw.MemoryImage(await bytes('assets/pdf/flourish.png'));
  final host = await _hostPage(booking, flourish);

  final doc = pw.Document(
    title: '${booking.package} booking',
    author: 'Hotel GVR Aahwanam Elite Grand',
    theme: pw.ThemeData.withFont(base: regular, bold: bold).copyWith(
      defaultTextStyle: pw.TextStyle(
        font: regular,
        fontNormal: regular,
        fontBold: bold,
        fontSize: 10,
        color: _ink,
      ),
    ),
  );
  for (final page in [
    pw.Image(cover, fit: pw.BoxFit.fill),
    _menuPage(booking),
    host,
    _termsPage(flourish, contact),
  ]) {
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.SizedBox.expand(child: page),
      ),
    );
  }
  return doc.save();
}

// Positions on the fixed pages were measured on the brochure at 110 dpi.
const _px = 72 / 110;

pw.Widget _at(
  double x,
  double y,
  pw.Widget child, {
  double? width,
  double? height,
}) => pw.Positioned(
  left: x * _px,
  top: y * _px,
  child: pw.SizedBox(
    width: width == null ? null : width * _px,
    height: height == null ? null : height * _px,
    child: child,
  ),
);

pw.Widget _text(
  String text, {
  double size = 10,
  bool bold = false,
  PdfColor color = _ink,
}) => pw.Text(
  text,
  style: pw.TextStyle(
    fontSize: size,
    color: color,
    fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
  ),
);

pw.Widget _background(PdfColor edge) => pw.Container(
  decoration: pw.BoxDecoration(
    color: edge,
    gradient: pw.RadialGradient(radius: 0.56, colors: [PdfColors.white, edge]),
  ),
);

pw.Widget _pill(String text) => pw.Container(
  decoration: pw.BoxDecoration(
    color: _grey,
    borderRadius: pw.BorderRadius.circular(6),
  ),
  padding: const pw.EdgeInsets.all(1.2),
  child: pw.Container(
    decoration: pw.BoxDecoration(
      color: _maroon,
      borderRadius: pw.BorderRadius.circular(5),
      border: pw.Border.all(color: PdfColors.white, width: 1.5),
    ),
    padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    child: _text(text, size: 14, bold: true, color: PdfColors.white),
  ),
);

pw.Widget _tick() => pw.CustomPaint(
  size: const PdfPoint(8, 7),
  painter: (canvas, size) => canvas
    ..setStrokeColor(_maroon)
    ..setFillColor(_maroon)
    ..setLineWidth(1)
    ..drawRRect(0.5, 0.5, 7, 6, 1, 1)
    ..fillAndStrokePath()
    ..setStrokeColor(PdfColors.white)
    ..setLineWidth(1.2)
    ..drawLine(2, 3.6, 3.5, 2)
    ..drawLine(3.5, 2, 6.2, 5.2)
    ..strokePath(),
);

pw.Widget _divider() => pw.Container(
  width: 2.5,
  decoration: const pw.BoxDecoration(
    gradient: pw.LinearGradient(
      begin: pw.Alignment.topCenter,
      end: pw.Alignment.bottomCenter,
      colors: [_paper, PdfColors.white, _paper],
    ),
  ),
);

/// One printed row of the menu page. [item] is null for headings and notes.
class _Row {
  const _Row(this.text, {this.title, this.item});

  final String text;
  final String? title;

  /// Its name is empty on an item's second row, which has no tick.
  final SheetItem? item;

  bool get isBlank => text.isEmpty && title == null;
}

pw.Widget _menuPage(Booking booking) {
  final columnCount = booking.package == 'Standard' ? 3 : 4;
  final columnWidth = (PdfPageFormat.a4.width - 30) / columnCount;
  final sections = chosenSheet(booking);

  // Use the shortest columns that hold everything, so they come out even. Past
  // the brochure's 54 rows, the rows get tighter.
  var rowsPerColumn = 1;
  late List<List<_Row>> columns;
  late double scale;
  while (true) {
    scale = math.min(1, 54 / rowsPerColumn);
    columns = _flow(
      sections,
      rowsPerColumn,
      (columnWidth - 24) / (5.5 * scale),
    );
    if (columns.length <= columnCount &&
        columns.every((rows) => rows.length <= rowsPerColumn)) {
      break;
    }
    rowsPerColumn++;
  }

  return pw.Stack(
    children: [
      pw.Positioned.fill(child: _background(_paper)),
      pw.Positioned(
        left: 0,
        right: 0,
        top: 25,
        child: pw.Center(
          child: _pill(
            '${booking.package.toUpperCase()} - ₹ ${booking.packagePrice}',
          ),
        ),
      ),
      for (var i = 1; i < columnCount; i++)
        pw.Positioned(
          left: 14 + i * columnWidth,
          top: 60,
          bottom: 22,
          child: _divider(),
        ),
      for (final (i, rows) in columns.indexed)
        pw.Positioned(
          left: 22 + i * columnWidth,
          top: 62.9,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              for (final row in rows)
                pw.SizedBox(
                  width: columnWidth - 9,
                  height: 13.77 * scale,
                  // FittedBox can't scale an empty row.
                  child: row.isBlank
                      ? null
                      : pw.FittedBox(
                          fit: pw.BoxFit.scaleDown,
                          alignment: pw.Alignment.centerLeft,
                          child: _menuRow(row, 10 * scale),
                        ),
                ),
            ],
          ),
        ),
    ],
  );
}

List<List<_Row>> _flow(
  List<SheetSection> sections,
  int rowsPerColumn,
  double charsPerRow,
) {
  final columns = <List<_Row>>[[]];
  for (final section in sections) {
    final rows = [
      _Row(section.limit, title: section.title),
      if (section.note != null) _Row(section.note!),
      for (final item in section.items)
        for (final (i, line) in _wrap(item.name, charsPerRow).indexed)
          _Row(line, item: i == 0 ? item : (name: '', chosen: true)),
    ];
    // Sections stay whole, with a blank row between them.
    if (columns.last.isNotEmpty) {
      if (columns.last.length + 1 + rows.length > rowsPerColumn) {
        columns.add([]);
      } else {
        columns.last.add(const _Row(''));
      }
    }
    columns.last.addAll(rows);
  }
  return columns;
}

List<String> _wrap(String text, double charsPerRow) {
  final lines = <String>[];
  for (final word in text.split(' ')) {
    if (lines.isNotEmpty &&
        lines.last.length + 1 + word.length <= charsPerRow) {
      lines.last = '${lines.last} $word';
    } else {
      lines.add(word);
    }
  }
  return lines;
}

pw.Widget _menuRow(_Row row, double size) {
  final item = row.item;
  if (item != null) {
    return pw.Row(
      mainAxisSize: pw.MainAxisSize.min,
      children: [
        pw.SizedBox(width: 2),
        if (item.name.isEmpty) pw.SizedBox(width: 8) else _tick(),
        pw.SizedBox(width: 4),
        _text(row.text, size: size, bold: true, color: _chosen),
      ],
    );
  }
  return pw.Row(
    mainAxisSize: pw.MainAxisSize.min,
    children: [
      if (row.title != null) ...[
        _text(row.title!, size: size, bold: true, color: _maroon),
        pw.SizedBox(width: 3),
      ],
      _text(row.text, size: size),
    ],
  );
}

Future<pw.Widget> _hostPage(Booking booking, pw.ImageProvider flourish) async {
  final chosen = booking.extras.toSet();
  final liquor = chosen.contains(liquorMenu.name);
  final tiffins = extraItems.firstWhere((e) => e.name == 'TIFFINS');
  final known = {liquorMenu.name, for (final e in extraItems) e.name};

  pw.Widget label(double x, double y, String text) =>
      _at(x, y, _text(text, size: 12));
  pw.Widget rule(double x, double y, double right) =>
      _at(x, y, pw.Container(color: _ink), width: right - x, height: 1);

  // What the guest typed sits on its rule, shrinking if it is long.
  Future<pw.Widget> entry(double x, double ruleY, double right, String value) =>
      _userText(
        value,
        (right - x - 8) * _px,
        34 * _px,
      ).then((text) => _at(x + 6, ruleY - 35, text));

  pw.Widget extraRow(String name, String? price) => pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 1.9),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: 2.5, right: 6),
          child: _tick(),
        ),
        pw.Expanded(
          child: _text(
            price == null ? name : '$name -',
            bold: true,
            color: _chosen,
          ),
        ),
        if (price != null) _text(price),
      ],
    ),
  );

  // Only the chosen extras, side by side from the left.
  final hasTiffins = chosen.contains(tiffins.name);
  final otherExtras = [
    for (final extra in extraItems)
      if (extra != tiffins && chosen.contains(extra.name)) ...[
        extraRow(extra.name, '₹ ${extra.price}/-'),
        if (extra.details != null)
          pw.Padding(
            padding: const pw.EdgeInsets.only(left: 14, bottom: 2),
            child: _text(extra.details!),
          ),
      ],
    for (final name in chosen.difference(known)) extraRow(name, null),
  ];
  const columnStarts = [55.0, 303.0, 587.0];
  final extraColumns = <List<pw.Widget>>[
    if (liquor)
      [
        _text('STARTERS', bold: true, color: _maroon),
        pw.SizedBox(height: 2),
        for (final item
            in liquorMenu.details!.replaceFirst('STARTERS: ', '').split(', '))
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 1.9),
            child: pw.Row(
              mainAxisSize: pw.MainAxisSize.min,
              children: [
                _tick(),
                pw.SizedBox(width: 6),
                _text(item, bold: true, color: _chosen),
              ],
            ),
          ),
      ],
    if (otherExtras.isNotEmpty) otherExtras,
    if (hasTiffins)
      [
        extraRow(tiffins.name, '₹ ${tiffins.price}/-'),
        _text('(Min ${tiffins.minGuests}Pax)'),
        for (final item in tiffins.details!.split(', '))
          pw.Padding(
            padding: const pw.EdgeInsets.only(left: 14, top: 1.9),
            child: _text(item, bold: true, color: _chosen),
          ),
      ],
  ];

  final instructions = booking.instructions;
  final longInstructions = instructions.length > 70;
  const right = 853.0;
  // The amount in words continues on the rule below.
  final words = _wrap(amountInWords(booking.advancePaid), 30);

  return pw.Stack(
    children: [
      _at(0, 0, _background(_paper), width: 910, height: 548),
      if (liquor) _at(53, 39, _pill('LIQUOR MENU - ₹ ${liquorMenu.price}')),
      if (otherExtras.isNotEmpty || hasTiffins)
        _at(liquor ? 340 : 53, 39, _pill('EXTRA ITEMS')),
      if (chosen.isEmpty) ...[
        _at(53, 39, _pill('EXTRA ITEMS')),
        _at(55, 109, _text('None selected')),
      ],
      for (final (i, column) in extraColumns.indexed) ...[
        if (i > 0) _at(columnStarts[i] - 13, 98, _divider(), height: 244),
        _at(
          columnStarts[i],
          109,
          width: i == 0 ? 225 : 260,
          height: 236,
          pw.FittedBox(
            fit: pw.BoxFit.scaleDown,
            alignment: pw.Alignment.topLeft,
            child: pw.SizedBox(
              width: (i == 0 ? 225 : 260) * _px,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: column,
              ),
            ),
          ),
        ),
      ],
      _at(
        55,
        349,
        width: 806,
        pw.RichText(
          textAlign: pw.TextAlign.justify,
          text: pw.TextSpan(
            style: const pw.TextStyle(fontSize: 8, color: _ink, lineSpacing: 2),
            children: [
              pw.TextSpan(
                text: 'Note : ',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
              pw.TextSpan(text: liquorNote.replaceFirst('Note : ', '')),
            ],
          ),
        ),
      ),
      _at(
        54,
        419,
        _text(
          'Special Instructions if any:',
          size: 12,
          bold: true,
          color: _maroon,
        ),
      ),
      if (longInstructions)
        _at(
          56,
          444,
          await _userText(
            instructions,
            798 * _px,
            88 * _px,
            alignment: pw.Alignment.topLeft,
          ),
        )
      else ...[
        rule(306, 443, right),
        rule(56, 478, right),
        rule(56, 513, right),
        await entry(306, 443, right, instructions),
      ],
      _at(0, 536, pw.Container(color: _maroon), width: 910, height: 26),
      _at(
        54,
        539,
        _text('Host Details:', size: 12, bold: true, color: PdfColors.white),
      ),
      for (final (name, y) in const [
        ('Name', 588.0),
        ('Address', 634.0),
        ('Mobile 1', 680.0),
        ('Number of Pax', 726.0),
        ('Package Selected', 772.0),
        ('Total Amount', 818.0),
        ('Event Date', 863.0),
        ('Advance Paid', 904.0),
        ('Advance Receipt No', 995.0),
        ('GST @', 1041.0),
      ]) ...[label(55, y, name), label(229, y, ':')],
      rule(236, 612, right),
      await entry(236, 612, right, booking.hostName),
      rule(236, 658, right),
      await entry(236, 658, right, booking.address),
      rule(236, 703, 537),
      await entry(236, 703, 537, booking.mobile),
      label(549, 680, '2 :'),
      rule(571, 703, right),
      await entry(571, 703, right, booking.mobile2),
      rule(236, 749, right),
      await entry(236, 749, right, '${booking.guests}'),
      rule(236, 794, right),
      await entry(
        236,
        794,
        right,
        '${booking.package} - ₹ ${booking.packagePrice}',
      ),
      rule(236, 840, right),
      await entry(
        236,
        840,
        right,
        '₹ ${booking.total}  (${booking.guests} Pax × ₹ ${booking.pricePerGuest})',
      ),
      rule(236, 885, 434),
      await entry(236, 885, 434, formatEventDate(booking.eventDate)),
      label(440, 863, 'Lunch / Dinner / Others Specify:'),
      rule(720, 885, right),
      await entry(720, 885, right, booking.session),
      // Left empty, these can be filled in by hand.
      rule(236, 931, 432),
      if (booking.advancePaid > 0)
        await entry(236, 931, 432, '₹ ${booking.advancePaid}'),
      label(446, 904, 'In words :'),
      rule(534, 931, right),
      await entry(534, 931, right, words.first),
      rule(236, 976, right),
      await entry(236, 976, right, words.skip(1).join(' ')),
      rule(236, 1022, right),
      await entry(236, 1022, right, booking.receiptNumber),
      rule(236, 1067, 426),
      await entry(236, 1067, 426, booking.gst),
      _at(230, 1155, pw.Image(flourish), width: 452),
    ],
  );
}

/// Text typed by the guest, scaled down so that it always fits the box.
///
/// Rubik has no Telugu or Hindi letters and the PDF library can't shape them,
/// so such text is drawn by Flutter and placed as a picture.
Future<pw.Widget> _userText(
  String value,
  double width,
  double height, {
  pw.Alignment alignment = pw.Alignment.bottomLeft,
}) async {
  final text = value.trim().replaceAll(RegExp(r',?\s*\n\s*'), ', ');
  if (text.isEmpty) return pw.SizedBox();
  const fontSize = 12.0;
  final area = text.length * 6.8 * fontSize * 1.25;
  final singleLine = text.length * 6.8 <= width;
  final layoutWidth = singleLine
      ? width
      : width * math.max(1.0, 1.15 * math.sqrt(area / (width * height)));

  pw.Widget child;
  if (text.runes.every((r) => r < 0x180 || r == 0x20B9 || _isPunctuation(r))) {
    child = pw.ConstrainedBox(
      constraints: pw.BoxConstraints(maxWidth: layoutWidth),
      child: _text(text, size: fontSize),
    );
  } else {
    final painter = fp.TextPainter(
      text: fp.TextSpan(
        text: text,
        style: const fp.TextStyle(
          fontFamily: 'Rubik',
          fontWeight: ui.FontWeight.w400,
          fontSize: fontSize,
          color: ui.Color(0xFF1E1C1A),
        ),
      ),
      textDirection: ui.TextDirection.ltr,
    )..layout(maxWidth: layoutWidth);
    const density = 4.0;
    final recorder = ui.PictureRecorder();
    painter.paint(ui.Canvas(recorder)..scale(density), ui.Offset.zero);
    final picture = recorder.endRecording();
    final image = await picture.toImage(
      (painter.width * density).ceil(),
      (painter.height * density).ceil(),
    );
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    child = pw.Image(
      pw.MemoryImage(png!.buffer.asUint8List()),
      width: painter.width,
      height: painter.height,
    );
    image.dispose();
    picture.dispose();
    painter.dispose();
  }
  return pw.SizedBox(
    width: width,
    height: height,
    child: pw.FittedBox(
      fit: pw.BoxFit.scaleDown,
      alignment: alignment,
      child: child,
    ),
  );
}

/// Dashes, curly quotes and the ellipsis, which phones often insert.
bool _isPunctuation(int rune) => const {
  0x2013,
  0x2014,
  0x2018,
  0x2019,
  0x201C,
  0x201D,
  0x2026,
}.contains(rune);

pw.Widget _termsPage(pw.ImageProvider flourish, pw.ImageProvider contact) {
  const strong = 'Advance will not be refunded';
  const style = pw.TextStyle(fontSize: 10, color: _ink, lineSpacing: 1.9);

  pw.Widget centred(double x, double y, String text, {bool bold = false}) =>
      _at(
        x,
        y,
        pw.Text(
          text,
          textAlign: pw.TextAlign.center,
          style: pw.TextStyle(
            fontSize: bold ? 12 : 10,
            fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
          ),
        ),
        width: 240,
      );

  return pw.Stack(
    children: [
      _at(0, 0, _background(_lightPaper), width: 910, height: 907),
      _at(
        0,
        38,
        pw.Container(
          color: _maroon,
          alignment: pw.Alignment.center,
          child: _text(
            'TERMS & CONDITIONS',
            size: 16,
            bold: true,
            color: PdfColors.white,
          ),
        ),
        width: 910,
        height: 28,
      ),
      _at(
        43,
        95,
        width: 816,
        pw.Column(
          children: [
            for (final term in termsAndConditions)
              pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 12.5),
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Padding(
                      padding: const pw.EdgeInsets.only(top: 1.5, right: 5),
                      child: _bullet(),
                    ),
                    pw.Expanded(
                      child: pw.RichText(
                        textAlign: pw.TextAlign.justify,
                        text: pw.TextSpan(
                          style: style,
                          children: [
                            for (final (i, part)
                                in term.split(strong).indexed) ...[
                              if (i > 0)
                                pw.TextSpan(
                                  text: strong,
                                  style: pw.TextStyle(
                                    fontWeight: pw.FontWeight.bold,
                                  ),
                                ),
                              pw.TextSpan(text: part),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
      centred(
        57,
        667,
        'I had explained the above\nTerms & Conditions to Client',
      ),
      centred(614, 667, 'I Had Read the above\nTerms and Conditions & Agree'),
      centred(57, 767, 'Authorised Signature', bold: true),
      centred(614, 767, 'Client’s Signature', bold: true),
      _at(229, 793, pw.Image(flourish), width: 452),
      _at(
        0,
        907,
        pw.Image(contact, fit: pw.BoxFit.fill),
        width: 910,
        height: 380,
      ),
    ],
  );
}

pw.Widget _bullet() => pw.CustomPaint(
  size: const PdfPoint(6, 9),
  painter: (canvas, size) => canvas
    ..setFillColor(_maroon)
    ..moveTo(0, 9)
    ..lineTo(4, 9)
    ..lineTo(6, 4.5)
    ..lineTo(4, 0)
    ..lineTo(0, 0)
    ..lineTo(2, 4.5)
    ..closePath()
    ..fillPath(),
);
