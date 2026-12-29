import 'package:flutter/material.dart';

import '../models/booking.dart';
import '../models/booking_sheet.dart';
import '../theme.dart';

/// A screen styled like the hotel's printed brochure.
class BrochureScaffold extends StatelessWidget {
  const BrochureScaffold({
    super.key,
    this.title,
    this.actions,
    required this.body,
    this.appBarBottom,
    this.bottomBar,
  });

  /// Without a title there is no app bar.
  final String? title;
  final List<Widget>? actions;
  final Widget body;
  final PreferredSizeWidget? appBarBottom;
  final Widget? bottomBar;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: title == null
        ? null
        : AppBar(title: Text(title!), actions: actions, bottom: appBarBottom),
    bottomNavigationBar: bottomBar == null
        ? null
        : Material(
            color: Colors.white,
            shape: const Border(
              top: BorderSide(color: AppColors.brochureMaroon, width: 3),
            ),
            child: SafeArea(child: bottomBar!),
          ),
    body: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          radius: 0.9,
          colors: [Colors.white, AppColors.brochurePaper],
        ),
      ),
      child: SizedBox.expand(child: body),
    ),
  );
}

/// A white sheet with a paper-coloured edge.
class BrochurePanel extends StatelessWidget {
  const BrochurePanel({
    super.key,
    required this.child,
    this.highlighted = false,
  });

  final Widget child;

  /// Draws a maroon edge.
  final bool highlighted;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(
        color: highlighted ? AppColors.brochureMaroon : AppColors.brochurePaper,
        width: 1.5,
      ),
    ),
    child: child,
  );
}

/// The hotel's logo.
class BrochureLogo extends StatelessWidget {
  const BrochureLogo({super.key, this.width = 311, this.onDark = false});

  final double width;

  /// Recolours the logo cream, for dark photos and maroon.
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final logo = Image.asset(
      'assets/images/logo.png',
      width: width,
      height: width * 420 / 1450,
      // Keeps the fine lettering smooth when scaled down.
      filterQuality: FilterQuality.medium,
      semanticLabel: 'Hotel GVR Aahwanam Elite Grand',
    );
    if (!onDark) return logo;
    return ColorFiltered(
      // Paints every pixel cream, with white areas transparent and the darker
      // logo artwork opaque.
      colorFilter: const ColorFilter.matrix([
        0, 0, 0, 0, 251, //
        0, 0, 0, 0, 226, //
        0, 0, 0, 0, 170, //
        -0.45, -0.45, -0.45, 1.35, 0, //
      ]),
      child: logo,
    );
  }
}

/// One of the brochure's photos under a maroon tint, so text on it is legible.
class PhotoBackdrop extends StatelessWidget {
  const PhotoBackdrop(this.photo, {super.key, required this.child});

  /// File name in assets/images/photos, without the extension.
  final String photo;
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.night,
      image: DecorationImage(
        image: AssetImage('assets/images/photos/$photo.jpg'),
        fit: BoxFit.cover,
        filterQuality: FilterQuality.medium,
      ),
    ),
    child: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xB3300A06), Color(0x99400D07), Color(0xF22A0805)],
          stops: [0, 0.45, 1],
        ),
      ),
      child: child,
    ),
  );
}

/// The maroon title plate, e.g. STANDARD - ₹ 695.
class BrochurePill extends StatelessWidget {
  const BrochurePill(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
    decoration: BoxDecoration(
      color: AppColors.brochureMaroon,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: Colors.white, width: 2),
      boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 3)],
    ),
    child: Text(
      text,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 18,
        fontWeight: FontWeight.bold,
      ),
    ),
  );
}

/// A full-width maroon band, e.g. Host Details.
class BrochureBand extends StatelessWidget {
  const BrochureBand(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    color: AppColors.brochureMaroon,
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
    child: Text(
      text,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 16,
        fontWeight: FontWeight.bold,
      ),
    ),
  );
}

/// A menu category with the chosen dishes ticked.
class BrochureSection extends StatelessWidget {
  const BrochureSection(this.section, {super.key});

  final SheetSection section;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            text: section.title,
            style: const TextStyle(
              color: AppColors.brochureMaroon,
              fontWeight: FontWeight.bold,
            ),
            children: [
              TextSpan(
                text: ' ${section.limit}',
                style: const TextStyle(
                  color: AppColors.brochureInk,
                  fontWeight: FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
        if (section.note != null) Text(section.note!),
        for (final item in section.items) BrochureCheck(item),
      ],
    ),
  );
}

class BrochureCheck extends StatelessWidget {
  const BrochureCheck(this.item, {super.key});

  final SheetItem item;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      checked: item.chosen,
      child: Padding(
        padding: const EdgeInsets.only(left: 2, top: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              item.chosen ? Icons.check_box : Icons.check_box_outline_blank,
              size: 18,
              color: item.chosen ? AppColors.brochureMaroon : Colors.black45,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                item.name,
                style: item.chosen
                    ? const TextStyle(
                        color: AppColors.brochureMaroon,
                        fontWeight: FontWeight.bold,
                      )
                    : null,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// A label and value on a ruled line, like the brochure's booking form.
class BrochureField extends StatelessWidget {
  const BrochureField(this.label, this.value, {super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 130, child: Text(label)),
        const Text(':  '),
        Expanded(
          child: DecoratedBox(
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.brochureInk)),
            ),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                value,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Lays the categories out in as many brochure columns as fit, with white
/// rules between them.
class BrochureMenuColumns extends StatelessWidget {
  const BrochureMenuColumns(this.sections, {super.key});

  final List<SheetSection> sections;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final count = (constraints.maxWidth / 220).floor().clamp(1, 4);
      final total = sections.fold(0, (sum, s) => sum + s.items.length + 2);
      final columns = List.generate(count, (_) => <SheetSection>[]);
      var rows = 0;
      for (final section in sections) {
        columns[(rows * count ~/ total).clamp(0, count - 1)].add(section);
        rows += section.items.length + 2;
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (i, column) in columns.indexed)
            Expanded(
              child: Container(
                padding: EdgeInsets.only(left: i == 0 ? 0 : 14),
                decoration: BoxDecoration(
                  border: i == 0
                      ? null
                      : const Border(
                          left: BorderSide(color: Colors.white, width: 3),
                        ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [for (final s in column) BrochureSection(s)],
                ),
              ),
            ),
        ],
      );
    },
  );
}

class BookingStatusLabel extends StatelessWidget {
  const BookingStatusLabel(this.booking, {super.key});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final color = switch (booking.status) {
      'confirmed' => const Color(0xFF1B6B2E),
      'cancelled' => const Color(0xFFB3261E),
      _ => AppColors.brochurePurple,
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        child: Text(
          booking.statusText,
          style: TextStyle(color: color, fontSize: 12),
        ),
      ),
    );
  }
}

/// An icon and a short text, for empty and failed pages.
class BrochureMessage extends StatelessWidget {
  const BrochureMessage({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 40, color: AppColors.brochureMaroon),
              const SizedBox(height: 16),
              Text(text, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    ),
  );
}
