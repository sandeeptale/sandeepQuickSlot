import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/venue.dart';
import '../models/booking.dart';

class FirestoreRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  FirestoreRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance {
    // Enable offline cache persistence by default
    _firestore.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
  }

  String? get currentUserId => _auth.currentUser?.uid;

  // GET /venues (one-time fetch)
  Stream<List<Venue>> getVenues() {
    return Stream.fromFuture(
      _firestore.collection('venues').get().then((snapshot) {
        return snapshot.docs.map((doc) => Venue.fromFirestore(doc.data(), doc.id)).toList();
      }),
    );
  }

  // GET /venues/{id}/slots?date= (one-time fetch)
  Stream<List<Booking>> getBookingsForVenueAndDate(String venueId, String date) {
    return Stream.fromFuture(
      _firestore
          .collection('bookings')
          .where('venueId', isEqualTo: venueId)
          .where('date', isEqualTo: date)
          .get()
          .then((snapshot) {
        return snapshot.docs.map((doc) => Booking.fromFirestore(doc.data(), doc.id)).toList();
      }),
    );
  }

  // GET /users/{id}/bookings (one-time fetch)
  Stream<List<Booking>> getUserBookings() {
    final uid = currentUserId;
    if (uid == null) return Stream.value([]);
    
    return Stream.fromFuture(
      _firestore
          .collection('bookings')
          .where('userId', isEqualTo: uid)
          .get()
          .then((snapshot) {
        final list = snapshot.docs.map((doc) => Booking.fromFirestore(doc.data(), doc.id)).toList();
        // Sort bookings chronologically (date & hour descending) client-side
        list.sort((a, b) {
          final dateCompare = b.date.compareTo(a.date);
          if (dateCompare != 0) return dateCompare;
          return b.hour.compareTo(a.hour);
        });
        return list;
      }),
    );
  }

  // POST /bookings
  Future<void> bookSlot({
    required String venueId,
    required String date,
    required int hour,
    required String venueName,
  }) async {
    final uid = currentUserId;
    if (uid == null) {
      throw Exception('User is not authenticated.');
    }

    final bookingId = '${venueId}_${date}_$hour';
    final bookingRef = _firestore.collection('bookings').doc(bookingId);

    final booking = Booking(
      id: bookingId,
      userId: uid,
      venueId: venueId,
      date: date,
      hour: hour,
      venueName: venueName,
      createdAt: DateTime.now(),
    );

    // Atomic set: fails if document exists because rules prevent updates (allow update: false)
    await bookingRef.set(booking.toFirestore()).timeout(const Duration(seconds: 8));
  }

  // DELETE /bookings/{id}
  Future<void> cancelBooking(String bookingId) async {
    await _firestore.collection('bookings').doc(bookingId).delete();
  }

  // Seeder to populate initial mock venues
  Future<void> seedVenuesIfNeeded() async {
    final snap = await _firestore.collection('venues').limit(1).get().timeout(const Duration(seconds: 5));
    if (snap.docs.isNotEmpty) return;

    final mockVenues = [
      Venue(
        id: 'venue1', // Must not contain underscores because rules check prefix matches ^[^_]+_
        name: 'Grand Arena Badminton',
        address: '102 Sports Boulevard, Metro City',
        description: 'Premium indoor court with synthetic flooring and standard professional lighting.',
        imageUrl: 'https://images.unsplash.com/photo-1626224583764-f87db24ac4ea?w=600&auto=format&fit=crop&q=80',
      ),
      Venue(
        id: 'venue2',
        name: 'Silicon Hub Meeting Space',
        address: '404 Tech Tech Road, Innovation District',
        description: 'Equipped with ultra-fast Wi-Fi, 4K screen, smart whiteboard, and premium coffee.',
        imageUrl: 'https://images.unsplash.com/photo-1497366216548-37526070297c?w=600&auto=format&fit=crop&q=80',
      ),
      Venue(
        id: 'venue3',
        name: 'Wellness Sanctuary Spa',
        address: '77 Ocean View Lane, Peaceful Bay',
        description: 'Rejuvenate your body and mind with our expert therapists and soothing ambience.',
        imageUrl: 'https://images.unsplash.com/photo-1540555700478-4be289fbecef?w=600&auto=format&fit=crop&q=80',
      ),
    ];

    final batch = _firestore.batch();
    for (var v in mockVenues) {
      batch.set(_firestore.collection('venues').doc(v.id), v.toFirestore());
    }
    await batch.commit().timeout(const Duration(seconds: 5));
  }
}
