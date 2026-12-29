import 'package:flutter/material.dart';

import '../data/banquet_menu.dart';
import '../models/booking.dart';
import '../models/menu.dart';
import '../models/menu_selection.dart';
import '../services/auth_service.dart';
import '../services/booking_service.dart';
import '../theme.dart';
import '../widgets/brochure.dart';
import 'custom_item_picker.dart';
import 'review_screen.dart';

/// The package's checklist, laid out in columns like the printed menu.
class PackageMenuScreen extends StatefulWidget {
  const PackageMenuScreen({
    super.key,
    required this.selection,
    required this.user,
    required this.bookings,
    this.editing,
  });

  final MenuSelection selection;
  final AppUser user;
  final BookingService bookings;

  /// The saved booking being changed, or null for a new one.
  final Booking? editing;

  @override
  State<PackageMenuScreen> createState() => _PackageMenuScreenState();
}

class _PackageMenuScreenState extends State<PackageMenuScreen> {
  MenuSelection get _selection => widget.selection;

  @override
  void dispose() {
    _selection.dispose();
    super.dispose();
  }

  void _toggle(MenuSection section, String item) {
    if (_selection.toggle(section, item)) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'You can choose ${section.choose} from ${section.title}. '
            'Remove one first.',
          ),
        ),
      );
  }

  Future<void> _addCustom(MenuSection section) async {
    final items = await Navigator.of(context).push(
      MaterialPageRoute<Set<CustomItem>>(
        fullscreenDialog: true,
        builder: (_) => CustomItemPicker(
          package: _selection.package,
          sectionTitle: section.title,
          limit: section.choose,
          initial: _selection.customFor(section).toSet(),
        ),
      ),
    );
    if (items != null && mounted) _selection.setCustom(section, items);
  }

  Future<void> _continue() async {
    final missing = [
      for (final s in _selection.package.sections)
        if (!_selection.isComplete(s)) s.title,
    ];
    if (missing.isNotEmpty) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Some categories are incomplete'),
          content: SingleChildScrollView(
            child: Text('Still to choose:\n\n${missing.join('\n')}'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Continue anyway'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Keep choosing'),
            ),
          ],
        ),
      );
      if (proceed != true || !mounted) return;
    }
    final updated = await Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => ReviewScreen(
          selection: _selection,
          user: widget.user,
          bookings: widget.bookings,
          editing: widget.editing,
        ),
      ),
    );
    if (updated == true && mounted) Navigator.of(context).pop();
  }

  /// Splits the sections, in order, into columns of similar height.
  List<List<MenuSection>> _columns(int count) {
    final sections = _selection.package.sections;
    int height(MenuSection s) => s.items.length + 4;
    final total = sections.fold(0, (sum, s) => sum + height(s));
    final columns = List.generate(count, (_) => <MenuSection>[]);
    var used = 0;
    for (final section in sections) {
      final middle = used + height(section) / 2;
      final index = (middle * count / total).floor().clamp(0, count - 1);
      columns[index].add(section);
      used += height(section);
    }
    return columns;
  }

  Widget _extraTile(ExtraItem extra) => CheckboxListTile(
    dense: true,
    contentPadding: EdgeInsets.zero,
    controlAffinity: ListTileControlAffinity.leading,
    value: _selection.extras.contains(extra),
    onChanged: (_) => _selection.toggleExtra(extra),
    title: Text(
      '${extra.name} - ₹${extra.price}/-'
      '${extra.minGuests > 0 ? ' (Min ${extra.minGuests}Pax)' : ''}',
    ),
    subtitle: extra.details == null ? null : Text(extra.details!),
  );

  @override
  Widget build(BuildContext context) {
    final package = _selection.package;
    return ListenableBuilder(
      listenable: _selection,
      builder: (context, _) => BrochureScaffold(
        title: widget.editing == null ? 'Choose your menu' : 'Edit your menu',
        body: LayoutBuilder(
          builder: (context, constraints) {
            final count = (constraints.maxWidth / 320).floor().clamp(1, 4);
            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: BrochurePill(
                      '${package.name.toUpperCase()} - ₹ ${package.price}',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final (i, column) in _columns(count).indexed)
                        Expanded(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              border: i == 0
                                  ? null
                                  : const Border(
                                      left: BorderSide(
                                        color: Colors.white,
                                        width: 3,
                                      ),
                                    ),
                            ),
                            child: Column(
                              children: [
                                for (final section in column)
                                  _SectionCard(
                                    section: section,
                                    selection: _selection,
                                    onToggle: (i) => _toggle(section, i),
                                    onAddCustom: () => _addCustom(section),
                                  ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                  _MenuCard(
                    title: 'INCLUDED ITEMS',
                    children: [
                      Wrap(
                        spacing: 12,
                        children: [
                          for (final item in package.included)
                            SizedBox(
                              width: 170,
                              child: BrochureCheck((name: item, chosen: true)),
                            ),
                        ],
                      ),
                    ],
                  ),
                  _MenuCard(
                    title: 'LIQUOR MENU - ₹ ${liquorMenu.price}',
                    pill: true,
                    children: [_extraTile(liquorMenu), const Text(liquorNote)],
                  ),
                  _MenuCard(
                    title: 'EXTRA ITEMS',
                    pill: true,
                    children: [
                      for (final extra in extraItems) _extraTile(extra),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
        bottomBar: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '₹${_selection.pricePerGuest} per guest',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.brochureMaroon,
                      ),
                    ),
                    Text(
                      '${_selection.completedSections} of '
                      '${package.sections.length} categories chosen',
                    ),
                  ],
                ),
              ),
              FilledButton(onPressed: _continue, child: const Text('Continue')),
            ],
          ),
        ),
      ),
    );
  }
}

const _chosenStyle = TextStyle(
  fontSize: 14,
  color: AppColors.brochureMaroon,
  fontWeight: FontWeight.bold,
);

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.section,
    required this.selection,
    required this.onToggle,
    required this.onAddCustom,
  });

  final MenuSection section;
  final MenuSelection selection;
  final ValueChanged<String> onToggle;
  final VoidCallback onAddCustom;

  @override
  Widget build(BuildContext context) {
    final picks = selection.picksFor(section);
    return _MenuCard(
      title: section.title,
      hint:
          '(Any-${section.choose})'
          '${section.note == null ? '' : ' ${section.note}'}',
      complete: selection.isComplete(section),
      children: [
        for (final item in section.items)
          CheckboxListTile(
            key: ValueKey('${section.title}/$item'),
            dense: true,
            visualDensity: VisualDensity.compact,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: picks.contains(item),
            onChanged: (_) => onToggle(item),
            title: Text(
              item,
              style: picks.contains(item)
                  ? _chosenStyle
                  : const TextStyle(fontSize: 14),
            ),
          ),
        for (final item in selection.customFor(section))
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: const Icon(
              Icons.check_box,
              color: AppColors.brochureMaroon,
            ),
            title: Text(item.name, style: _chosenStyle),
            subtitle: Text('Custom · ${item.source}'),
            trailing: IconButton(
              tooltip: 'Remove ${item.name}',
              icon: const Icon(Icons.close),
              onPressed: () => selection.removeCustom(section, item),
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: ValueKey('custom/${section.title}'),
            onPressed: onAddCustom,
            icon: const Icon(Icons.add),
            label: const Text('Custom item'),
          ),
        ),
      ],
    );
  }
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({
    required this.title,
    required this.children,
    this.hint,
    this.complete = false,
    this.pill = false,
  });

  final String title;
  final String? hint;
  final bool complete;

  /// Shows the title on a maroon plate, as the brochure does for extras.
  final bool pill;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (pill)
            Align(alignment: Alignment.centerLeft, child: BrochurePill(title))
          else
            Row(
              children: [
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      text: title,
                      style: const TextStyle(
                        color: AppColors.brochureMaroon,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                      children: [
                        if (hint != null)
                          TextSpan(
                            text: ' $hint',
                            style: const TextStyle(
                              color: AppColors.brochureInk,
                              fontWeight: FontWeight.normal,
                              fontSize: 14,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (complete)
                  const Icon(
                    Icons.check_circle,
                    color: AppColors.brochureMaroon,
                    size: 20,
                    semanticLabel: 'Complete',
                  ),
              ],
            ),
          const SizedBox(height: 6),
          ...children,
        ],
      ),
    );
  }
}
