import 'package:flutter_test/flutter_test.dart';
import 'package:naik_mobile/features/avatar_admin/domain/avatar_admin_models.dart';
import 'package:naik_mobile/shared/models/models.dart';

void main() {
  group('UserModel roles', () {
    test('admin/editor roles can manage avatars', () {
      expect(
        UserModel(
          id: '1',
          name: 'Admin',
          roles: const ['super_admin'],
        ).canManageAvatars,
        isTrue,
      );
      expect(
        UserModel(
          id: '2',
          name: 'Editor',
          roles: const ['editor'],
        ).canManageAvatars,
        isTrue,
      );
      expect(
        UserModel(
          id: '3',
          name: 'Reader',
          roles: const ['moderator'],
        ).canManageAvatars,
        isFalse,
      );
      expect(UserModel(id: '4', name: 'Guest').canManageAvatars, isFalse);
    });

    test('withRoles preserves every other profile field', () {
      final user = UserModel(
        id: 'u1',
        username: 'naik',
        email: 'a@b.c',
        name: 'Naik',
        avatarUrl: '🦁',
        emailVerified: true,
        phoneVerified: true,
        preferredLanguage: 'om',
        accountStatus: 'active',
      ).withRoles(const ['admin']);

      expect(user.roles, ['admin']);
      expect(user.username, 'naik');
      expect(user.avatarUrl, '🦁');
      expect(user.emailVerified, isTrue);
      expect(user.preferredLanguage, 'om');
      expect(user.canManageAvatars, isTrue);
    });

    test('roles survive a JSON round-trip', () {
      final user = UserModel.fromJson({
        'id': 'u1',
        'name': 'Naik',
        'roles': ['editor', 'moderator'],
      });
      expect(user.roles, ['editor', 'moderator']);
      final restored = UserModel.fromJson(user.toJson());
      expect(restored.roles, ['editor', 'moderator']);
    });
  });

  group('AvatarAdminModel', () {
    test('parses image, order, visibility and timestamps', () {
      final avatar = AvatarAdminModel.fromJson({
        'id': 'a1',
        'emoji': 'Avocado',
        'imageUrl': ' avatars/a1.webp ',
        'sortOrder': 4,
        'isActive': false,
        'createdAt': '2026-11-21T08:00:00.000Z',
      });

      expect(avatar.id, 'a1');
      expect(avatar.imageUrl, 'avatars/a1.webp');
      expect(avatar.sortOrder, 4);
      expect(avatar.isActive, isFalse);
      expect(avatar.createdAt, isNotNull);
    });

    test('treats a blank image URL as emoji-only', () {
      final avatar = AvatarAdminModel.fromJson({
        'id': 'a2',
        'emoji': '🦁',
        'imageUrl': '   ',
        'sortOrder': 0,
        'isActive': true,
      });
      expect(avatar.imageUrl, isNull);
    });
  });
}
