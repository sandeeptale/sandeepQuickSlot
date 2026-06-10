import 'package:flutter_test/flutter_test.dart';

// Simulated Firestore Mock to test atomic composite ID constraints
class MockFirestoreDatabase {
  final Map<String, Map<String, dynamic>> _documents = {};

  Future<void> setDocument(String id, Map<String, dynamic> data) async {
    // If document already exists, block the set operation (mimicking "allow update: false")
    if (_documents.containsKey(id)) {
      throw Exception('Permission Denied: Document already exists (Update blocked)');
    }
    _documents[id] = data;
  }

  bool hasDocument(String id) => _documents.containsKey(id);
  void clear() => _documents.clear();
}

void main() {
  group('Atomic Booking Logic & Double-Booking Prevention Tests', () {
    late MockFirestoreDatabase mockDb;

    setUp(() {
      mockDb = MockFirestoreDatabase();
    });

    test('Creating a booking for the first time succeeds', () async {
      final bookingId = 'venue1_2026-06-15_10';
      final bookingData = {
        'userId': 'alice',
        'venueId': 'venue1',
        'date': '2026-06-15',
        'hour': 10,
        'createdAt': DateTime.now().toIso8601String(),
      };

      await mockDb.setDocument(bookingId, bookingData);
      expect(mockDb.hasDocument(bookingId), true);
    });

    test('Creating a booking with the same composite ID a second time fails atomically', () async {
      final bookingId = 'venue1_2026-06-15_10';
      
      final aliceBooking = {
        'userId': 'alice',
        'venueId': 'venue1',
        'date': '2026-06-15',
        'hour': 10,
        'createdAt': DateTime.now().toIso8601String(),
      };

      final bobBooking = {
        'userId': 'bob',
        'venueId': 'venue1',
        'date': '2026-06-15',
        'hour': 10,
        'createdAt': DateTime.now().toIso8601String(),
      };

      // Alice books the slot first - creation succeeds
      await mockDb.setDocument(bookingId, aliceBooking);
      expect(mockDb.hasDocument(bookingId), true);

      // Bob tries to book the same slot simultaneously - must fail with already exists/permission denied exception
      expect(
        () => mockDb.setDocument(bookingId, bobBooking),
        throwsA(isA<Exception>()),
      );
    });
  });
}
