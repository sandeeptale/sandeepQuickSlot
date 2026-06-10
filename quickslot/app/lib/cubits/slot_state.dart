import 'package:equatable/equatable.dart';

abstract class SlotState extends Equatable {
  const SlotState();
  @override
  List<Object?> get props => [];
}

class SlotInitial extends SlotState {}

class SlotBookingInProgress extends SlotState {}

class SlotBookingSuccess extends SlotState {
  final String message;
  const SlotBookingSuccess(this.message);

  @override
  List<Object?> get props => [message];
}

class SlotBookingFailure extends SlotState {
  final String message;
  final bool isAlreadyTaken;

  const SlotBookingFailure(this.message, {this.isAlreadyTaken = false});

  @override
  List<Object?> get props => [message, isAlreadyTaken];
}
