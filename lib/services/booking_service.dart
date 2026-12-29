import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/booking.dart';

abstract interface class BookingService {
  /// Returns an ID to pass to [save]. Reusing it makes retries safe.
  String newBookingId(String userId);

  Future<void> save(String userId, String bookingId, Map<String, Object?> data);

  /// Replaces the given fields of an existing booking. Fails if it is gone.
  Future<void> update(
    String userId,
    String bookingId,
    Map<String, Object?> data,
  );

  Future<void> delete(String userId, String bookingId);

  /// The user's bookings, newest first, updating as they change.
  Stream<List<Booking>> watch(String userId);
}

class FirestoreBookingService implements BookingService {
  CollectionReference<Map<String, dynamic>> _bookings(String userId) =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('bookings');

  @override
  Stream<List<Booking>> watch(String userId) => _bookings(userId)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map(
        (snapshot) => [
          for (final doc in snapshot.docs) Booking.fromMap(doc.id, doc.data()),
        ],
      );

  @override
  Future<void> update(
    String userId,
    String bookingId,
    Map<String, Object?> data,
  ) => _bookings(userId)
      .doc(bookingId)
      .update({...data, 'updatedAt': FieldValue.serverTimestamp()})
      .timeout(const Duration(seconds: 15));

  @override
  Future<void> delete(String userId, String bookingId) => _bookings(
    userId,
  ).doc(bookingId).delete().timeout(const Duration(seconds: 15));

  @override
  String newBookingId(String userId) => _bookings(userId).doc().id;

  @override
  Future<void> save(
    String userId,
    String bookingId,
    Map<String, Object?> data,
  ) => _bookings(userId)
      .doc(bookingId)
      .set({...data, 'createdAt': FieldValue.serverTimestamp()})
      // Firestore waits indefinitely when it can't reach the database.
      .timeout(const Duration(seconds: 15));
}
