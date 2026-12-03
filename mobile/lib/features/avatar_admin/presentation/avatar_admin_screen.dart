import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:naik_mobile/shared/styles.dart';

import '../../../core/theme/calm_tokens.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../auth/presentation/auth_cubit.dart';
import '../domain/avatar_admin_models.dart';
import 'avatar_admin_cubit.dart';
import 'package:naik_mobile/shared/icons/app_icons.dart';

/// Admin-only avatar catalog editor.
///
/// Mirrors `admin/src/pages/avatars/AvatarsPage.tsx`: view details, edit the
/// emoji/image/sort order/visibility, create and delete entries. The public
/// `/avatars` list used by signup and Edit Profile updates immediately.
class AvatarAdminScreen extends StatefulWidget {
  const AvatarAdminScreen({super.key});

  @override
  State<AvatarAdminScreen> createState() => _AvatarAdminScreenState();
}

class _AvatarAdminScreenState extends State<AvatarAdminScreen> {
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final canManage =
          context.read<AuthCubit>().currentUser?.canManageAvatars ?? false;
      if (canManage) context.read<AvatarAdminCubit>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthCubit>().currentUser;
    final canManage = user?.canManageAvatars ?? false;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: BariisaaAppBar(calm: true, title: 'Avatar Studio'),
      body: canManage
          ? BlocBuilder<AvatarAdminCubit, AvatarAdminState>(
              builder: (context, state) {
                if (state is AvatarAdminLoading) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: CalmTokens.sunshine,
                    ),
                  );
                }
                if (state is AvatarAdminError) {
                  return _ErrorView(
                    message: state.message,
                    onRetry: () => context.read<AvatarAdminCubit>().load(),
                  );
                }
                if (state is AvatarAdminLoaded) {
                  return _buildCatalog(context, state.avatars);
                }
                return const SizedBox.shrink();
              },
            )
          : const _NoAccessView(),
      floatingActionButton: canManage
          ? FloatingActionButton.extended(
              backgroundColor: CalmTokens.sunshine,
              foregroundColor: CalmTokens.ink,
              onPressed: () => _openEditor(context, null),
              icon: const AppIcon(AppIcons.add_rounded),
              label: Text(
                'New avatar',
                style: AppStyles.nunito(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: CalmTokens.ink,
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildCatalog(BuildContext context, List<AvatarAdminModel> avatars) {
    final active = avatars.where((avatar) => avatar.isActive).length;
    final visible = switch (_filter) {
      'active' => avatars.where((avatar) => avatar.isActive).toList(),
      'hidden' => avatars.where((avatar) => !avatar.isActive).toList(),
      _ => avatars,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Avatars',
                style: AppStyles.baloo2(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: CalmTokens.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${avatars.length} in the catalog · $active active',
                style: AppStyles.nunito(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: CalmTokens.inkMuted,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _FilterPill(
                    label: 'All',
                    count: avatars.length,
                    selected: _filter == 'all',
                    onTap: () => setState(() => _filter = 'all'),
                  ),
                  _FilterPill(
                    label: 'Active',
                    count: active,
                    selected: _filter == 'active',
                    onTap: () => setState(() => _filter = 'active'),
                  ),
                  _FilterPill(
                    label: 'Hidden',
                    count: avatars.length - active,
                    selected: _filter == 'hidden',
                    onTap: () => setState(() => _filter = 'hidden'),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            color: CalmTokens.sunshine,
            onRefresh: () => context.read<AvatarAdminCubit>().load(),
            child: visible.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(24, 48, 24, 120),
                    children: [
                      _EmptyCatalogView(
                        hidden: _filter == 'hidden',
                        onCreate: () => _openEditor(context, null),
                      ),
                    ],
                  )
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                    physics: const AlwaysScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 0.74,
                        ),
                    itemCount: visible.length,
                    itemBuilder: (context, index) {
                      final avatar = visible[index];
                      return _AvatarCatalogCard(
                        avatar: avatar,
                        onTap: () => _openEditor(context, avatar),
                      );
                    },
                  )),
        ),
      ],
    );
  }

  Future<void> _openEditor(BuildContext context, AvatarAdminModel? avatar) {
    final cubit = context.read<AvatarAdminCubit>();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: _AvatarEditorSheet(avatar: avatar),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text('$label · $count'),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => onTap(),
      backgroundColor: CalmTokens.surfaceCard,
      selectedColor: CalmTokens.sunshine.withValues(alpha: 0.28),
      side: BorderSide(color: selected ? CalmTokens.sunshine : CalmTokens.line),
      labelStyle: AppStyles.nunito(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: selected ? CalmTokens.ink : CalmTokens.inkMuted,
      ),
    );
  }
}

class _AvatarCatalogCard extends StatelessWidget {
  final AvatarAdminModel avatar;
  final VoidCallback onTap;

  const _AvatarCatalogCard({required this.avatar, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(CalmTokens.radiusCard),
        child: Ink(
          decoration: BoxDecoration(
            color: CalmTokens.surfaceCard,
            borderRadius: BorderRadius.circular(CalmTokens.radiusCard),
            border: Border.all(color: CalmTokens.line),
            boxShadow: CalmTokens.cardShadow,
          ),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Opacity(
              opacity: avatar.isActive ? 1 : 0.55,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Expanded(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: _AvatarImage(
                            emoji: avatar.emoji,
                            imageUrl: avatar.imageUrl,
                            fontSize: 42,
                          ),
                        ),
                        if (!avatar.isActive)
                          Positioned(
                            top: 4,
                            right: 4,
                            child: Container(
                              width: 24,
                              height: 24,
                              decoration: const BoxDecoration(
                                color: CalmTokens.coral,
                                shape: BoxShape.circle,
                              ),
                              child: const AppIcon(
                                AppIcons.lock_rounded,
                                size: 12,
                                color: Colors.white,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    avatar.emoji,
                    style: AppStyles.nunito(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: CalmTokens.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AvatarImage extends StatelessWidget {
  final String emoji;
  final String? imageUrl;
  final double fontSize;

  const _AvatarImage({
    required this.emoji,
    required this.imageUrl,
    required this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    if (imageUrl != null && imageUrl!.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: imageUrl!,
        fit: BoxFit.cover,
        placeholder: (context, url) => const CircularProgressIndicator(),
        errorWidget: (context, url, error) => _AvatarEmoji(
          emoji: emoji,
          fontSize: fontSize,
        ),
      );
    }
    return _AvatarEmoji(emoji: emoji, fontSize: fontSize);
  }
}

class _AvatarEmoji extends StatelessWidget {
  final String emoji;
  final double fontSize;

  const _AvatarEmoji({
    required this.emoji,
    required this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    final text = emoji.isEmpty ? '?' : emoji;
    return Text(
      text,
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.w700,
        color: CalmTokens.ink,
      ),
    );
  }
}

class _EmptyCatalogView extends StatelessWidget {
  final bool? hidden;
  final VoidCallback onCreate;

  const _EmptyCatalogView({
    required this.hidden,
    required this.onCreate,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const AppIcon(
            AppIcons.photo_library_rounded,
            size: 64,
            color: CalmTokens.inkMuted,
          ),
          const SizedBox(height: 16),
          Text(
            hidden == true
                ? 'No hidden avatars'
                : 'No avatars in the catalog',
            style: AppStyles.nunito(
              fontSize: 14,
              color: CalmTokens.inkMuted,
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: onCreate,
            child: const Text('Create new avatar'),
          ),
        ],
      ),
    );
  }
}

class _AvatarEditorSheet extends StatefulWidget {
  final AvatarAdminModel? avatar;

  const _AvatarEditorSheet({this.avatar});

  @override
  State<_AvatarEditorSheet> createState() => _AvatarEditorSheetState();
}

class _AvatarEditorSheetState extends State<_AvatarEditorSheet> {
  late final TextEditingController _emojiController;
  late final TextEditingController _imageController;
  late final TextEditingController _sortController;
  late bool _active;
  late bool _editing;
  bool _saving = false;
  String? _error;

  bool get _isNew => widget.avatar == null;

  @override
  void initState() {
    super.initState();
    final avatar = widget.avatar;
    _emojiController = TextEditingController(text: avatar?.emoji ?? '');
    _imageController = TextEditingController(text: avatar?.imageUrl ?? '');
    _sortController = TextEditingController(
      text: (avatar?.sortOrder ?? 0).toString(),
    );
    _active = avatar?.isActive ?? true;
    _editing = avatar == null;
  }

  @override
  void dispose() {
    _emojiController.dispose();
    _imageController.dispose();
    _sortController.dispose();
    super.dispose();
  }

  String get _title {
    if (_isNew) return 'New avatar';
    return _editing ? 'Edit avatar' : 'Avatar details';
  }

  void _resetFields() {
    final avatar = widget.avatar;
    _emojiController.text = avatar?.emoji ?? '';
    _imageController.text = avatar?.imageUrl ?? '';
    _sortController.text = (avatar?.sortOrder ?? 0).toString();
    _active = avatar?.isActive ?? true;
    _error = null;
  }

  Future<void> _save() async {
    final emoji = _emojiController.text.trim();
    if (emoji.isEmpty) {
      setState(() => _error = 'Emoji or label is required.');
      return;
    }
    final sortOrder = int.tryParse(_sortController.text.trim());
    if (sortOrder == null) {
      setState(() => _error = 'Sort order must be a whole number.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final error = await context.read<AvatarAdminCubit>().save(
      avatar: widget.avatar,
      emoji: emoji,
      imageUrl: _imageController.text,
      sortOrder: sortOrder,
      isActive: _active,
    );

    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _saving = false;
        _error = error;
      });
    }
  }

  Future<void> _toggleActive(AvatarAdminModel avatar) async {
    setState(() => _saving = true);
    final error = await context.read<AvatarAdminCubit>().setActive(
      avatar,
      !_active,
    );
    if (!mounted) return;
    if (error == null) {
      setState(() {
        _active = !_active;
        _saving = false;
      });
    } else {
      setState(() {
        _saving = false;
        _error = error;
      });
    }
  }

  Future<void> _delete() async {
    final avatar = widget.avatar;
    if (avatar == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete avatar?'),
        content: Text(
          '${avatar.emoji} will be removed from signup and Edit Profile. '
          'Users who already picked it keep their current picture.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: CalmTokens.coral,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await context.read<AvatarAdminCubit>().delete(avatar);
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _saving = false;
        _error = error;
      });
    }
  }

  Widget _buildActions() {
    if (!_editing) {
      final avatar = widget.avatar!;
      return Row(
        children: [
          Expanded(
            child: TextButton.icon(
              onPressed: _saving ? null : _delete,
              icon: const AppIcon(AppIcons.delete_outline_rounded, size: 18),
              label: const Text('Delete'),
              style: TextButton.styleFrom(foregroundColor: CalmTokens.coral),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _saving ? null : () => _toggleActive(avatar),
              icon: AppIcon(_active
                    ? AppIcons.visibility_off_rounded
                    : AppIcons.visibility_rounded,
                size: 18,
              ),
              label: Text(_active ? 'Hide' : 'Show'),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: FilledButton.icon(
              onPressed: _saving ? null : () => setState(() => _editing = true),
              icon: const AppIcon(AppIcons.edit_rounded, size: 18),
              label: const Text('Edit'),
            ),
          ),
        ],
      );
    }
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _saving
                ? null
                : () {
                    if (_isNew) {
                      Navigator.of(context).pop();
                    } else {
                      setState(() {
                        _resetFields();
                        _editing = false;
                      });
                    }
                  },
            icon: const AppIcon(
              AppIcons.close_rounded,
              color: CalmTokens.inkMuted,
              size: 18,
            ),
            label: const Text('Cancel'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: const AppIcon(AppIcons.check_rounded, size: 18),
            label: Text(_saving ? 'Saving...' : 'Save'),
          ),
        ),
      ],
    );
  }

  List<Widget> _buildEditFields() {
    return [
      TextField(
        controller: _emojiController,
        textInputAction: TextInputAction.next,
        onChanged: (_) => setState(() {}),
        decoration: const InputDecoration(
          labelText: 'Emoji or label',
          helperText: 'Shown when no image is set',
          border: OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _imageController,
        keyboardType: TextInputType.url,
        onChanged: (_) => setState(() {}),
        decoration: const InputDecoration(
          labelText: 'Image URL (optional)',
          helperText: 'https://… or leave blank to use emoji',
          border: OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () async {
                final picked = await ImagePicker().pickImage(
                  source: ImageSource.gallery,
                  maxWidth: 512,
                  maxHeight: 512,
                );
                if (picked != null && mounted) {
                  setState(() {
                    _imageController.text = picked.path;
                  });
                }
              },
              child: const Text('Browse'),
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: TextField(
              controller: _sortController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Sort order',
                border: OutlineInputBorder(),
              ),
            ),
          ),
          Expanded(
            child: SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: _active,
              activeTrackColor: CalmTokens.sunshine,
              title: Text(
                _active ? 'Lock' : 'Unlock',
              ),
              onChanged: (val) async {
                setState(() => _active = val);
                final error = await context
                    .read<AvatarAdminCubit>().setActive(widget.avatar!, _active);
                if (error == null && mounted) {
                  setState(() {});
                } else {
                  setState(() => _active = !val);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(error ?? 'Failed')),
                    );
                  }
                }
              },
            ),
          ),
        ],
      ),
    ];
  }

  List<Widget> _buildDetails() {
    return [
      TextField(
        controller: _emojiController,
        readOnly: true,
        decoration: const InputDecoration(
          labelText: 'Emoji or label',
          border: OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _imageController,
        readOnly: true,
        decoration: const InputDecoration(
          labelText: 'Image URL',
          border: OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: TextField(
              controller: _sortController,
              readOnly: true,
              decoration: const InputDecoration(
                labelText: 'Sort order',
                border: OutlineInputBorder(),
              ),
            ),
          ),
          Expanded(
            child: SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: _active,
              activeTrackColor: CalmTokens.sunshine,
              title: Text(
                _active ? 'Lock' : 'Unlock',
              ),
              onChanged: (val) async {
                setState(() => _active = val);
                final error = await context
                    .read<AvatarAdminCubit>().setActive(widget.avatar!, _active);
                if (error == null && mounted) {
                  setState(() {});
                } else {
                  setState(() => _active = !val);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(error ?? 'Failed')),
                    );
                  }
                }
              },
            ),
          ),
        ],
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final maxHeight = MediaQuery.of(context).size.height * 0.92;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        constraints: BoxConstraints(maxHeight: maxHeight),
        decoration: const BoxDecoration(
          color: CalmTokens.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: CalmTokens.lineStrong,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _title,
                        style: AppStyles.baloo2(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: CalmTokens.ink,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                if (_editing) ..._buildEditFields() else ..._buildDetails(),
                if (_error != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: CalmTokens.coral.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const AppIcon(AppIcons.error_outline_rounded,
                            color: CalmTokens.coral, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _error!,
                            style: AppStyles.nunito(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: CalmTokens.coral,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                _buildActions(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return FunErrorState(message: message, onRetry: onRetry);
  }
}

class _NoAccessView extends StatelessWidget {
  const _NoAccessView();

  @override
  Widget build(BuildContext context) {
    return const FunEmptyState(
      emoji: '🔒',
      title: 'Admin access required',
      subtitle: 'Only administrators can manage avatars.',
    );
  }
}