import '../data/banquet_menu.dart';
import 'booking.dart';
import 'menu.dart';

typedef SheetItem = ({String name, bool chosen});

/// One category of the brochure's menu page, with the booking's choices ticked.
typedef SheetSection = ({
  String title,
  String limit,
  String? note,
  List<SheetItem> items,
});

/// The brochure's menu page for [booking]'s package.
///
/// Every saved choice appears, even if it has since left the printed menu.
List<SheetSection> bookingSheet(Booking booking) {
  final package = menuPackages
      .where((p) => p.name == booking.package)
      .firstOrNull;
  final saved = {for (final s in booking.sections) s.title: s};
  final printed = {for (final s in package?.sections ?? const []) s.title: s};

  return [
    for (final title in {...printed.keys, ...saved.keys})
      (
        title: title,
        limit: printed[title] == null ? '' : '(Any-${printed[title]!.choose})',
        note: printed[title]?.note,
        items: [
          for (final item in <String>{
            ...?printed[title]?.items,
            ...?saved[title]?.picks,
          })
            (name: item, chosen: saved[title]?.picks.contains(item) ?? false),
          for (final item in saved[title]?.custom ?? const <CustomItem>[])
            (name: '${item.name} (custom)', chosen: true),
        ],
      ),
    if (booking.included.isNotEmpty)
      (
        title: 'INCLUDED ITEMS',
        limit: '',
        note: null,
        items: [
          for (final item in booking.included) (name: item, chosen: true),
        ],
      ),
  ];
}

/// Only what was chosen in [booking], without the sections left empty.
List<SheetSection> chosenSheet(Booking booking) => [
  for (final section in bookingSheet(booking))
    if (section.items.any((item) => item.chosen))
      (
        title: section.title,
        limit: section.limit,
        note: section.note,
        items: section.items.where((item) => item.chosen).toList(),
      ),
];

String formatEventDate(DateTime? date) => date == null
    ? ''
    : '${'${date.day}'.padLeft(2, '0')}-'
          '${'${date.month}'.padLeft(2, '0')}-${date.year}';
