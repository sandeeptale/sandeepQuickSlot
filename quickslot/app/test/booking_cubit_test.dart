import 'package:flutter_test/flutter_test.dart';
import '../lib/cubits/booking_cubit.dart';
import '../lib/cubits/booking_state.dart';
import '../lib/repositories/firestore_repository.dart';
import '../lib/models/booking.dart';

class MockFirestoreRepository extends FirestoreRepository {
  bool shouldFail = false;
  bool cancelBookingCalled = false;
  String? deletedBookingId;

  @override
  String? get currentUserId => 'test_user_id';

  @override
  Stream<List<Booking>> getUserBookings() {
    return Stream.value([
      Booking(
        id: 'venue_1_2026-06-10_10',
        venueId: 'venue_1',
        userId: 'test_user_id',
        date: '2026-06-10',
        hour: 10,
        venueName: 'Test Venue',
        createdAt: DateTime(2026, 6, 10),
      ),
    ]);
  }

  @override
  Future<void> cancelBooking(String bookingId) async {
    cancelBookingCalled = true;
    deletedBookingId = bookingId;
    if (shouldFail) {
      throw Exception('Cancellation error');
    }
  }
}

void main() {
  group('BookingCubit Tests', () {
    late MockFirestoreRepository mockRepository;
    late BookingCubit bookingCubit;

    setUp(() {
      mockRepository = MockFirestoreRepository();
      bookingCubit = BookingCubit(mockRepository);
    });

    tearDown(() {
      bookingCubit.close();
    });

    test('initial state is BookingInitial', () {
      expect(bookingCubit.state, BookingInitial());
    });

    test('loadMyBookings emits BookingLoaded with user bookings list', () async {
      bookingCubit.loadMyBookings();
      
      await expectLater(
        bookingCubit.stream,
        emits(isA<BookingLoaded>()),
      );

      final state = bookingCubit.state as BookingLoaded;
      expect(state.bookings.length, 1);
      expect(state.bookings.first.venueName, 'Test Venue');
    });

    test('cancelBooking calls repository to delete booking document', () async {
      await bookingCubit.cancelBooking('venue_1_2026-06-10_10');
      expect(mockRepository.cancelBookingCalled, true);
      expect(mockRepository.deletedBookingId, 'venue_1_2026-06-10_10');
    });

    test('cancelBooking failure updates state with error message', () async {
      mockRepository.shouldFail = true;
      await bookingCubit.cancelBooking('venue_1_2026-06-10_10');
      expect(bookingCubit.state, isA<BookingError>());
    });
  });
}
