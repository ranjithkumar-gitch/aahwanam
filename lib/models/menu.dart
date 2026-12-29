/// One "choose any N" group on a banquet package, e.g. WELCOME DRINK (Any-1).
class MenuSection {
  const MenuSection(this.title, this.choose, this.items, {this.note});

  final String title;
  final int choose;
  final List<String> items;
  final String? note;
}

/// A banquet package with a fixed price per guest.
class MenuPackage {
  const MenuPackage({
    required this.name,
    required this.price,
    required this.sections,
    required this.included,
  });

  final String name;
  final int price;
  final List<MenuSection> sections;
  final List<String> included;
}

/// An optional add-on, priced per guest.
class ExtraItem {
  const ExtraItem(this.name, this.price, {this.details, this.minGuests = 0});

  final String name;
  final int price;
  final String? details;
  final int minGuests;
}

enum FoodType { veg, nonVeg, egg, both, unmarked }

class RestaurantItem {
  const RestaurantItem(
    this.name,
    this.price, {
    this.type = FoodType.unmarked,
    this.chefSpecial = false,
    this.spicy = false,
  });

  final String name;

  /// As printed. Several prices match the variants in the name, in order.
  final String price;
  final FoodType type;
  final bool chefSpecial;
  final bool spicy;
}

class RestaurantSection {
  const RestaurantSection(this.title, this.items);

  final String title;
  final List<RestaurantItem> items;
}

/// A dish the guest added to a section from outside their package's list.
class CustomItem {
  const CustomItem({required this.name, required this.source, this.price});

  CustomItem.fromMap(Map<Object?, Object?> map)
    : name = '${map['name']}',
      source = map['source'] as String? ?? '',
      price = map['menuPrice'] as String?;

  final String name;

  /// The category the dish came from.
  final String source;

  /// Restaurant menu price, when it came from that menu.
  final String? price;

  Map<String, Object?> toMap() => {
    'name': name,
    'source': source,
    'menuPrice': price,
  };

  @override
  bool operator ==(Object other) =>
      other is CustomItem &&
      other.name == name &&
      other.source == source &&
      other.price == price;

  @override
  int get hashCode => Object.hash(name, source, price);
}
