/// Models for the parent PIN + identity verification flow.
///
/// The National ID number is never part of these models: the backend only
/// returns a short-lived verification token and method metadata.
library;

enum CodeChannel { email, sms }

String codeChannelValue(CodeChannel channel) =>
    channel == CodeChannel.email ? 'email' : 'sms';

DateTime? _parseDate(Object? value) {
  if (value is String && value.isNotEmpty) return DateTime.tryParse(value);
  return null;
}

class ParentPinStatus {
  final bool pinSet;
  final bool nationalIdLinked;
  final DateTime? nationalIdLinkedAt;
  final bool emailAvailable;
  final bool smsAvailable;
  final bool emailProviderAvailable;
  final bool smsProviderAvailable;
  final bool nationalIdAvailable;

  const ParentPinStatus({
    required this.pinSet,
    required this.nationalIdLinked,
    required this.emailAvailable,
    required this.smsAvailable,
    this.emailProviderAvailable = true,
    this.smsProviderAvailable = true,
    this.nationalIdAvailable = true,
    this.nationalIdLinkedAt,
  });

  factory ParentPinStatus.fromJson(Map<String, dynamic> json) {
    final methods = json['methods'];
    final providers = json['providers'];
    bool provider(String key) =>
        providers is! Map || providers[key] != false;
    return ParentPinStatus(
      pinSet: json['pinSet'] == true,
      nationalIdLinked: json['nationalIdLinked'] == true,
      nationalIdLinkedAt: _parseDate(json['nationalIdLinkedAt']),
      emailAvailable: methods is Map && methods['email'] == true,
      smsAvailable: methods is Map && methods['sms'] == true,
      emailProviderAvailable: provider('email'),
      smsProviderAvailable: provider('sms'),
      nationalIdAvailable: provider('nationalId'),
    );
  }
}

class CodeSent {
  final CodeChannel channel;
  final String sentTo;
  final DateTime? expiresAt;

  const CodeSent({
    required this.channel,
    required this.sentTo,
    this.expiresAt,
  });

  factory CodeSent.fromJson(Map<String, dynamic> json) {
    return CodeSent(
      channel: json['channel'] == 'sms' ? CodeChannel.sms : CodeChannel.email,
      sentTo: json['sentTo'] as String? ?? '',
      expiresAt: _parseDate(json['expiresAt']),
    );
  }
}

class IdentityVerification {
  final String verificationToken;
  final String method;
  final DateTime? expiresAt;

  const IdentityVerification({
    required this.verificationToken,
    required this.method,
    this.expiresAt,
  });

  factory IdentityVerification.fromJson(Map<String, dynamic> json) {
    return IdentityVerification(
      verificationToken: json['verificationToken'] as String? ?? '',
      method: json['method'] as String? ?? '',
      expiresAt: _parseDate(json['expiresAt']),
    );
  }

  String get methodLabel => switch (method) {
        'email' => 'Email code',
        'sms' => 'SMS code',
        'national_id' => 'National ID (Fayda)',
        _ => 'Identity check',
      };
}

class NationalIdStart {
  final String authorizationUrl;
  final String state;
  final String nonce;
  final String redirectUri;
  final DateTime? expiresAt;

  const NationalIdStart({
    required this.authorizationUrl,
    required this.state,
    required this.nonce,
    required this.redirectUri,
    this.expiresAt,
  });

  factory NationalIdStart.fromJson(Map<String, dynamic> json) {
    return NationalIdStart(
      authorizationUrl: json['authorizationUrl'] as String? ?? '',
      state: json['state'] as String? ?? '',
      nonce: json['nonce'] as String? ?? '',
      redirectUri: json['redirectUri'] as String? ?? '',
      expiresAt: _parseDate(json['expiresAt']),
    );
  }
}

class NationalIdCallback {
  final String? code;
  final String? state;
  final String? error;

  const NationalIdCallback({this.code, this.state, this.error});

  bool get isSuccess => code != null && code!.isNotEmpty;
}
