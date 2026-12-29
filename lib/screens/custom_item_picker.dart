import 'package:flutter/material.dart';

import '../data/banquet_menu.dart';
import '../data/restaurant_menu.dart';
import '../models/menu.dart';
import '../theme.dart';
import '../widgets/brochure.dart';

typedef _Entry = ({CustomItem item, RestaurantItem? dish});
typedef _Group = ({String title, List<_Entry> entries});

List<_Group> _packageGroups(MenuPackage package) => [
  for (final section in package.sections)
    (
      title: section.title,
      entries: [
        for (final name in section.items)
          (
            item: CustomItem(
              name: name,
              source: '${package.name}: ${section.title}',
            ),
            dish: null,
          ),
      ],
    ),
];

List<_Group> _restaurantGroups() => [
  for (final section in restaurantMenu)
    (
      title: section.title,
      entries: [
        for (final dish in section.items)
          (
            item: CustomItem(
              name: dish.name,
              source: 'Restaurant: ${section.title}',
              price: dish.price,
            ),
            dish: dish,
          ),
      ],
    ),
];

/// Picks dishes from the other packages or from the restaurant menu.
/// Pops with the chosen set, or null if cancelled.
class CustomItemPicker extends StatefulWidget {
  const CustomItemPicker({
    super.key,
    required this.package,
    required this.sectionTitle,
    required this.limit,
    required this.initial,
  });

  /// The guest's own package, which is left out of the choices.
  final MenuPackage package;
  final String sectionTitle;

  /// The section's "Any-N" limit.
  final int limit;
  final Set<CustomItem> initial;

  @override
  State<CustomItemPicker> createState() => _CustomItemPickerState();
}

class _CustomItemPickerState extends State<CustomItemPicker> {
  late final Set<CustomItem> _chosen = {...widget.initial};
  late final _packages = [
    for (final package in menuPackages)
      if (package.name != widget.package.name)
        (name: package.name, groups: _packageGroups(package)),
  ];
  final _restaurant = _restaurantGroups();
  String _query = '';

  void _toggle(CustomItem item) {
    if (widget.limit > 1 &&
        !_chosen.contains(item) &&
        _chosen.length >= widget.limit) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'You can choose ${widget.limit} for ${widget.sectionTitle}.',
            ),
          ),
        );
      return;
    }
    setState(() {
      if (_chosen.remove(item)) return;
      if (widget.limit == 1) _chosen.clear();
      _chosen.add(item);
    });
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: _packages.length + 1,
      child: BrochureScaffold(
        title: 'Custom item for ${widget.sectionTitle} (Any-${widget.limit})',
        appBarBottom: TabBar(
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: AppColors.cream,
          tabs: [
            for (final package in _packages) Tab(text: package.name),
            const Tab(text: 'Restaurant menu'),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                key: const Key('search'),
                onChanged: (v) =>
                    setState(() => _query = v.trim().toLowerCase()),
                decoration: const InputDecoration(
                  hintText: 'Search dishes',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  for (final package in _packages)
                    _GroupList(
                      groups: package.groups,
                      query: _query,
                      chosen: _chosen,
                      onToggle: _toggle,
                    ),
                  _GroupList(
                    groups: _restaurant,
                    query: _query,
                    chosen: _chosen,
                    onToggle: _toggle,
                    dark: true,
                  ),
                ],
              ),
            ),
          ],
        ),
        bottomBar: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton(
            onPressed: () => Navigator.pop(context, _chosen),
            child: Text('Save custom items (${_chosen.length})'),
          ),
        ),
      ),
    );
  }
}

class _GroupList extends StatefulWidget {
  const _GroupList({
    required this.groups,
    required this.query,
    required this.chosen,
    required this.onToggle,
    this.dark = false,
  });

  final List<_Group> groups;
  final String query;
  final Set<CustomItem> chosen;
  final ValueChanged<CustomItem> onToggle;

  /// Uses the restaurant menu's teal and cream colours.
  final bool dark;

  @override
  State<_GroupList> createState() => _GroupListState();
}

class _GroupListState extends State<_GroupList>
    with AutomaticKeepAliveClientMixin {
  String? _category;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final background = widget.dark ? AppColors.teal : Colors.transparent;
    final heading = widget.dark ? AppColors.cream : AppColors.brochureMaroon;
    final text = widget.dark ? Colors.white : AppColors.brochureInk;

    // Headings are strings and dishes are entries, so the list builds lazily.
    final rows = <Object>[];
    for (final group in widget.groups) {
      if (_category != null && group.title != _category) continue;
      final matches = group.entries.where(
        (e) => e.item.name.toLowerCase().contains(widget.query),
      );
      if (matches.isEmpty) continue;
      rows
        ..add(group.title)
        ..addAll(matches);
    }

    final showNotes = widget.dark && rows.isNotEmpty;
    return Material(
      color: background,
      child: Column(
        children: [
          SizedBox(
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                for (final title in [
                  null,
                  ...widget.groups.map((g) => g.title),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(
                        title ?? 'ALL',
                        style: TextStyle(
                          color: _category == title
                              ? Colors.white
                              : AppColors.brochureInk,
                        ),
                      ),
                      selected: _category == title,
                      onSelected: (_) => setState(() => _category = title),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: rows.isEmpty
                ? Center(
                    child: Text(
                      'No dishes found',
                      style: TextStyle(color: text),
                    ),
                  )
                : ListView.builder(
                    itemCount: rows.length + (showNotes ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == rows.length) return const _Notes();
                      final row = rows[index];
                      if (row is String) {
                        return Padding(
                          padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
                          child: Text(
                            row,
                            style: TextStyle(
                              color: heading,
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        );
                      }
                      final entry = row as _Entry;
                      final dish = entry.dish;
                      return CheckboxListTile(
                        dense: true,
                        controlAffinity: ListTileControlAffinity.leading,
                        side: BorderSide(color: text),
                        activeColor: widget.dark ? AppColors.cream : null,
                        checkColor: widget.dark ? AppColors.teal : null,
                        value: widget.chosen.contains(entry.item),
                        onChanged: (_) => widget.onToggle(entry.item),
                        title: Row(
                          children: [
                            if (dish != null &&
                                dish.type != FoodType.unmarked) ...[
                              _FoodMark(dish.type),
                              const SizedBox(width: 8),
                            ],
                            Expanded(
                              child: Text(
                                entry.item.name,
                                style: TextStyle(color: text, fontSize: 14),
                              ),
                            ),
                            if (dish?.chefSpecial ?? false) _chefIcon,
                            if (dish?.spicy ?? false) _spicyIcon,
                          ],
                        ),
                        secondary: entry.item.price == null
                            ? null
                            : Text(
                                entry.item.price!,
                                style: TextStyle(color: text, fontSize: 14),
                              ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

const _chefIcon = Icon(
  Icons.restaurant,
  size: 18,
  color: AppColors.cream,
  semanticLabel: 'Chef special',
);

const _spicyIcon = Icon(
  Icons.local_fire_department,
  size: 18,
  color: Colors.redAccent,
  semanticLabel: 'Spicy',
);

/// The legend and notes printed at the foot of the restaurant menu.
class _Notes extends StatelessWidget {
  const _Notes();

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(color: Colors.white);
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Wrap(
            spacing: 8,
            children: [
              _chefIcon,
              Text('CHEF SPECIAL', style: style),
              _spicyIcon,
              Text('SPICY', style: style),
            ],
          ),
          const SizedBox(height: 12),
          const Text('NOTE:', style: style),
          for (final note in restaurantNotes) Text('* $note', style: style),
        ],
      ),
    );
  }
}

class _FoodMark extends StatelessWidget {
  const _FoodMark(this.type);

  final FoodType type;

  @override
  Widget build(BuildContext context) {
    final (colors, label) = switch (type) {
      FoodType.veg => ([Colors.green], 'Veg'),
      FoodType.nonVeg => ([Colors.red], 'Non-veg'),
      FoodType.egg => ([Colors.amber], 'Egg'),
      FoodType.both => ([Colors.green, Colors.red], 'Veg or non-veg'),
      FoodType.unmarked => (<Color>[], ''),
    };
    return Semantics(
      label: label,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final color in colors)
            Container(
              width: 14,
              height: 14,
              margin: const EdgeInsets.only(right: 2),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: color, width: 2),
              ),
              child: Icon(Icons.circle, size: 7, color: color),
            ),
        ],
      ),
    );
  }
}
