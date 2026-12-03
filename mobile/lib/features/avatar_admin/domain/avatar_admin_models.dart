/// One row from the admin avatar catalog (`GET /avatars/admin`).
class AvatarAdminModel {
  final String id;
  final String emoji;
  final String? imageUrl;
  final int sortOrder;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const AvatarAdminModel({
    required this.id,
    required this.emoji,
    this.imageUrl,
    this.sortOrder = 0,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  factory AvatarAdminModel.fromJson(Map<String, dynamic> json) {
    final rawImage = json['imageUrl']?.toString().trim();
    final created = json['createdAt']?.toString();
    final updated = json['updatedAt']?.toString();
    return AvatarAdminModel(
      id: json['id']?.toString() ?? '',
      emoji: json['emoji']?.toString() ?? '',
      imageUrl: rawImage == null || rawImage.isEmpty ? null : rawImage,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      isActive: json['isActive'] as bool? ?? true,
      createdAt: created == null ? null : DateTime.tryParse(created),
      updatedAt: updated == null ? null : DateTime.tryParse(updated),
    );
  }
}
