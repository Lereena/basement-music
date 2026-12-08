import 'package:basement_music/models/wrapped.dart';
import 'package:basement_music/repositories/wrapped_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'wrapped_admin_cubit.freezed.dart';
part 'wrapped_admin_state.dart';

class WrappedAdminCubit extends Cubit<WrappedAdminState> {
  WrappedAdminCubit(this._repository, {int? year})
    : super(
        WrappedAdminState(
          year: year ?? DateTime.now().year,
          availableUntil: _defaultAvailableUntil(year ?? DateTime.now().year),
        ),
      );

  final WrappedRepository _repository;

  /// End of January after the Wrapped year.
  static DateTime _defaultAvailableUntil(int year) => DateTime(year + 1, 1, 31, 23, 59);

  Future<void> load() => _run(WrappedAdminAction.loading, () => _repository.fetchCampaign(state.year));

  Future<void> selectYear(int year) async {
    emit(state.copyWith(year: year, campaign: null, availableUntil: _defaultAvailableUntil(year), message: null));
    await load();
  }

  void setAvailableUntil(DateTime date) => emit(state.copyWith(availableUntil: date));

  Future<void> generate() => _run(
    WrappedAdminAction.generating,
    () => _repository.generate(state.year),
    success: (c) => 'Prepared Wrapped for ${c.reportsCount} listener${c.reportsCount == 1 ? '' : 's'}',
  );

  Future<void> publish() => _run(
    WrappedAdminAction.publishing,
    () => _repository.publish(state.year, state.availableUntil),
    success: (_) => 'Banner sent to listeners',
  );

  Future<void> unpublish() => _run(
    WrappedAdminAction.unpublishing,
    () => _repository.unpublish(state.year),
    success: (_) => 'Wrapped hidden from listeners',
  );

  Future<UserWrapped?> preview() async {
    try {
      return await _repository.preview(state.year);
    } on DioException catch (e) {
      emit(state.copyWith(message: _errorMessage(e, fallback: 'No Wrapped for you this year')));
      return null;
    }
  }

  Future<void> _run(
    WrappedAdminAction action,
    Future<WrappedCampaign> Function() call, {
    String Function(WrappedCampaign)? success,
  }) async {
    emit(state.copyWith(action: action, message: null));
    try {
      final campaign = await call();
      if (isClosed) return;
      emit(
        state.copyWith(
          action: WrappedAdminAction.idle,
          campaign: campaign,
          availableUntil: campaign.availableUntil?.toLocal() ?? state.availableUntil,
          message: success?.call(campaign),
        ),
      );
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(action: WrappedAdminAction.idle, message: _errorMessage(e)));
    }
  }

  String _errorMessage(Object e, {String fallback = 'Something went wrong'}) {
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map && data['error'] is String) return data['error'] as String;
    }
    return fallback;
  }
}
