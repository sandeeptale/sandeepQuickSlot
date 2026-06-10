import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../repositories/firestore_repository.dart';
import 'booking_state.dart';

class BookingCubit extends Cubit<BookingState> {
  final FirestoreRepository _repository;
  StreamSubscription? _subscription;

  BookingCubit(this._repository) : super(BookingInitial());

  void loadMyBookings() {
    emit(BookingLoading());
    _subscription?.cancel();
    _subscription = _repository.getUserBookings().listen(
      (bookings) {
        emit(BookingLoaded(bookings));
      },
      onError: (e) {
        emit(BookingError(e.toString()));
      },
    );
  }

  Future<void> cancelBooking(String bookingId) async {
    try {
      await _repository.cancelBooking(bookingId);
    } catch (e) {
      emit(BookingError(e.toString()));
    }
  }

  @override
  Future<void> close() {
    _subscription?.cancel();
    return super.close();
  }
}
