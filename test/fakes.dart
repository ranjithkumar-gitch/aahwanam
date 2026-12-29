import 'dart:async';

import 'package:aahwanam/models/booking.dart';
import 'package:aahwanam/services/auth_service.dart';
import 'package:aahwanam/services/booking_service.dart';

class FakeAuth implements AuthService {
  final _users = StreamController<AppUser?>();

  FakeAuth() {
    _users.add(null);
  }

  @override
  late final Stream<AppUser?> userChanges = _users.stream;

  @override
  Future<void> signIn(String email, String password) async {
    if (password != 'secret1') {
      throw const AuthFailure('Incorrect email or password.');
    }
    _users.add(AppUser('u1', email));
  }

  @override
  Future<void> signUp(String email, String password) async =>
      _users.add(AppUser('u1', email));

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<void> signOut() async => _users.add(null);
}

class FakeBookings implements BookingService {
  final saved = <String, Map<String, Object?>>{};
  bool fail = false;

  final _changes = StreamController<void>.broadcast();

  List<Booking> _of(String userId) => [
    for (final MapEntry(:key, :value) in saved.entries)
      if (key.startsWith('$userId/'))
        Booking.fromMap(key.substring(userId.length + 1), value),
  ];

  @override
  Stream<List<Booking>> watch(String userId) => fail
      ? Stream.error(Exception('offline'))
      : Stream.multi((controller) {
          controller.add(_of(userId));
          final changes = _changes.stream.listen(
            (_) => controller.add(_of(userId)),
          );
          controller.onCancel = changes.cancel;
        });

  @override
  Future<void> update(
    String userId,
    String bookingId,
    Map<String, Object?> data,
  ) async {
    if (fail) throw Exception('offline');
    saved.update('$userId/$bookingId', (old) => {...old, ...data});
    _changes.add(null);
  }

  @override
  Future<void> delete(String userId, String bookingId) async {
    if (fail) throw Exception('offline');
    saved.remove('$userId/$bookingId');
    _changes.add(null);
  }

  @override
  String newBookingId(String userId) => 'b1';

  @override
  Future<void> save(
    String userId,
    String bookingId,
    Map<String, Object?> data,
  ) async {
    if (fail) throw Exception('offline');
    saved['$userId/$bookingId'] = data;
  }
}
