import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/venue.dart';
import '../models/slot.dart';
import '../models/booking.dart';

class BookingRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  BookingRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance {
    _firestore.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
  }

  Stream<List<Venue>> getVenues() {
    return _firestore.collection('venues').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => Venue.fromFirestore(doc.data(), doc.id)).toList();
    });
  }

  Stream<List<Slot>> getSlotsForVenue(String venueId) {
    return _firestore
        .collection('venues')
        .doc(venueId)
        .collection('slots')
        .snapshots()
        .map((snapshot) {
      final slots = snapshot.docs.map((doc) => Slot.fromFirestore(doc.data(), doc.id)).toList();
      slots.sort((a, b) => a.startTime.compareTo(b.startTime));
      return slots;
    });
  }

  String? get currentUserId => _auth.currentUser?.uid;

  Stream<List<Booking>> getUserBookings() {
    final userId = currentUserId;
    if (userId == null) return Stream.value([]);
    
    return _firestore
        .collection('bookings')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => Booking.fromFirestore(doc.data(), doc.id)).toList();
    });
  }

  Future<void> bookSlot({
    required String venueId,
    required String slotId,
    required String venueName,
    required String slotTime,
  }) async {
    final userId = currentUserId;
    if (userId == null) {
      throw Exception('User must be logged in to book a slot.');
    }

    final slotRef = _firestore
        .collection('venues')
        .doc(venueId)
        .collection('slots')
        .doc(slotId);
    
    final bookingRef = _firestore.collection('bookings').doc();

    await _firestore.runTransaction((transaction) async {
      final slotDoc = await transaction.get(slotRef);
      
      if (!slotDoc.exists) {
        throw Exception('Slot does not exist.');
      }

      final isBooked = slotDoc.data()?['isBooked'] ?? false;
      if (isBooked) {
        throw Exception('Slot is already booked by another user.');
      }

      transaction.update(slotRef, {
        'isBooked': true,
        'bookedBy': userId,
      });

      final bookingData = {
        'venueId': venueId,
        'slotId': slotId,
        'userId': userId,
        'venueName': venueName,
        'slotTime': slotTime,
        'createdAt': FieldValue.serverTimestamp(),
      };
      
      transaction.set(bookingRef, bookingData);
    });
  }

  Future<void> cancelBooking({
    required String bookingId,
    required String venueId,
    required String slotId,
  }) async {
    final userId = currentUserId;
    if (userId == null) {
      throw Exception('User must be logged in.');
    }

    final slotRef = _firestore
        .collection('venues')
        .doc(venueId)
        .collection('slots')
        .doc(slotId);
        
    final bookingRef = _firestore.collection('bookings').doc(bookingId);

    await _firestore.runTransaction((transaction) async {
      final slotDoc = await transaction.get(slotRef);
      if (slotDoc.exists) {
        final bookedBy = slotDoc.data()?['bookedBy'];
        if (bookedBy == userId) {
          transaction.update(slotRef, {
            'isBooked': false,
            'bookedBy': null,
          });
        }
      }
      transaction.delete(bookingRef);
    });
  }

  Future<void> seedMockDataIfNeeded() async {
    final venuesSnapshot = await _firestore.collection('venues').limit(1).get();
    if (venuesSnapshot.docs.isNotEmpty) {
      return;
    }

    final mockVenues = [
      Venue(
        id: 'venue_1',
        name: 'Grand Arena Badminton',
        description: 'Premium indoor court with synthetic flooring and standard professional lighting.',
        imageUrl: 'https://images.unsplash.com/photo-1626224583764-f87db24ac4ea?w=600&auto=format&fit=crop&q=80',
      ),
      Venue(
        id: 'venue_2',
        name: 'Silicon Hub Meeting Space',
        description: 'Equipped with ultra-fast Wi-Fi, 4K screen, smart whiteboard, and premium coffee.',
        imageUrl: 'https://images.unsplash.com/photo-1497366216548-37526070297c?w=600&auto=format&fit=crop&q=80',
      ),
      Venue(
        id: 'venue_3',
        name: 'Wellness Sanctuary Spa',
        description: 'Rejuvenate your body and mind with our expert therapists and soothing ambience.',
        imageUrl: 'https://images.unsplash.com/photo-1540555700478-4be289fbecef?w=600&auto=format&fit=crop&q=80',
      ),
    ];

    final Map<String, List<Map<String, String>>> mockSlots = {
      'venue_1': [
        {'start': '08:00', 'end': '09:00'},
        {'start': '09:30', 'end': '10:30'},
        {'start': '11:00', 'end': '12:00'},
        {'start': '13:00', 'end': '14:00'},
        {'start': '15:00', 'end': '16:00'},
        {'start': '17:00', 'end': '18:00'},
        {'start': '19:00', 'end': '20:00'},
      ],
      'venue_2': [
        {'start': '09:00', 'end': '10:00'},
        {'start': '10:00', 'end': '11:00'},
        {'start': '11:00', 'end': '12:00'},
        {'start': '13:00', 'end': '14:00'},
        {'start': '14:00', 'end': '15:00'},
        {'start': '15:00', 'end': '16:00'},
        {'start': '16:00', 'end': '17:00'},
      ],
      'venue_3': [
        {'start': '10:00', 'end': '11:30'},
        {'start': '12:00', 'end': '13:30'},
        {'start': '14:00', 'end': '15:30'},
        {'start': '16:00', 'end': '17:30'},
        {'start': '18:00', 'end': '19:30'},
      ],
    };

    final batch = _firestore.batch();

    for (var v in mockVenues) {
      final venueRef = _firestore.collection('venues').doc(v.id);
      batch.set(venueRef, v.toFirestore());

      final slots = mockSlots[v.id] ?? [];
      for (var i = 0; i < slots.length; i++) {
        final slotData = slots[i];
        final slotRef = venueRef.collection('slots').doc('slot_${i + 1}');
        batch.set(slotRef, {
          'venueId': v.id,
          'startTime': slotData['start'],
          'endTime': slotData['end'],
          'isBooked': false,
          'bookedBy': null,
        });
      }
    }

    await batch.commit();
  }
}
