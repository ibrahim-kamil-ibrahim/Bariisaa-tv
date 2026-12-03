import 'package:dio/dio.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import '../../../core/network/api_client.dart';
import '../../../core/di/injection.dart';
import '../../../core/storage/secure_storage.dart';
import '../../../shared/models/models.dart';

class ProfileRepository {
  final ApiClient _apiClient = getIt<ApiClient>();

  Future<UserModel> getProfile() async {
    if (await getIt<SecureStorageService>().isDevMode()) {
      return UserModel(
        id: 'test-user-id',
        email: 'test@example.com',
        name: 'Test User',
        username: 'testuser',
        phone: '+251911111111',
        avatarUrl: null,
        emailVerified: true,
        phoneVerified: true,
        status: 'active',
        preferredLanguage: 'om',
        accountStatus: 'active',
        profileData: null,
      );
    }
    if (!await getIt<SecureStorageService>().isLoggedIn()) {
      throw Exception('Not authenticated');
    }
    final response = await _apiClient.get('/users/profile');
    return UserModel.fromJson(response.data['data']);
  }

  /// Current active subscription (or null for a free account).
  ///
  /// Uses the same `/subscriptions/current` endpoint as the Plans screen so
  /// Profile and Edit Profile always show the same live plan data.
  Future<SubscriptionModel?> getCurrentSubscription() async {
    if (await getIt<SecureStorageService>().isDevMode()) return null;
    if (!await getIt<SecureStorageService>().isLoggedIn()) return null;
    try {
      final response = await _apiClient.get('/subscriptions/current');
      final data = response.data['data'];
      if (data == null) return null;
      return SubscriptionModel.fromJson(data as Map<String, dynamic>);
    } on DioException {
      return null;
    }
  }

  /// Admin-managed avatar catalog (same list as signup step 4).
  Future<List<Map<String, dynamic>>> getAvatarCatalog() async {
    try {
      final response = await _apiClient.get('/avatars');
      final data = response.data['data'];
      if (data is List) {
        return data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
    } catch (_) {
      // Offline or empty catalog: the caller falls back to emojis.
    }
    return [];
  }

  Future<void> selectCatalogAvatar(String avatar) async {
    if (!await getIt<SecureStorageService>().isLoggedIn()) {
      throw Exception('Not authenticated');
    }
    await _apiClient.put('/users/avatar/select', data: {'avatar': avatar});
  }

  // ── Email / phone change (OTP verified) ────────────────────────────────
  Future<void> sendEmailOtp(String email) async {
    if (!await getIt<SecureStorageService>().isLoggedIn()) {
      throw Exception('Not authenticated');
    }
    await _apiClient.post('/auth/profile/email/send-otp', data: {'email': email});
  }

  Future<void> verifyEmailOtp(String email, String code) async {
    if (!await getIt<SecureStorageService>().isLoggedIn()) {
      throw Exception('Not authenticated');
    }
    await _apiClient.post(
      '/auth/profile/email/verify',
      data: {'email': email, 'code': code},
    );
  }

  Future<void> sendPhoneOtp(String phone) async {
    if (!await getIt<SecureStorageService>().isLoggedIn()) {
      throw Exception('Not authenticated');
    }
    await _apiClient.post('/auth/profile/phone/send-otp', data: {'phone': phone});
  }

  Future<void> verifyPhoneOtp(String phone, String code) async {
    if (!await getIt<SecureStorageService>().isLoggedIn()) {
      throw Exception('Not authenticated');
    }
    await _apiClient.post(
      '/auth/profile/phone/verify',
      data: {'phone': phone, 'code': code},
    );
  }

  /// Sets a password for accounts that don't have one yet (OTP/social
  /// sign-ups). The backend rejects this with 409 when a password exists.
  Future<void> setPassword(String password) async {
    if (!await getIt<SecureStorageService>().isLoggedIn()) {
      throw Exception('Not authenticated');
    }
    await _apiClient.post('/auth/upgrade/password', data: {'password': password});
  }

  Future<UserModel> updateProfile({
    String? name,
    String? preferredLanguage,
  }) async {
    if (!await getIt<SecureStorageService>().isLoggedIn()) {
      throw Exception('Not authenticated');
    }
    final data = <String, dynamic>{};
    if (name != null) data['name'] = name;
    if (preferredLanguage != null) {
      data['preferredLanguage'] = preferredLanguage;
    }
    final response = await _apiClient.put('/users/profile', data: data);
    return UserModel.fromJson(response.data['data']);
  }

  Future<UserModel> uploadAvatar(File imageFile) async {
    if (!await getIt<SecureStorageService>().isLoggedIn()) {
      throw Exception('Not authenticated');
    }
    final formData = FormData.fromMap({
      'image': await MultipartFile.fromFile(
        imageFile.path,
        filename: 'avatar.jpg',
      ),
    });
    final response = await _apiClient.put(
      '/users/avatar',
      data: formData,
      options: Options(contentType: 'multipart/form-data'),
    );
    final avatarData = response.data['data'] as Map<String, dynamic>;
    // Backend only returns { id, avatarUrl } — merge with existing profile
    final currentProfile = await getProfile();
    return UserModel(
      id: currentProfile.id,
      username: currentProfile.username,
      email: currentProfile.email,
      phone: currentProfile.phone,
      name: currentProfile.name,
      avatarUrl: avatarData['avatarUrl'] as String?,
      emailVerified: currentProfile.emailVerified,
      phoneVerified: currentProfile.phoneVerified,
      status: currentProfile.status,
      preferredLanguage: currentProfile.preferredLanguage,
      accountStatus: currentProfile.accountStatus,
      profileData: currentProfile.profileData,
    );
  }

  Future<File?> pickImage({bool camera = false}) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: camera ? ImageSource.camera : ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 88,
      );
      if (picked != null) return File(picked.path);
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<List<DeviceModel>> getDevices() async {
    if (await getIt<SecureStorageService>().isDevMode()) return [];
    if (!await getIt<SecureStorageService>().isLoggedIn()) return [];
    final response = await _apiClient.get('/users/devices');
    return (response.data['data'] as List)
        .map((e) => DeviceModel.fromJson(e))
        .toList();
  }

  Future<void> removeDevice(String deviceId) async {
    if (await getIt<SecureStorageService>().isDevMode()) return;
    if (!await getIt<SecureStorageService>().isLoggedIn()) return;
    await _apiClient.delete('/users/devices/$deviceId');
  }
}
