import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../repositories/firestore_repository.dart';
import '../models/booking.dart';
import 'slot_state.dart';

class SlotCubit extends Cubit<SlotState> {
  final FirestoreRepository _repository;

  SlotCubit(this._repository) : super(SlotInitial());

  Stream<List<Booking>> getBookingsStream(String venueId, String date) {
    return _repository.getBookingsForVenueAndDate(venueId, date);
  }

  Future<void> bookSlot({
    required String venueId,
    required String date,
    required int hour,
    required String venueName,
  }) async {
    emit(SlotBookingInProgress());
    try {
      await _repository.bookSlot(
        venueId: venueId,
        date: date,
        hour: hour,
        venueName: venueName,
      );
      emit(const SlotBookingSuccess('Slot booked successfully!'));
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied' || e.code == 'already-exists') {
        emit(const SlotBookingFailure(
          'Slot was just taken.',
          isAlreadyTaken: true,
        ));
      } else {
        emit(SlotBookingFailure(e.message ?? 'An error occurred.'));
      }
    } on TimeoutException {
      emit(const SlotBookingFailure('Connection timed out. Please check your internet connection and try again.'));
    } catch (e) {
      emit(SlotBookingFailure(e.toString()));
    }
  }

  void reset() {
    emit(SlotInitial());
  }
}
