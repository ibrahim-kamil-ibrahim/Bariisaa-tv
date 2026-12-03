class AppConstants {
  static const String appName = 'Bariisaa Tv';

  /// Live backend (nginx + SSL on the VPS, proxied to the Docker API on :4000).
  static const String prodBaseUrl = 'https://naik.bariisaatv.com/api/v1';

  /// Explicit override for builds/CI: flutter run/build --dart-define=API_URL=...
  /// Example: --dart-define=API_URL=https://staging.api.example.com/api/v1
  static const String _envApiBaseUrl = String.fromEnvironment('API_URL');

  /// The backend the app talks to. Points at the production API by default;
  /// `--dart-define=API_URL=...` overrides it (e.g. staging or local).
  static String get apiBaseUrl {
    if (_envApiBaseUrl.isNotEmpty) return _envApiBaseUrl;
    return prodBaseUrl;
  }

  /// The origin that serves static media (audio, PDF, images, video).
  /// This is the API origin with the `/api/v1` (or `/api`) prefix removed,
  /// e.g. `https://bariisaa-tv.skoolific.com`.
  static String get _mediaBaseUrl {
    final base = apiBaseUrl;
    final marker = base.endsWith('/api/v1/')
        ? '/api/v1/'
        : base.endsWith('/api/v1')
            ? '/api/v1'
            : base.endsWith('/api/')
                ? '/api/'
                : base.endsWith('/api')
                    ? '/api'
                    : '';
    final origin = marker.isEmpty
        ? base
        : base.substring(0, base.length - marker.length);
    return origin.replaceAll(RegExp(r'/+$'), '');
  }

  /// True when [host] is a loopback address that is only meaningful on the
  /// machine that generated the URL (the backend writing `localhost`).
  static bool _isLoopbackHost(String host) {
    final h = host.toLowerCase();
    return h == 'localhost' ||
        h == '127.0.0.1' ||
        h == '10.0.2.2' ||
        h == '0.0.0.0' ||
        h == '::1';
  }

  /// Resolve a media URL (audio, PDF, image, video) to one reachable from
  /// the current platform.
  ///
  /// Rules:
  ///  - `null` / empty pass through unchanged.
  ///  - external absolute URLs (e.g. `https://cdn…`, `https://example.com…`)
  ///    pass through unchanged — never rewritten.
  ///  - loopback URLs (`localhost` / `127.0.0.1` / `10.0.2.2` / `0.0.0.0` /
  ///    `::1`) are rewritten to the platform media origin, preserving path,
  ///    query and fragment.
  ///  - relative paths (`/uploads/…`, `uploads/…`) are prefixed with the
  ///    media origin.
  ///
  /// [baseUrl] is an optional override (used by tests / future DI).
  static String? resolveMediaUrl(String? url, {String? baseUrl}) {
    if (url == null || url.trim().isEmpty) return url;
    final trimmed = url.trim();
    final uri = Uri.tryParse(trimmed);
    if (uri == null) return trimmed; // unparseable — return as-is; caller handles
    if (uri.hasScheme && !_isLoopbackHost(uri.host)) {
      return trimmed; // external / already-correct URL
    }
    final origin = baseUrl ?? _mediaBaseUrl;
    var path = uri.path;
    if (path.isEmpty) {
      path = '/';
    } else if (!path.startsWith('/')) {
      path = '/$path';
    }
    final query = uri.hasQuery ? '?${uri.query}' : '';
    final fragment = uri.hasFragment ? '#${uri.fragment}' : '';
    return '$origin$path$query$fragment';
  }

  /// Back-compatible alias: resolves a backend URL to the correct host for
  /// the current platform. Delegates to [resolveMediaUrl].
  static String resolveUrl(String url) => resolveMediaUrl(url) ?? url;

  /// User avatars may be either an emoji (e.g. "🦁") or an image URL/path
  /// (e.g. "https://…", "/uploads/…", "avatars/x.png"). Emoji strings never
  /// contain a colon or a slash, so that is enough to tell them apart.
  static bool isImageAvatar(String? value) {
    final v = value?.trim();
    if (v == null || v.isEmpty) return false;
    return v.contains('/') || v.contains(':');
  }

  /// Returns the emoji part of an avatar value, or null when it is an image.
  static String? avatarEmoji(String? value) {
    final v = value?.trim();
    if (v == null || v.isEmpty || isImageAvatar(v)) return null;
    return v;
  }

  /// Default gender portraits bundled with the app. Signup step 3 picks an
  /// emoji (👧/👦); profile surfaces map it to the matching portrait image.
  static const String defaultBoyAvatar = 'assets/images/default_boy.png';
  static const String defaultGirlAvatar = 'assets/images/default_girl.png';

  /// Portrait asset for an avatar/gender value, or null when neither carries
  /// a boy/girl marker (custom images, other emojis, signed-out users).
  static String? genderPortrait(String? avatarValue, {String? gender}) {
    final v = (avatarValue ?? '').trim().toLowerCase();
    final g = (gender ?? '').trim().toLowerCase();
    if (v.contains('👦') || v.contains('boy') || g == 'boy') {
      return defaultBoyAvatar;
    }
    if (v.contains('👧') || v.contains('girl') || g == 'girl') {
      return defaultGirlAvatar;
    }
    return null;
  }

  static const int maxDevices = 5;
  static const int pageSize = 20;

  static const Duration connectTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 30);

  static const String accessTokenKey = 'access_token';
  static const String refreshTokenKey = 'refresh_token';
  static const String userIdKey = 'user_id';
  static const String deviceIdKey = 'device_id';
  static const String devModeKey = 'dev_mode';
  static const String cachedUserKey = 'cached_user';

  static const double audioSkipForward = 30;
  static const double audioSkipBackward = 10;
  static const double minPlaybackSpeed = 0.5;
  static const double maxPlaybackSpeed = 3.0;
  static const double playbackSpeedStep = 0.25;

  static const List<double> playbackSpeeds = [
    0.5,
    0.75,
    1.0,
    1.25,
    1.5,
    1.75,
    2.0,
    2.25,
    2.5,
    2.75,
    3.0,
  ];
  static const List<int> sleepTimerMinutes = [5, 10, 15, 30, 45, 60];

  static const double minFontSize = 8.0;
  static const double maxFontSize = 32.0;
  static const double fontSizeStep = 2.0;

  static const List<String> fontFamilies = [
    'Nunito',
    'Inter',
    'Georgia',
    'Palatino',
  ];
}
