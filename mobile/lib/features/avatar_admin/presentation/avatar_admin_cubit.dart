import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/api_error.dart';
import '../data/avatar_admin_repository.dart';
import '../domain/avatar_admin_models.dart';

abstract class AvatarAdminState {
  const AvatarAdminState();
}

class AvatarAdminLoading extends AvatarAdminState {
  const AvatarAdminLoading();
}

class AvatarAdminLoaded extends AvatarAdminState {
  final List<AvatarAdminModel> avatars;
  const AvatarAdminLoaded(this.avatars);
}

class AvatarAdminError extends AvatarAdminState {
  final String message;
  const AvatarAdminError(this.message);
}

class AvatarAdminCubit extends Cubit<AvatarAdminState> {
  final AvatarAdminRepository _repository;

  AvatarAdminCubit(this._repository) : super(const AvatarAdminLoading());

  Future<void> load() async {
    emit(const AvatarAdminLoading());
    try {
      final avatars = await _repository.listAll();
      if (!isClosed) emit(AvatarAdminLoaded(avatars));
    } catch (error) {
      if (!isClosed) emit(AvatarAdminError(mapApiError(error).message));
    }
  }

  /// Returns `null` on success, otherwise a user-safe error message.
  Future<String?> save({
    AvatarAdminModel? avatar,
    required String emoji,
    String? imageUrl,
    required int sortOrder,
    required bool isActive,
  }) async {
    try {
      if (avatar == null) {
        await _repository.create(
          emoji: emoji,
          imageUrl: imageUrl,
          sortOrder: sortOrder,
        );
      } else {
        await _repository.update(
          avatar.id,
          emoji: emoji,
          imageUrl: imageUrl,
          updateImage: true,
          sortOrder: sortOrder,
          isActive: isActive,
        );
      }
    } catch (error) {
      return mapApiError(
        error,
        fallback: 'Could not save this avatar.',
      ).message;
    }
    // The write succeeded; a failed refresh must not look like a failed save
    // (retrying a create would duplicate the avatar).
    try {
      await _refresh();
    } catch (_) {}
    return null;
  }

  Future<String?> setActive(AvatarAdminModel avatar, bool isActive) async {
    try {
      await _repository.update(avatar.id, isActive: isActive);
    } catch (error) {
      return mapApiError(
        error,
        fallback: 'Could not update this avatar.',
      ).message;
    }
    try {
      await _refresh();
    } catch (_) {}
    return null;
  }

  Future<String?> delete(AvatarAdminModel avatar) async {
    try {
      await _repository.delete(avatar.id);
    } catch (error) {
      return mapApiError(
        error,
        fallback: 'Could not delete this avatar.',
      ).message;
    }
    try {
      await _refresh();
    } catch (_) {}
    return null;
  }

  Future<void> _refresh() async {
    final avatars = await _repository.listAll();
    if (!isClosed) emit(AvatarAdminLoaded(avatars));
  }
}
