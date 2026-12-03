import '../../../core/network/api_client.dart';
import '../domain/parent_identity_models.dart';

/// API client for the parent PIN and parent identity verification.
class ParentPinRepository {
  final ApiClient _api;

  ParentPinRepository(this._api);

  Future<ParentPinStatus> status() async {
    final response = await _api.get('/parent-pin/status');
    return ParentPinStatus.fromJson(_data(response.data));
  }

  Future<CodeSent> sendCode(CodeChannel channel) async {
    final path = channel == CodeChannel.email
        ? '/parent-pin/verification/email/start'
        : '/parent-pin/verification/phone/start';
    final response = await _api.post(path);
    return CodeSent.fromJson(_data(response.data));
  }

  Future<IdentityVerification> verifyCode(
    CodeChannel channel,
    String code,
  ) async {
    final response = await _api.post(
      '/parent-pin/verification/code/verify',
      data: {'channel': codeChannelValue(channel), 'code': code},
    );
    return IdentityVerification.fromJson(_data(response.data));
  }

  Future<NationalIdStart> startNationalId() async {
    final response = await _api.get('/auth/national-id/start');
    return NationalIdStart.fromJson(_data(response.data));
  }

  Future<IdentityVerification> completeNationalId({
    required String code,
    required String state,
  }) async {
    final response = await _api.post(
      '/auth/national-id/callback',
      data: {'code': code, 'state': state},
    );
    return IdentityVerification.fromJson(_data(response.data));
  }

  Future<void> setPin(String pin, String verificationToken) async {
    await _api.post(
      '/parent-pin/set',
      data: {'pin': pin, 'verificationToken': verificationToken},
    );
  }

  Future<void> resetPin(String pin, String verificationToken) async {
    await _api.post(
      '/parent-pin/reset',
      data: {'pin': pin, 'verificationToken': verificationToken},
    );
  }

  Map<String, dynamic> _data(Object? body) {
    if (body is Map && body['data'] is Map) {
      return Map<String, dynamic>.from(body['data'] as Map);
    }
    return const {};
  }
}
