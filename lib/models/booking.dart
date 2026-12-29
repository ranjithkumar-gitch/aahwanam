import 'menu.dart';

/// A saved booking request, as read back from the database.
class Booking {
  const Booking({
    required this.id,
    required this.package,
    required this.packagePrice,
    required this.pricePerGuest,
    required this.hostName,
    required this.address,
    required this.mobile,
    required this.mobile2,
    required this.eventDate,
    required this.session,
    required this.guests,
    required this.total,
    required this.status,
    required this.sections,
    required this.included,
    required this.extras,
    required this.instructions,
    required this.advancePaid,
    required this.receiptNumber,
    required this.gst,
  });

  factory Booking.fromMap(String id, Map<String, Object?> data) {
    String text(String key) => data[key] as String? ?? '';
    int number(String key) => (data[key] as num?)?.toInt() ?? 0;
    List<Map<Object?, Object?>> maps(Object? value) =>
        (value as List? ?? const []).cast<Map<Object?, Object?>>();

    return Booking(
      id: id,
      package: text('package'),
      packagePrice: number('packagePrice'),
      pricePerGuest: number('pricePerGuest'),
      hostName: text('hostName'),
      address: text('address'),
      mobile: text('mobile'),
      mobile2: text('mobile2'),
      eventDate: DateTime.tryParse(text('eventDate')),
      session: text('session'),
      guests: number('guests'),
      total: number('estimatedTotal'),
      status: text('status'),
      sections: [
        for (final section in maps(data['sections']))
          (
            title: '${section['title']}',
            picks: [
              for (final item in section['items'] as List? ?? const []) '$item',
            ],
            custom: [
              for (final item in maps(section['customItems']))
                CustomItem.fromMap(item),
            ],
          ),
      ],
      included: [
        for (final item in data['included'] as List? ?? const []) '$item',
      ],
      extras: [for (final extra in maps(data['extras'])) '${extra['name']}'],
      instructions: text('specialInstructions'),
      advancePaid: number('advancePaid'),
      receiptNumber: text('advanceReceiptNo'),
      gst: text('gst'),
    );
  }

  final String id;
  final String package;
  final int packagePrice;
  final int pricePerGuest;
  final String hostName;
  final String address;
  final String mobile;
  final String mobile2;
  final DateTime? eventDate;
  final String session;
  final int guests;
  final int total;
  final String status;
  final List<({String title, List<String> picks, List<CustomItem> custom})>
  sections;
  final List<String> included;
  final List<String> extras;
  final String instructions;

  /// Zero if none was entered.
  final int advancePaid;
  final String receiptNumber;

  /// A rate such as 18%, or a 15-character GST number.
  final String gst;

  /// Whether the hotel has confirmed or cancelled it.
  bool get isDecided => status == 'confirmed' || status == 'cancelled';

  /// Once the hotel has confirmed, changes have to go through the hotel.
  bool get canEdit => !isDecided;
  bool get canDelete => status != 'confirmed';

  String get statusText => switch (status) {
    'confirmed' => 'Confirmed',
    'cancelled' => 'Cancelled',
    _ => 'Awaiting confirmation',
  };
}
