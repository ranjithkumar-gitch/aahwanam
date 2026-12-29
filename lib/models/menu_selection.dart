import 'package:flutter/foundation.dart';

import '../data/banquet_menu.dart';
import 'booking.dart';
import 'menu.dart';

/// Everything the guest has chosen for one package.
class MenuSelection extends ChangeNotifier {
  MenuSelection(this.package);

  /// The choices of a saved booking, to edit them. Null if its package is no
  /// longer offered.
  static MenuSelection? fromBooking(Booking booking) {
    final package = menuPackages
        .where((p) => p.name == booking.package)
        .firstOrNull;
    if (package == null) return null;
    final selection = MenuSelection(package);
    for (final section in package.sections) {
      final saved = booking.sections
          .where((s) => s.title == section.title)
          .firstOrNull;
      if (saved == null) continue;
      selection._picks[section.title] = saved.picks
          .where(section.items.contains)
          .toSet();
      selection._custom[section.title] = [...saved.custom];
    }
    for (final name in booking.extras) {
      selection._extras.addAll(
        [liquorMenu, ...extraItems].where((e) => e.name == name),
      );
    }
    return selection;
  }

  final MenuPackage package;
  final Map<String, Set<String>> _picks = {};
  final Map<String, List<CustomItem>> _custom = {};
  final Set<ExtraItem> _extras = {};

  Set<String> picksFor(MenuSection section) =>
      Set.unmodifiable(_picks[section.title] ?? const <String>{});

  List<CustomItem> customFor(MenuSection section) =>
      List.unmodifiable(_custom[section.title] ?? const <CustomItem>[]);

  Set<ExtraItem> get extras => Set.unmodifiable(_extras);

  /// Selects or clears [item]. Returns false if the section is already full.
  ///
  /// In an "Any-1" section, choosing another item replaces the first.
  /// Custom items count towards the limit.
  bool toggle(MenuSection section, String item) {
    final picks = _picks.putIfAbsent(section.title, () => {});
    if (!picks.remove(item)) {
      if (section.choose == 1) {
        picks.clear();
        _custom.remove(section.title);
      } else if (_count(section) >= section.choose) {
        return false;
      }
      picks.add(item);
    }
    notifyListeners();
    return true;
  }

  int _count(MenuSection section) =>
      picksFor(section).length + customFor(section).length;

  /// Sets the custom items, dropping the earliest package choices if the
  /// section would go over its limit.
  void setCustom(MenuSection section, Iterable<CustomItem> items) {
    final custom = items.take(section.choose).toList();
    _custom[section.title] = custom;
    final picks = _picks[section.title];
    while (picks != null &&
        picks.isNotEmpty &&
        picks.length + custom.length > section.choose) {
      picks.remove(picks.first);
    }
    notifyListeners();
  }

  void removeCustom(MenuSection section, CustomItem item) {
    _custom[section.title]?.remove(item);
    notifyListeners();
  }

  void toggleExtra(ExtraItem item) {
    if (!_extras.remove(item)) _extras.add(item);
    notifyListeners();
  }

  /// A custom item can stand in for one of the package's own dishes.
  bool isComplete(MenuSection section) => _count(section) >= section.choose;

  int get completedSections => package.sections.where(isComplete).length;

  bool get hasCustomItems => _custom.values.any((items) => items.isNotEmpty);

  /// Excludes GST and custom items, which the hotel prices separately.
  int get pricePerGuest =>
      package.price + _extras.fold(0, (sum, extra) => sum + extra.price);

  Map<String, Object?> toMap() => {
    'package': package.name,
    'packagePrice': package.price,
    'pricePerGuest': pricePerGuest,
    'sections': [
      for (final section in package.sections)
        {
          'title': section.title,
          'items': picksFor(section).toList(),
          'customItems': [for (final i in customFor(section)) i.toMap()],
        },
    ],
    'included': package.included,
    'extras': [
      for (final extra in _extras) {'name': extra.name, 'price': extra.price},
    ],
  };
}
