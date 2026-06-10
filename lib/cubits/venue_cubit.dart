import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../repositories/firestore_repository.dart';
import 'venue_state.dart';

class VenueCubit extends Cubit<VenueState> {
  final FirestoreRepository _repository;
  StreamSubscription? _subscription;

  VenueCubit(this._repository) : super(VenueInitial());

  void loadVenues() {
    emit(VenueLoading());
    _subscription?.cancel();
    _subscription = _repository.getVenues().listen(
      (venues) {
        emit(VenueLoaded(venues));
      },
      onError: (e) {
        emit(VenueError(e.toString()));
      },
    );
  }

  Future<void> seedIfEmpty() async {
    try {
      await _repository.seedVenuesIfNeeded();
    } catch (_) {}
  }

  @override
  Future<void> close() {
    _subscription?.cancel();
    return super.close();
  }
}
