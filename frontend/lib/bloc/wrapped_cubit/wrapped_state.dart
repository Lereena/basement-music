part of 'wrapped_cubit.dart';

@freezed
abstract class WrappedState with _$WrappedState {
  const WrappedState._();

  const factory WrappedState({UserWrapped? wrapped, @Default(false) bool seenLocally}) = _WrappedState;

  WrappedReport? get report => wrapped?.report;

  int get year => wrapped?.year ?? report?.year ?? DateTime.now().year;

  bool get isAvailable {
    final until = wrapped?.availableUntil;
    return wrapped?.available == true && report != null && (until == null || DateTime.now().isBefore(until));
  }

  bool get isSeen => seenLocally || (wrapped?.seen ?? false);

  bool get showBanner => isAvailable && !isSeen;
}
