part of 'wrapped_admin_cubit.dart';

enum WrappedAdminAction { idle, loading, generating, publishing, unpublishing }

@freezed
abstract class WrappedAdminState with _$WrappedAdminState {
  const WrappedAdminState._();

  const factory WrappedAdminState({
    required int year,
    required DateTime availableUntil,
    WrappedCampaign? campaign,
    @Default(WrappedAdminAction.idle) WrappedAdminAction action,
    String? message,
  }) = _WrappedAdminState;

  bool get isBusy => action != WrappedAdminAction.idle;
}
