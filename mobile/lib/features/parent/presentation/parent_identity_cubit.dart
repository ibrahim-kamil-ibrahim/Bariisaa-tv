import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/api_error.dart';
import '../data/parent_pin_repository.dart';
import '../domain/parent_identity_models.dart';

enum ParentIdentityStage { choose, codeSent, success, error }

class ParentIdentityState extends Equatable {
  final ParentIdentityStage stage;
  final bool busy;
  final CodeChannel? channel;
  final String? sentTo;
  final String? error;
  final bool canFallback;
  final IdentityVerification? verification;

  const ParentIdentityState({
    this.stage = ParentIdentityStage.choose,
    this.busy = false,
    this.channel,
    this.sentTo,
    this.error,
    this.canFallback = true,
    this.verification,
  });

  ParentIdentityState copyWith({
    ParentIdentityStage? stage,
    bool? busy,
    CodeChannel? channel,
    String? sentTo,
    String? error,
    bool? canFallback,
    IdentityVerification? verification,
  }) {
    return ParentIdentityState(
      stage: stage ?? this.stage,
      busy: busy ?? this.busy,
      channel: channel ?? this.channel,
      sentTo: sentTo ?? this.sentTo,
      error: error,
      canFallback: canFallback ?? this.canFallback,
      verification: verification ?? this.verification,
    );
  }

  @override
  List<Object?> get props =>
      [stage, busy, channel, sentTo, error, canFallback, verification];
}

class ParentIdentityCubit extends Cubit<ParentIdentityState> {
  final ParentPinRepository _repository;

  ParentIdentityCubit(this._repository)
      : super(const ParentIdentityState());

  Future<void> sendCode(CodeChannel channel) async {
    emit(state.copyWith(busy: true, error: null));
    try {
      final sent = await _repository.sendCode(channel);
      if (isClosed) return;
      emit(
        ParentIdentityState(
          stage: ParentIdentityStage.codeSent,
          channel: channel,
          sentTo: sent.sentTo,
        ),
      );
    } catch (error) {
      _fail(message: _messageFor(error));
    }
  }

  Future<void> verifyCode(String code) async {
    final channel = state.channel;
    if (channel == null) return;
    emit(state.copyWith(busy: true, error: null));
    try {
      final verification = await _repository.verifyCode(channel, code);
      if (isClosed) return;
      emit(
        ParentIdentityState(
          stage: ParentIdentityStage.success,
          verification: verification,
        ),
      );
    } catch (error) {
      _fail(message: _messageFor(error));
    }
  }

  /// Starts the OIDC/PKCE flow. Returns the browser handoff details, or null
  /// when the backend refused / is not configured.
  Future<NationalIdStart?> beginNationalId() async {
    emit(state.copyWith(busy: true, error: null));
    try {
      final start = await _repository.startNationalId();
      if (isClosed) return null;
      emit(state.copyWith(busy: false, error: null));
      return start;
    } catch (error) {
      _fail(message: _messageFor(error), canFallback: true);
      return null;
    }
  }

  Future<void> completeNationalId({
    required String code,
    required String oidcState,
  }) async {
    emit(state.copyWith(busy: true, error: null));
    try {
      final verification = await _repository.completeNationalId(
        code: code,
        state: oidcState,
      );
      if (isClosed) return;
      emit(
        ParentIdentityState(
          stage: ParentIdentityStage.success,
          verification: verification,
        ),
      );
    } catch (error) {
      _fail(message: _messageFor(error), canFallback: true);
    }
  }

  void showError(String message, {bool canFallback = true}) {
    _fail(message: message, canFallback: canFallback);
  }

  void backToChoose() {
    emit(const ParentIdentityState());
  }

  void _fail({required String message, bool canFallback = true}) {
    if (isClosed) return;
    emit(
      ParentIdentityState(
        stage: ParentIdentityStage.error,
        error: message,
        canFallback: canFallback,
      ),
    );
  }

  String _messageFor(Object error) {
    final failure = mapApiError(
      error,
      fallback: "We couldn't verify your identity. Try again or use a code instead.",
    );
    if (failure.type == ApiErrorType.notFound) {
      return 'This verification option is not available yet. Use an email or SMS code instead.';
    }
    return failure.message;
  }
}
