import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/secure_storage.dart';
import '../../../shared/models/models.dart';

class AuthRepository {
  final ApiClient _api;
  final SecureStorageService _storage;

  AuthRepository(this._api, this._storage);

  Future<bool> isLoggedIn() => _storage.isLoggedIn();

  Future<UserModel?> restoreSession() async {
    var token = await _storage.getAccessToken();
    // If the access token is missing but a refresh token exists,
    // try refreshing first so returning users stay logged in.
    if (token == null) {
      final hasRefresh = await _storage.isLoggedIn();
      if (hasRefresh) {
        try {
          await _api.refreshAccessToken();
          token = await _storage.getAccessToken();
        } catch (_) {
          // Refresh failed — fall through to return null.
        }
      }
    }
    if (token == null) return null;
    try {
      final res = await _api.get('/users/profile');
      final data = res.data['data'];
      if (data is Map<String, dynamic>) {
        // `/users/profile` omits roles; keep those cached from the last
        // login/restore so admin-only screens stay reachable offline too.
        var user = UserModel.fromJson(data);
        if (user.roles.isEmpty) {
          final cached = await _storage.getCachedUser();
          if (cached != null) {
            try {
              final cachedRoles =
                  UserModel.fromJson(jsonDecode(cached) as Map<String, dynamic>)
                      .roles;
              if (cachedRoles.isNotEmpty) {
                user = user.withRoles(cachedRoles);
              }
            } catch (_) {}
          }
        }
        await _storage.setCachedUser(jsonEncode(user.toJson()));
        return user;
      }
      return null;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 401 || status == 403) {
        // Token rejected by the server after refresh attempts — session is
        // genuinely dead.
        await _storage.clearAuthData();
        _api.clearCachedToken();
        return null;
      }
      // Offline / timeout / 5xx: keep stored tokens and fall back to the
      // profile cached at the last successful login/restore.
      if (kDebugMode) {
        debugPrint('[AuthRepository] restoreSession offline, using cache: $e');
      }
      final cached = await _storage.getCachedUser();
      if (cached != null) {
        try {
          return UserModel.fromJson(jsonDecode(cached) as Map<String, dynamic>);
        } catch (_) {}
      }
      return null;
    }
  }

  Future<UserModel> signupEmail({
    required String name,
    required String email,
    required String password,
    int? age,
    String? gender,
    String? avatar,
  }) async {
    if (kDebugMode) {
      debugPrint('[AuthRepository] signupEmail: POST /auth/signup/email');
    }

    final res = await _api.post(
      '/auth/signup/email',
      data: {
        'name': name,
        'email': email,
        'password': password,
        if (age != null || gender != null || avatar != null)
          'profileData': {
            'age': ?age,
            'gender': ?gender,
            'avatar': ?avatar,
          },
      },
    );

    if (kDebugMode) {
      debugPrint('[AuthRepository] signupEmail response: ${res.statusCode}');
    }

    final data = res.data['data'];
    if (data == null || data is! Map<String, dynamic>) {
      if (kDebugMode) {
        debugPrint('[AuthRepository] signupEmail: invalid response data');
        debugPrint('[AuthRepository] Full response: ${res.data}');
      }
      throw Exception('Invalid response from server');
    }

    // Store tokens BEFORE returning so subsequent OTP calls can use them
    await _saveAuthData(data);

    final userData = data['user'];
    if (userData == null || userData is! Map<String, dynamic>) {
      throw Exception('Invalid user data from server');
    }

    if (kDebugMode) {
      debugPrint('[AuthRepository] signupEmail: tokens stored, user received');
    }

    return UserModel.fromJson(userData);
  }

  Future<UserModel> signupPhone({
    required String name,
    required String phone,
    required String password,
    int? age,
    String? gender,
    String? avatar,
  }) async {
    if (kDebugMode) {
      debugPrint('[AuthRepository] signupPhone: POST /auth/signup/phone');
    }

    final res = await _api.post(
      '/auth/signup/phone',
      data: {
        'name': name,
        'phone': phone,
        'password': password,
        if (age != null || gender != null || avatar != null)
          'profileData': {
            'age': ?age,
            'gender': ?gender,
            'avatar': ?avatar,
          },
      },
    );

    if (kDebugMode) {
      debugPrint('[AuthRepository] signupPhone response: ${res.statusCode}');
    }

    final data = res.data['data'];
    if (data == null || data is! Map<String, dynamic>) {
      if (kDebugMode) {
        debugPrint('[AuthRepository] signupPhone: invalid response data');
        debugPrint('[AuthRepository] Full response: ${res.data}');
      }
      throw Exception('Invalid response from server');
    }

    await _saveAuthData(data);

    final userData = data['user'];
    if (userData == null || userData is! Map<String, dynamic>) {
      throw Exception('Invalid user data from server');
    }

    return UserModel.fromJson(userData);
  }

  Future<UserModel> signupUsername({
    required String name,
    required String username,
    required String password,
    int? age,
    String? gender,
    String? avatar,
  }) async {
    if (kDebugMode) {
      debugPrint('[AuthRepository] signupUsername: POST /auth/signup/username');
    }

    final res = await _api.post(
      '/auth/signup/username',
      data: {
        'name': name,
        'username': username,
        'password': password,
        if (age != null || gender != null || avatar != null)
          'profileData': {
            'age': ?age,
            'gender': ?gender,
            'avatar': ?avatar,
          },
      },
    );

    if (kDebugMode) {
      debugPrint('[AuthRepository] signupUsername response: ${res.statusCode}');
    }

    final data = res.data['data'];
    if (data == null || data is! Map<String, dynamic>) {
      if (kDebugMode) {
        debugPrint('[AuthRepository] signupUsername: invalid response data');
        debugPrint('[AuthRepository] Full response: ${res.data}');
      }
      throw Exception('Invalid response from server');
    }

    await _saveAuthData(data);

    final userData = data['user'];
    if (userData == null || userData is! Map<String, dynamic>) {
      throw Exception('Invalid user data from server');
    }

    if (kDebugMode) {
      debugPrint(
        '[AuthRepository] signupUsername: tokens stored, user received',
      );
    }

    return UserModel.fromJson(userData);
  }

  Future<UserModel> login({
    required String identifier,
    required String password,
  }) async {
    final isEmail = identifier.contains('@');

    if (kDebugMode) {
      debugPrint(
        '[AuthRepository] login: POST /auth/login (${isEmail ? 'email' : 'phone'})',
      );
    }

    final res = await _api.post(
      '/auth/login',
      data: {
        if (isEmail) 'email': identifier else 'phone': identifier,
        'password': password,
      },
    );

    if (kDebugMode) {
      debugPrint('[AuthRepository] login response: ${res.statusCode}');
    }

    final data = res.data['data'];
    if (data == null || data is! Map<String, dynamic>) {
      if (kDebugMode) {
        debugPrint('[AuthRepository] login: invalid response data');
        debugPrint('[AuthRepository] Full response: ${res.data}');
      }
      throw Exception('Invalid response from server');
    }

    await _saveAuthData(data);

    final userData = data['user'];
    if (userData == null || userData is! Map<String, dynamic>) {
      throw Exception('Invalid user data from server');
    }

    return UserModel.fromJson(userData);
  }

  Future<UserModel> loginUsername({
    required String username,
    required String password,
  }) async {
    if (kDebugMode) {
      debugPrint('[AuthRepository] loginUsername: POST /auth/login/username');
    }

    final res = await _api.post(
      '/auth/login/username',
      data: {'username': username, 'password': password},
    );

    if (kDebugMode) {
      debugPrint('[AuthRepository] loginUsername response: ${res.statusCode}');
    }

    final data = res.data['data'];
    if (data == null || data is! Map<String, dynamic>) {
      if (kDebugMode) {
        debugPrint('[AuthRepository] loginUsername: invalid response data');
        debugPrint('[AuthRepository] Full response: ${res.data}');
      }
      throw Exception('Invalid response from server');
    }

    await _saveAuthData(data);

    final userData = data['user'];
    if (userData == null || userData is! Map<String, dynamic>) {
      throw Exception('Invalid user data from server');
    }

    return UserModel.fromJson(userData);
  }

  Future<void> logout() async {
    final refreshToken = await _storage.getRefreshToken();
    if (refreshToken != null) {
      try {
        await _api.post('/auth/logout', data: {'refreshToken': refreshToken});
      } catch (_) {}
    }
    await _storage.clearAuthData();
    _api.clearCachedToken();
  }

  /// Fetch the admin-managed avatar catalog for the signup "Choose your
  /// avatar" step. Returns an empty list on any failure so signup still works.
  Future<List<Map<String, dynamic>>> getAvatars() async {
    try {
      final res = await _api.get('/avatars');
      final data = res.data['data'];
      if (data is List) {
        return data
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  Future<void> sendEmailOtp(String email) async {
    if (kDebugMode) {
      debugPrint(
        '[AuthRepository] sendEmailOtp: POST /auth/profile/email/send-otp',
      );
    }
    await _api.post('/auth/profile/email/send-otp', data: {'email': email});
  }

  Future<void> verifyEmailOtp(String email, String code) async {
    if (kDebugMode) {
      debugPrint(
        '[AuthRepository] verifyEmailOtp: POST /auth/profile/email/verify',
      );
    }
    await _api.post(
      '/auth/profile/email/verify',
      data: {'email': email, 'code': code},
    );
  }

  Future<void> sendPhoneOtp(String phone) async {
    if (kDebugMode) {
      debugPrint(
        '[AuthRepository] sendPhoneOtp: POST /auth/profile/phone/send-otp',
      );
    }
    await _api.post('/auth/profile/phone/send-otp', data: {'phone': phone});
  }

  Future<void> verifyPhoneOtp(String phone, String code) async {
    if (kDebugMode) {
      debugPrint(
        '[AuthRepository] verifyPhoneOtp: POST /auth/profile/phone/verify',
      );
    }
    await _api.post(
      '/auth/profile/phone/verify',
      data: {'phone': phone, 'code': code},
    );
  }

  Future<void> _saveAuthData(Map<String, dynamic> data) async {
    final accessToken = data['accessToken'] as String?;
    final refreshToken = data['refreshToken'] as String?;
    final userId = (data['user'] as Map<String, dynamic>?)?['id'] as String?;

    if (kDebugMode) {
      debugPrint('[AuthRepository] _saveAuthData:');
      debugPrint(
        '  accessToken: ${accessToken != null ? 'present (${accessToken.length} chars)' : 'MISSING'}',
      );
      debugPrint(
        '  refreshToken: ${refreshToken != null ? 'present (${refreshToken.length} chars)' : 'MISSING'}',
      );
      debugPrint('  userId: ${userId ?? 'MISSING'}');
    }

    // Write sequentially: concurrent flutter_secure_storage writes race on
    // Android and a lost refresh-token write leaves the previously-rotated
    // (revoked) token in storage, which triggers "reuse detected" and kills
    // every session on the next refresh.
    if (refreshToken != null && refreshToken.isNotEmpty) {
      await _storage.setRefreshToken(refreshToken);
    }
    if (accessToken != null && accessToken.isNotEmpty) {
      await _storage.setAccessToken(accessToken);
    }
    if (userId != null && userId.isNotEmpty) {
      await _storage.setUserId(userId);
    }

    final user = data['user'];
    if (user is Map<String, dynamic>) {
      await _storage.setCachedUser(jsonEncode(user));
    }
  }
}
