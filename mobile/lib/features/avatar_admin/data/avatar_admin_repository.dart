import '../../../core/network/api_client.dart';
import '../domain/avatar_admin_models.dart';

/// Admin-side avatar CRUD backed by the existing `/avatars` endpoints.
class AvatarAdminRepository {
  final ApiClient _api;

  AvatarAdminRepository(this._api);

  Future<List<AvatarAdminModel>> listAll() async {
    final response = await _api.get('/avatars/admin');
    final data = response.data['data'];
    if (data is! List) {
      throw const FormatException('Unexpected avatar response');
    }
    return data
        .whereType<Map>()
        .map((row) => AvatarAdminModel.fromJson(Map<String, dynamic>.from(row)))
        .toList(growable: false);
  }

  Future<void> create({
    required String emoji,
    String? imageUrl,
    int? sortOrder,
  }) async {
    final data = <String, dynamic>{
      'emoji': emoji.trim(),
      'imageUrl': _normalizeImage(imageUrl),
    };
    if (sortOrder != null) data['sortOrder'] = sortOrder;
    await _api.post('/avatars', data: data);
  }

  Future<void> update(
    String id, {
    String? emoji,
    String? imageUrl,
    bool updateImage = false,
    int? sortOrder,
    bool? isActive,
  }) async {
    final data = <String, dynamic>{};
    if (emoji != null) data['emoji'] = emoji.trim();
    // Explicitly nullable: an empty field removes the image and leaves the
    // emoji-only avatar.
    if (updateImage) data['imageUrl'] = _normalizeImage(imageUrl);
    if (sortOrder != null) data['sortOrder'] = sortOrder;
    if (isActive != null) data['isActive'] = isActive;
    await _api.put('/avatars/$id', data: data);
  }

  Future<void> delete(String id) async {
    await _api.delete('/avatars/$id');
  }

  String? _normalizeImage(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}
