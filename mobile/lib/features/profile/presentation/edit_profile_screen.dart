import 'package:naik_mobile/shared/icons/app_icons.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:naik_mobile/shared/styles.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/network/api_error.dart';
import '../../../core/navigation/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../shared/models/models.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../presentation/profile_cubit.dart';
import '../domain/profile_state.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _nameController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _initialized = false;
  File? _pendingAvatar;
  bool _uploadingAvatar = false;
  String _language = 'en';

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: BariisaaAppBar(calm: true, title: 'Edit Profile'),
      body: BlocConsumer<ProfileCubit, ProfileState>(
        listener: (context, state) {
          if (state is ProfileLoaded) {
            _setInitialValues(state);
          }
          if (state is ProfileSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  state.message,
                  style: AppStyles.nunito(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.white,
                  ),
                ),
                backgroundColor: AppTheme.mintGreen,
              ),
            );
            Navigator.pop(context);
          }
          if (state is ProfileError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  state.message,
                  style: AppStyles.nunito(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.white,
                  ),
                ),
                backgroundColor: AppTheme.playfulRed,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is ProfileLoaded && _nameController.text.isEmpty) {
            _nameController.text = state.user.name;
          }

          String? avatarUrl;
          if (state is ProfileLoaded) {
            avatarUrl = state.user.avatarUrl;
          }
          final avatarValue = avatarUrl?.trim() ?? '';
          final hasImageAvatar = AppConstants.isImageAvatar(avatarValue);
          final emojiAvatar = AppConstants.avatarEmoji(avatarValue);

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 48),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  // Avatar with camera button
                  GestureDetector(
                    onTap: _pickAvatar,
                    child: Stack(
                      children: [
                        CircleAvatar(
                          radius: 60,
                          backgroundColor: AppTheme.sunnyYellow.withValues(alpha: 0.2),
                          backgroundImage: _pendingAvatar != null
                              ? FileImage(_pendingAvatar!)
                              : (hasImageAvatar
                                  ? CachedNetworkImageProvider(
                                      AppConstants.resolveUrl(avatarValue),
                                    )
                                  : null) as ImageProvider?,
                          child: _pendingAvatar == null && !hasImageAvatar
                              ? Text(
                                  emojiAvatar ?? '??',
                                  style: const TextStyle(fontSize: 52),
                                )
                              : null,
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: const BoxDecoration(
                              color: AppTheme.deepNavy,
                              shape: BoxShape.circle,
                            ),
                            child: const AppIcon(AppIcons.camera_alt,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                        if (_uploadingAvatar)
                          Positioned.fill(
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.35),
                                shape: BoxShape.circle,
                              ),
                              child: const Center(
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 3,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _uploadingAvatar ? 'Uploading photo...' : 'Tap to change photo',
                    style: AppStyles.nunito(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.charcoal.withValues(alpha: 0.5),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Subscription / plan
                  if (state is ProfileLoaded) ...[
                    _PlanCard(
                      subscription: state.subscription,
                      onManage: () => context.push(AppRoutes.plans),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Username (read-only)
                  if (state is ProfileLoaded && state.user.username != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: AppTheme.cardDecoration(),
                      child: Row(
                        children: [
                          const AppIcon(AppIcons.alternate_email_rounded, color: AppTheme.charcoal),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Username',
                                  style: AppStyles.nunito(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.charcoal.withValues(alpha: 0.5),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  state.user.username!,
                                  style: AppStyles.nunito(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.darkNavy,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Name field
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: AppTheme.cardDecoration(),
                    child: TextFormField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        hintText: 'Your name',
                        hintStyle: AppStyles.nunito(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.darkNavy,
                        ),
                        prefixIcon: const Padding(
                          padding: EdgeInsets.all(14),
                          child: AppIcon(AppIcons.person_rounded, color: AppTheme.charcoal),
                        ),
                        border: InputBorder.none,
                      ),
                      style: AppStyles.nunito(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.darkNavy,
                      ),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Name is required' : null,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Language selector
                  if (state is ProfileLoaded)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: AppTheme.cardDecoration(),
                      child: DropdownButtonFormField<String>(
                        initialValue: _language,
                        decoration: const InputDecoration(
                          prefixIcon: Padding(
                            padding: EdgeInsets.all(14),
                            child: AppIcon(AppIcons.language_rounded, color: AppTheme.charcoal),
                          ),
                          border: InputBorder.none,
                        ),
                        style: AppStyles.nunito(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.darkNavy,
                        ),
                        items: const [
                          DropdownMenuItem(value: 'en', child: Text('English')),
                          DropdownMenuItem(value: 'om', child: Text('Afaan Oromoo')),
                          DropdownMenuItem(value: 'am', child: Text('????')),
                          DropdownMenuItem(value: 'ar', child: Text('???????')),
                        ],
                        onChanged: (value) {
                          if (value != null) setState(() => _language = value);
                        },
                      ),
                    ),
                  const SizedBox(height: 16),

                  // Account details: email, phone, password
                  if (state is ProfileLoaded) ...[
                    _buildAccountSection(state),
                  ],

                  const SizedBox(height: 32),

                  // Save button
                  BigTapButton(
                    onPressed: state is ProfileLoading
                        ? null
                        : () {
                            if (_formKey.currentState?.validate() ?? false) {
                              context.read<ProfileCubit>().updateProfile(
                                    name: _nameController.text.trim(),
                                    preferredLanguage: _language,
                                  );
                            }
                          },
                    child: Text(
                      'Save Changes',
                      style: AppStyles.nunito(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _setInitialValues(ProfileLoaded state) {
    if (_initialized) return;
    _initialized = true;
    _nameController.text = state.user.name;
    _language = state.user.preferredLanguage;
  }

  Future<void> _pickAvatar() async {
    if (_uploadingAvatar) return;
    final choice = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const AppIcon(AppIcons.face_retouching_natural_rounded, color: AppTheme.softPurple),
              title: const Text('Choose an avatar'),
              subtitle: const Text('Pick one of our fun characters'),
              onTap: () => Navigator.pop(ctx, 'catalog'),
            ),
            ListTile(
              leading: const AppIcon(AppIcons.photo_library_rounded, color: AppTheme.skyBlue),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(ctx, 'gallery'),
            ),
            ListTile(
              leading: const AppIcon(AppIcons.photo_camera_rounded, color: AppTheme.sunnyYellow),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(ctx, 'camera'),
            ),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;

    if (choice == 'catalog') {
      await _showAvatarCatalog();
      return;
    }

    final cubit = context.read<ProfileCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final file = await cubit.pickAvatar(camera: choice == 'camera');
    if (file == null || !mounted) return;

    setState(() {
      _pendingAvatar = file;
      _uploadingAvatar = true;
    });
    final updated = await cubit.updateAvatar(file);
    if (!mounted) return;
    setState(() {
      _uploadingAvatar = false;
      _pendingAvatar = null;
    });
    messenger.showSnackBar(
      SnackBar(
        content: Text(updated != null ? 'Avatar updated' : 'Could not update avatar'),
      ),
    );
  }

  Future<void> _showAvatarCatalog() async {
    final cubit = context.read<ProfileCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final catalog = await cubit.avatarCatalog();
    if (!mounted) return;

    final entries = <Map<String, String>>[];
    if (catalog.isNotEmpty) {
      for (final a in catalog) {
        final emoji = (a['emoji'] as String?) ?? '??';
        final imageUrl = (a['imageUrl'] as String?) ?? '';
        entries.add({
          'value': imageUrl.isNotEmpty ? imageUrl : emoji,
          'emoji': emoji,
          'imageUrl': imageUrl,
        });
      }
    } else {
      for (final emoji in const ['??', '??', '??', '??', '??', '??', '??', '??', '??']) {
        entries.add({'value': emoji, 'emoji': emoji, 'imageUrl': ''});
      }
    }

    final currentState = cubit.state;
    final current =
        currentState is ProfileLoaded ? (currentState.user.avatarUrl ?? '') : '';

    final selected = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Choose your avatar'),
        content: SizedBox(
          width: double.maxFinite,
          child: GridView.builder(
            shrinkWrap: true,
            itemCount: entries.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
            ),
            itemBuilder: (ctx2, i) {
              final e = entries[i];
              final isSelected = e['value'] == current;
              final imageUrl = e['imageUrl'] ?? '';
              return Semantics(
                button: true,
                selected: isSelected,
                label: "Avatar ${e['emoji'] ?? ''}",
                child: GestureDetector(
                onTap: () => Navigator.pop(ctx, e['value']),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppTheme.sunnyYellow.withValues(alpha: 0.25)
                        : AppTheme.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isSelected ? AppTheme.sunnyYellow : AppTheme.softGrey,
                      width: isSelected ? 3 : 1.5,
                    ),
                  ),
                  child: imageUrl.isNotEmpty
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.network(
                            AppConstants.resolveUrl(imageUrl),
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Center(
                              child: Text(
                                e['emoji'] ?? '??',
                                style: const TextStyle(fontSize: 28),
                              ),
                            ),
                          ),
                        )
                      : Center(
                          child: Text(
                            e['emoji'] ?? '??',
                            style: const TextStyle(fontSize: 32),
                          ),
                        ),
                ),
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );

    if (selected == null || selected.isEmpty || !mounted) return;
    setState(() => _uploadingAvatar = true);
    final ok = await cubit.selectAvatar(selected);
    if (!mounted) return;
    setState(() => _uploadingAvatar = false);
    messenger.showSnackBar(
      SnackBar(content: Text(ok ? 'Avatar updated' : 'Could not update avatar')),
    );
  }

  Widget _buildAccountSection(ProfileLoaded state) {
    final user = state.user;
    return Container(
      decoration: AppTheme.cardDecoration(),
      child: Column(
        children: [
          _accountRow(
            icon: AppIcons.email_rounded,
            title: 'Email',
            value: user.email ?? 'Add an email address',
            verified: user.emailVerified,
            onTap: () => _showEmailDialog(user),
          ),
          const Divider(height: 1, indent: 64),
          _accountRow(
            icon: AppIcons.phone_rounded,
            title: 'Phone',
            value: user.phone ?? 'Add a phone number',
            verified: user.phoneVerified,
            onTap: () => _showPhoneDialog(user),
          ),
          const Divider(height: 1, indent: 64),
          _accountRow(
            icon: AppIcons.lock_rounded,
            title: 'Password',
            value: 'Set a password for email or phone login',
            verified: null,
            onTap: _showPasswordDialog,
          ),
        ],
      ),
    );
  }

  Widget _accountRow({
    required IconData icon,
    required String title,
    required String value,
    required bool? verified,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppTheme.skyBlue.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: AppIcon(icon, color: AppTheme.skyBlue, size: 22),
      ),
      title: Text(
        title,
        style: AppStyles.nunito(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: AppTheme.darkNavy,
        ),
      ),
      subtitle: Text(
        value,
        style: AppStyles.nunito(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppTheme.charcoal,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (verified != null)
            AppIcon(verified ? AppIcons.verified_rounded : AppIcons.error_outline_rounded,
              size: 18,
              color: verified ? AppTheme.mintGreen : AppTheme.softAmber,
            ),
          const SizedBox(width: 4),
          const AppIcon(AppIcons.chevron_right_rounded, color: AppTheme.charcoal),
        ],
      ),
    );
  }

  Future<void> _showEmailDialog(UserModel user) async {
    final cubit = context.read<ProfileCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final emailCtrl = TextEditingController(text: user.email ?? '');
    final codeCtrl = TextEditingController();
    bool codeSent = false;
    bool busy = false;
    String? error;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          Future<void> send() async {
            setDialogState(() {
              busy = true;
              error = null;
            });
            try {
              await cubit.sendEmailOtp(emailCtrl.text.trim());
              if (ctx.mounted) setDialogState(() => codeSent = true);
            } catch (e) {
              if (ctx.mounted) setDialogState(() => error = mapApiError(e).message);
            } finally {
              if (ctx.mounted) setDialogState(() => busy = false);
            }
          }

          Future<void> verify() async {
            setDialogState(() {
              busy = true;
              error = null;
            });
            try {
              await cubit.verifyEmailOtp(emailCtrl.text.trim(), codeCtrl.text.trim());
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              messenger.showSnackBar(
                const SnackBar(content: Text('Email verified successfully')),
              );
            } catch (e) {
              if (ctx.mounted) setDialogState(() => error = mapApiError(e).message);
            } finally {
              if (ctx.mounted) setDialogState(() => busy = false);
            }
          }

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            title: Text(user.emailVerified ? 'Change email' : 'Add email'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: emailCtrl,
                  enabled: !codeSent,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email address'),
                ),
                if (codeSent) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: codeCtrl,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    decoration: const InputDecoration(labelText: '6-digit code'),
                  ),
                ],
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      error!,
                      style: AppStyles.nunito(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.playfulRed,
                      ),
                    ),
                  ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: busy ? null : () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: busy ? null : (codeSent ? verify : send),
                child: Text(codeSent ? 'Verify' : 'Send code'),
              ),
            ],
          );
        },
      ),
    );
    emailCtrl.dispose();
    codeCtrl.dispose();
  }

  Future<void> _showPhoneDialog(UserModel user) async {
    final cubit = context.read<ProfileCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final phoneCtrl = TextEditingController(text: user.phone ?? '');
    final codeCtrl = TextEditingController();
    bool codeSent = false;
    bool busy = false;
    String? error;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          Future<void> send() async {
            setDialogState(() {
              busy = true;
              error = null;
            });
            try {
              await cubit.sendPhoneOtp(phoneCtrl.text.trim());
              if (ctx.mounted) setDialogState(() => codeSent = true);
            } catch (e) {
              if (ctx.mounted) setDialogState(() => error = mapApiError(e).message);
            } finally {
              if (ctx.mounted) setDialogState(() => busy = false);
            }
          }

          Future<void> verify() async {
            setDialogState(() {
              busy = true;
              error = null;
            });
            try {
              await cubit.verifyPhoneOtp(phoneCtrl.text.trim(), codeCtrl.text.trim());
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              messenger.showSnackBar(
                const SnackBar(content: Text('Phone verified successfully')),
              );
            } catch (e) {
              if (ctx.mounted) setDialogState(() => error = mapApiError(e).message);
            } finally {
              if (ctx.mounted) setDialogState(() => busy = false);
            }
          }

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            title: Text(user.phoneVerified ? 'Change phone' : 'Add phone'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: phoneCtrl,
                  enabled: !codeSent,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Phone number',
                    hintText: '+2519xxxxxxxx',
                  ),
                ),
                if (codeSent) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: codeCtrl,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    decoration: const InputDecoration(labelText: '6-digit code'),
                  ),
                ],
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      error!,
                      style: AppStyles.nunito(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.playfulRed,
                      ),
                    ),
                  ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: busy ? null : () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: busy ? null : (codeSent ? verify : send),
                child: Text(codeSent ? 'Verify' : 'Send code'),
              ),
            ],
          );
        },
      ),
    );
    phoneCtrl.dispose();
    codeCtrl.dispose();
  }

  Future<void> _showPasswordDialog() async {
    final cubit = context.read<ProfileCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final passwordCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    bool busy = false;
    String? error;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          Future<void> save() async {
            final password = passwordCtrl.text;
            if (password.length < 8 || !RegExp(r'\d').hasMatch(password)) {
              setDialogState(() => error = 'Use at least 8 characters including a number.');
              return;
            }
            if (password != confirmCtrl.text) {
              setDialogState(() => error = 'Passwords do not match.');
              return;
            }
            setDialogState(() {
              busy = true;
              error = null;
            });
            try {
              await cubit.setPassword(password);
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              messenger.showSnackBar(
                const SnackBar(content: Text('Password set successfully')),
              );
            } catch (e) {
              if (ctx.mounted) setDialogState(() => error = mapApiError(e).message);
            } finally {
              if (ctx.mounted) setDialogState(() => busy = false);
            }
          }

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            title: const Text('Set password'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: passwordCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'New password'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: confirmCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Confirm password'),
                ),
                const SizedBox(height: 8),
                Text(
                  'Requires a verified email or phone. If a password is already set, use "Forgot password" on the login screen.',
                  style: AppStyles.nunito(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.charcoal,
                  ),
                ),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      error!,
                      style: AppStyles.nunito(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.playfulRed,
                      ),
                    ),
                  ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: busy ? null : () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: busy ? null : save,
                child: const Text('Save password'),
              ),
            ],
          );
        },
      ),
    );
    passwordCtrl.dispose();
    confirmCtrl.dispose();
  }
}

/// Live subscription summary shown under the avatar in Edit Profile.
class _PlanCard extends StatelessWidget {
  final SubscriptionModel? subscription;
  final VoidCallback onManage;

  const _PlanCard({required this.subscription, required this.onManage});

  @override
  Widget build(BuildContext context) {
    final sub = subscription;
    final hasPlan = sub != null;
    final active = hasPlan && sub.isActive;

    final title = hasPlan ? '${sub.plan.name} Plan' : 'Free plan';
    final String subtitle;
    if (!hasPlan) {
      subtitle = 'No active subscription - unlock all books, music and stories.';
    } else if (active) {
      subtitle =
          '${formatMoney(sub.plan.price, sub.plan.currency)} - active until ${DateFormat('d MMM yyyy').format(sub.endDate.toLocal())}';
    } else {
      subtitle =
          'Expired ${DateFormat('d MMM yyyy').format(sub.endDate.toLocal())} - renew to keep premium access.';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.cardDecoration(),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: (active ? AppTheme.gold : AppTheme.softGrey).withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(14),
            ),
            child: AppIcon(AppIcons.workspace_premium_rounded,
              color: active ? AppTheme.gold : AppTheme.charcoal,
              size: 26,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        style: AppStyles.baloo2(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.darkNavy,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: (active ? AppTheme.mintGreen : AppTheme.charcoal)
                            .withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        active ? 'ACTIVE' : (hasPlan ? 'EXPIRED' : 'FREE'),
                        style: AppStyles.nunito(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: active ? AppTheme.mintGreen : AppTheme.charcoal,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: AppStyles.nunito(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.charcoal,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: onManage,
            child: Text(
              hasPlan && active ? 'Manage' : 'View plans',
              style: AppStyles.nunito(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppTheme.skyBlue,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
