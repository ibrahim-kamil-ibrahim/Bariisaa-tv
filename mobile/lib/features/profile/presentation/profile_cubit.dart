import 'dart:io';

import 'package:naik_mobile/core/network/api_error.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../shared/models/models.dart';
import '../domain/profile_state.dart';
import '../data/profile_repository.dart';

class ProfileCubit extends Cubit<ProfileState> {
  final ProfileRepository _repository;
  final void Function(UserModel user)? _onUserChanged;

  ProfileCubit(this._repository, {void Function(UserModel user)? onUserChanged})
      : _onUserChanged = onUserChanged,
        super(ProfileInitial());

  SubscriptionModel? _subscription;

  void _emitUser(UserModel user) {
    emit(ProfileLoaded(user: user, subscription: _subscription));
    _onUserChanged?.call(user);
  }

  void loadProfile() async {
    emit(ProfileLoading());
    try {
      // Profile + live subscription together so the plan card is accurate.
      final results = await Future.wait<dynamic>([
        _repository.getProfile(),
        _repository.getCurrentSubscription(),
      ]);
      if (isClosed) return;
      final user = results[0] as UserModel;
      _subscription = results[1] as SubscriptionModel?;
      _emitUser(user);
    } catch (e) {
      if (isClosed) return;
      emit(ProfileError(mapApiError(e).message));
    }
  }

  Future<void> sendEmailOtp(String email) =>
      _repository.sendEmailOtp(email);

  Future<void> verifyEmailOtp(String email, String code) async {
    await _repository.verifyEmailOtp(email, code);
    await _reloadQuietly();
  }

  Future<void> sendPhoneOtp(String phone) =>
      _repository.sendPhoneOtp(phone);

  Future<void> verifyPhoneOtp(String phone, String code) async {
    await _repository.verifyPhoneOtp(phone, code);
    await _reloadQuietly();
  }

  Future<void> setPassword(String password) =>
      _repository.setPassword(password);

  /// Refreshes user + subscription without flashing a loading state.
  Future<void> _reloadQuietly() async {
    try {
      final results = await Future.wait<dynamic>([
        _repository.getProfile(),
        _repository.getCurrentSubscription(),
      ]);
      if (isClosed) return;
      _subscription = results[1] as SubscriptionModel?;
      _emitUser(results[0] as UserModel);
    } catch (_) {
      // Keep the current state when a silent refresh fails.
    }
  }

  /// Re-read the subscription after a payment or plan change.
  Future<void> refreshSubscription() async {
    final subscription = await _repository.getCurrentSubscription();
    if (isClosed) return;
    _subscription = subscription;
    final current = state;
    if (current is ProfileLoaded) {
      emit(ProfileLoaded(user: current.user, subscription: subscription));
    }
  }

  void updateProfile({String? name, String? preferredLanguage}) async {
    try {
      final user = await _repository.updateProfile(
        name: name,
        preferredLanguage: preferredLanguage,
      );
      if (isClosed) return;
      _emitUser(user);
    } catch (e) {
      if (isClosed) return;
      emit(ProfileError(mapApiError(e).message));
    }
  }

  Future<File?> pickAvatar({required bool camera}) =>
      _repository.pickImage(camera: camera);

  Future<List<Map<String, dynamic>>> avatarCatalog() =>
      _repository.getAvatarCatalog();

  /// Saves an avatar chosen from the signup catalog (emoji or image URL).
  Future<bool> selectAvatar(String avatar) async {
    try {
      await _repository.selectCatalogAvatar(avatar);
      await _reloadQuietly();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Back-compat: pick from gallery and upload (used by the profile header).
  Future<void> uploadAvatar() async {
    final file = await pickAvatar(camera: false);
    if (file == null) return;
    await updateAvatar(file);
  }

  /// Uploads a picked image. Returns the updated user, or null on failure.
  /// Deliberately keeps [state] untouched so the edit form does not flicker.
  Future<UserModel?> updateAvatar(File file) async {
    try {
      final user = await _repository.uploadAvatar(file);
      if (isClosed) return null;
      _emitUser(user);
      return user;
    } catch (_) {
      return null;
    }
  }

  void loadDevices() async {
    emit(ProfileLoading());
    try {
      final devices = await _repository.getDevices();
      if (isClosed) return;
      emit(ProfileDevicesLoaded(devices));
    } catch (e) {
      if (isClosed) return;
      emit(ProfileError(mapApiError(e).message));
    }
  }

  void removeDevice(String deviceId) async {
    try {
      await _repository.removeDevice(deviceId);
      if (isClosed) return;
      loadDevices();
    } catch (e) {
      if (isClosed) return;
      emit(ProfileError(mapApiError(e).message));
    }
  }
}
