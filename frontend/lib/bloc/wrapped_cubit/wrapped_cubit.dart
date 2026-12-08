import 'dart:async';

import 'package:basement_music/bloc/auth_cubit/auth_cubit.dart';
import 'package:basement_music/logger.dart';
import 'package:basement_music/models/wrapped.dart';
import 'package:basement_music/repositories/wrapped_repository.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'wrapped_cubit.freezed.dart';
part 'wrapped_state.dart';

/// Tracks whether the signed-in user has a live Wrapped and whether the home
/// banner should show. The admin "send banner" action is picked up by polling
/// and by refreshing whenever the app returns to the foreground.
class WrappedCubit extends Cubit<WrappedState> {
  WrappedCubit(this._repository, AuthCubit authCubit, {this.pollInterval = const Duration(minutes: 2)})
    : super(const WrappedState()) {
    _authSubscription = authCubit.stream.listen(_onAuthChanged);
    _onAuthChanged(authCubit.state);
    _lifecycleListener = AppLifecycleListener(onResume: refresh);
  }

  final WrappedRepository _repository;
  final Duration pollInterval;
  late final StreamSubscription<AuthState> _authSubscription;
  late final AppLifecycleListener _lifecycleListener;
  Timer? _pollTimer;
  bool _signedIn = false;

  void _onAuthChanged(AuthState authState) {
    final signedIn = authState.maybeWhen(authenticated: (_) => true, orElse: () => false);
    if (signedIn == _signedIn) return;
    _signedIn = signedIn;

    _pollTimer?.cancel();
    if (signedIn) {
      refresh();
      _pollTimer = Timer.periodic(pollInterval, (_) => refresh());
    } else {
      emit(const WrappedState());
    }
  }

  Future<void> refresh() async {
    if (!_signedIn || isClosed) return;
    try {
      final wrapped = await _repository.fetchMine();
      if (isClosed || !_signedIn) return;
      // Keep a locally-seen flag if the server call to mark it hasn't landed yet.
      emit(state.copyWith(wrapped: wrapped, seenLocally: state.seenLocally && !wrapped.seen));
    } catch (e) {
      logger.w('Wrapped refresh failed: $e');
    }
  }

  /// Hides the banner. Called when the user opens Wrapped.
  Future<void> markSeen() async {
    if (!state.isAvailable || state.isSeen) return;
    emit(state.copyWith(seenLocally: true));
    try {
      await _repository.markSeen();
    } catch (e) {
      logger.w('Wrapped mark seen failed: $e');
    }
  }

  @override
  Future<void> close() {
    _pollTimer?.cancel();
    _authSubscription.cancel();
    _lifecycleListener.dispose();
    return super.close();
  }
}
