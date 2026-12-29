import 'package:flutter/material.dart';

import '../data/banquet_menu.dart';
import '../models/menu.dart';
import '../models/menu_selection.dart';
import '../services/auth_service.dart';
import '../services/booking_service.dart';
import '../theme.dart';
import '../widgets/brochure.dart';
import 'booking_calendar_screen.dart';
import 'bookings_screen.dart';
import 'package_menu_screen.dart';

/// Lets the guest choose the Standard, Classic or Premium package.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.user,
    required this.auth,
    required this.bookings,
  });

  final AppUser user;
  final AuthService auth;
  final BookingService bookings;

  void _open(BuildContext context, MenuPackage package) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PackageMenuScreen(
          selection: MenuSelection(package),
          user: user,
          bookings: bookings,
        ),
      ),
    );
  }

  void _openBookings(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => BookingsScreen(user: user, bookings: bookings),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.maroonDeep,
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'Aahwanam Elite Grand',
            style: displayStyle.copyWith(fontSize: 21, color: AppColors.cream),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'My bookings',
            icon: const Icon(Icons.event_note),
            onPressed: () => _openBookings(context),
          ),
          IconButton(
            tooltip: 'Booking calendar',
            icon: const Icon(Icons.calendar_month),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    BookingCalendarScreen(userId: user.id, bookings: bookings),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: auth.signOut,
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Hero(onBookings: () => _openBookings(context)),
            const SizedBox(height: 48),
            const _SectionTitle(
              'Choose your package',
              'Every package is priced per guest',
            ),
            const SizedBox(height: 28),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 24,
                runSpacing: 24,
                children: [
                  for (final package in menuPackages)
                    _PackageCard(
                      package: package,
                      dark: package == menuPackages.last,
                      onTap: () => _open(context, package),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 64),
            const _SectionTitle('Our spaces', 'Restaurant, halls and rooms'),
            const SizedBox(height: 28),
            const _Gallery(),
            const SizedBox(height: 64),
            const _Footer(),
          ],
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.onBookings});

  final VoidCallback onBookings;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 700;
    return PhotoBackdrop(
      'banquet_hall',
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 24, vertical: wide ? 72 : 44),
        child: Column(
          children: [
            BrochureLogo(width: wide ? 380 : 270, onDark: true),
            const SizedBox(height: 28),
            Text(
              'Plan your celebration',
              textAlign: TextAlign.center,
              style: displayStyle.copyWith(
                fontSize: wide ? 48 : 32,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Choose a package, pick your dishes and send your request',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
            const SizedBox(height: 28),
            OutlinedButton.icon(
              onPressed: onBookings,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.cream,
                side: const BorderSide(color: AppColors.gold, width: 1.5),
                minimumSize: const Size(0, 50),
                padding: const EdgeInsets.symmetric(horizontal: 26),
              ),
              icon: const Icon(Icons.event_note, size: 20),
              label: const Text('View my bookings'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, this.subtitle);

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        title,
        textAlign: TextAlign.center,
        style: displayStyle.copyWith(
          fontSize: 34,
          color: AppColors.brochureMaroon,
        ),
      ),
      const SizedBox(height: 12),
      Container(width: 64, height: 2, color: AppColors.goldDeep),
      const SizedBox(height: 12),
      Text(subtitle, textAlign: TextAlign.center),
    ],
  );
}

class _PackageCard extends StatefulWidget {
  const _PackageCard({
    required this.package,
    required this.dark,
    required this.onTap,
  });

  final MenuPackage package;

  /// Maroon and gold instead of white.
  final bool dark;
  final VoidCallback onTap;

  @override
  State<_PackageCard> createState() => _PackageCardState();
}

class _PackageCardState extends State<_PackageCard> {
  bool _active = false;

  @override
  Widget build(BuildContext context) {
    final package = widget.package;
    final dark = widget.dark;
    final dishes = package.sections.fold(0, (sum, s) => sum + s.choose);
    final accent = dark ? AppColors.gold : AppColors.brochureMaroon;
    final text = dark ? Colors.white : AppColors.brochureInk;
    final radius = BorderRadius.circular(20);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      width: 320,
      transform: Matrix4.translationValues(0, _active ? -6 : 0, 0),
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? const [AppColors.brochureMaroon, AppColors.maroonDeep]
              : const [Colors.white, Colors.white],
        ),
        border: Border.all(
          color: _active || dark ? AppColors.goldDeep : const Color(0x55B88A2B),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.maroonDeep.withValues(
              alpha: _active ? 0.28 : 0.12,
            ),
            blurRadius: _active ? 32 : 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: widget.onTap,
          onHover: (v) => setState(() => _active = v),
          onFocusChange: (v) => setState(() => _active = v),
          child: Padding(
            padding: const EdgeInsets.all(30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  package.name,
                  style: displayStyle.copyWith(fontSize: 28, color: accent),
                ),
                const SizedBox(height: 14),
                Text.rich(
                  TextSpan(
                    text: '₹${package.price}',
                    style: TextStyle(
                      fontSize: 44,
                      fontWeight: FontWeight.w600,
                      color: text,
                    ),
                    children: const [
                      TextSpan(
                        text: '  per guest',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Divider(height: 1, color: accent.withValues(alpha: 0.3)),
                const SizedBox(height: 18),
                for (final line in [
                  'Choose $dishes dishes',
                  '${package.sections.length} menu categories',
                  '${package.included.length} items included',
                  'Custom items on request',
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        Icon(
                          Icons.check_circle_outline,
                          size: 20,
                          color: dark ? AppColors.gold : AppColors.goldDeep,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(line, style: TextStyle(color: text)),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: widget.onTap,
                  style: FilledButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: dark ? AppColors.maroonDeep : Colors.white,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text('Select ${package.name}'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The brochure's photos: a grid on wide screens, a swipeable row on phones.
class _Gallery extends StatelessWidget {
  const _Gallery();

  // Captions as printed.
  static const _photos = [
    ('banquet_hall', 'Banquet Halls'),
    ('restaurant', 'Restaurant with Beautiful Ambience'),
    (
      'private_dining',
      'Private Dining Room for Kitties, Meetings & Family Gatherings',
    ),
    ('luxury_room', 'Luxury Rooms'),
    ('kids_play_area', 'Kids Play Area'),
  ];

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.sizeOf(context).width < 800) {
      return SizedBox(
        height: 190,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemCount: _photos.length,
          separatorBuilder: (_, _) => const SizedBox(width: 14),
          itemBuilder: (_, i) => SizedBox(width: 290, child: _tile(_photos[i])),
        ),
      );
    }
    Widget row(double height, Iterable<(String, String)> photos) => SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [for (final p in photos) Expanded(child: _tile(p))],
      ),
    );
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 1080),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          spacing: 16,
          children: [row(280, _photos.take(2)), row(200, _photos.skip(2))],
        ),
      ),
    );
  }

  static Widget _tile((String, String) photo) => ClipRRect(
    borderRadius: BorderRadius.circular(16),
    child: Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/images/photos/${photo.$1}.jpg',
          fit: BoxFit.cover,
          filterQuality: FilterQuality.medium,
          excludeFromSemantics: true,
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.center,
              end: Alignment.bottomCenter,
              colors: [Colors.transparent, Color(0xE62A0805)],
            ),
          ),
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 14,
          child: Text(
            photo.$2,
            style: displayStyle.copyWith(fontSize: 17, color: Colors.white),
          ),
        ),
      ],
    ),
  );
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: AppColors.maroonDeep,
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: DefaultTextStyle(
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: 'Rubik',
          color: Colors.white,
          fontSize: 14,
          height: 1.6,
        ),
        child: Column(
          children: [
            Text(
              'FOR ENQUIRIES',
              style: TextStyle(color: AppColors.gold, letterSpacing: 2),
            ),
            SizedBox(height: 8),
            // Non-breaking spaces keep each number on one line.
            Text(
              '+91\u00A09593\u00A022\u00A033\u00A044,  '
              '+91\u00A09593\u00A033\u00A044\u00A055',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 16),
            Text(
              'Plot No. 17 & 18, 5-5-1864, Indira Nagar, '
              'Lane Opposite Vanasthalipuram D-Mart,\n'
              'Mansoorabad Road, Hyderabad - 500 070.',
            ),
            Text('aahwanamelitegrand@gmail.com'),
          ],
        ),
      ),
    ),
  );
}
