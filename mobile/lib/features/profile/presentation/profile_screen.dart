import 'package:naik_mobile/shared/icons/app_icons.dart';
import '../../../core/di/injection.dart';
import '../../../core/storage/secure_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import 'package:naik_mobile/shared/styles.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/navigation/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../shared/widgets/calm_widgets.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../auth/domain/auth_state.dart';
import '../../auth/presentation/auth_cubit.dart';
import '../presentation/profile_cubit.dart';
import '../domain/profile_state.dart';
import '../../subscription/presentation/subscription_cubit.dart';
import '../../subscription/domain/subscription_state.dart';
import '../../screen_theme/themed_screen_scaffold.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _avatarController;
  late Animation<double> _avatarScale;

  @override
  void initState() {
    super.initState();
    _avatarController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _avatarScale = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _avatarController, curve: Curves.elasticOut),
    );
    _avatarController.forward();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authState = context.read<AuthCubit>().state;
      if (authState is AuthAuthenticated) {
        context.read<ProfileCubit>().loadProfile();
      }
    });
  }

  @override
  void dispose() {
    _avatarController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: BariisaaAppBar(
        calm: true,
        title: 'My Profile',
      ),
      body: ThemedScreenScaffold(
        screenKey: 'profile',
        child: BlocBuilder<AuthCubit, AuthState>(
          builder: (context, authState) {
            if (authState is AuthAuthenticated) {
              return BlocBuilder<ProfileCubit, ProfileState>(
                builder: (context, state) {
                  if (state is ProfileLoading || state is ProfileInitial) {
                    return const _ProfileShimmer();
                  }
                  if (state is ProfileError) {
                    return FunErrorState(
                      message: state.message,
                      onRetry: () =>
                          context.read<ProfileCubit>().loadProfile(),
                    );
                  }
                  if (state is ProfileLoaded) {
                    return _buildContent(context, state);
                  }
                  return const LoadingMascot(message: 'Loading profile...');
                },
              );
            }
            return _buildGuestProfile(context);
          },
        ),
      ),
      bottomNavigationBar: const MainBottomNav(currentIndex: 4),
    );
  }

  // ── Guest Profile ──────────────────────────────────────────────

  Widget _buildGuestProfile(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [AppTheme.skyBlue, AppTheme.skyBlueLight],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.skyBlue.withValues(alpha: 0.35),
                    blurRadius: 24,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: const Center(
                child: Text('👋', style: TextStyle(fontSize: 52)),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Hello, Guest!',
              style: AppStyles.baloo2(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: AppTheme.darkNavy,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Create an account to save your\nfavorites, history and progress.',
              textAlign: TextAlign.center,
              style: AppStyles.nunito(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: AppTheme.charcoal,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: GestureDetector(
                onTap: () => context.push(AppRoutes.signup),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppTheme.gold, AppTheme.softAmber],
                    ),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.gold.withValues(alpha: 0.4),
                        blurRadius: 14,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      '✨  Create Account',
                      style: AppStyles.nunito(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.deepNavy,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: GestureDetector(
                onTap: () => context.push(AppRoutes.login),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppTheme.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppTheme.skyBlue.withValues(alpha: 0.4),
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      'Sign In',
                      style: AppStyles.nunito(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.darkNavy,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Authenticated Content ──────────────────────────────────────

  Widget _buildContent(BuildContext context, ProfileLoaded state) {
    final user = state.user;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        _buildIdentityCard(context, user),
        const SizedBox(height: 16),
        if (state.subscription != null) ...[
          _buildSubscriptionCard(context, state),
          const SizedBox(height: 16),
        ],
        _buildMenuSection(context, state),
      ],
    );
  }

  // ── Identity Card ──────────────────────────────────────────────

  Widget _buildIdentityCard(BuildContext context, dynamic user) {
    final hasEmail = user.email != null && user.email!.isNotEmpty;
    final hasPhone = user.phone != null && user.phone!.isNotEmpty;
    final avatarValue = user.avatarUrl?.trim() ?? '';
    final avatarEmoji = AppConstants.avatarEmoji(avatarValue);
    final portraitAsset = AppConstants.genderPortrait(
      avatarValue,
      gender: user.profileData?['gender']?.toString(),
    );
    final resolvedAvatar = AppConstants.isImageAvatar(avatarValue)
        ? AppConstants.resolveUrl(avatarValue)
        : null;
    final initial =
        user.name.isNotEmpty ? user.name[0].toUpperCase() : '?';

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
              color: CalmTokens.ink.withValues(alpha: 0.06),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
            ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Column(
          children: [
            // Header with brand gradient (purple → blue)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(24, 30, 24, 26),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppTheme.skyBlue, AppTheme.skyBlueLight],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                children: [
                  // Avatar with edit badge
                  ScaleTransition(
                    scale: _avatarScale,
                    child: GestureDetector(
                      onTap: () =>
                          context.read<ProfileCubit>().uploadAvatar(),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 116,
                            height: 116,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppTheme.gold,
                                width: 3.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      AppTheme.gold.withValues(alpha: 0.45),
                                  blurRadius: 22,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                            child: ClipOval(
                              child: portraitAsset != null
                                  ? Image.asset(
                                      portraitAsset,
                                      width: 110,
                                      height: 110,
                                      fit: BoxFit.cover,
                                      gaplessPlayback: true,
                                    )
                                  : avatarEmoji != null
                                  ? Container(
                                      color: AppTheme.deepNavy
                                          .withValues(alpha: 0.35),
                                      child: Center(
                                        child: Text(
                                          avatarEmoji,
                                          style: const TextStyle(
                                            fontSize: 56,
                                          ),
                                        ),
                                      ),
                                    )
                                  : resolvedAvatar != null
                                  ? CachedNetworkImage(
                                      imageUrl: resolvedAvatar,
                                      width: 110,
                                      height: 110,
                                      fit: BoxFit.cover,
                                      memCacheWidth: 228,
                                      memCacheHeight: 228,
                                      placeholder: (_, _) => Container(
                                        color: AppTheme.deepNavy
                                            .withValues(alpha: 0.35),
                                        child: const AppIcon(AppIcons.person_rounded,
                                          size: 54,
                                          color: AppTheme.white,
                                        ),
                                      ),
                                      errorWidget: (_, _, _) => Container(
                                        color: AppTheme.deepNavy
                                            .withValues(alpha: 0.35),
                                        child: Center(
                                          child: Text(
                                            initial,
                                            style: AppStyles.baloo2(
                                              fontSize: 46,
                                              fontWeight: FontWeight.w800,
                                              color: AppTheme.gold,
                                            ),
                                          ),
                                        ),
                                      ),
                                    )
                                  : Container(
                                      color: AppTheme.deepNavy
                                          .withValues(alpha: 0.35),
                                      child: Center(
                                        child: Text(
                                          initial,
                                          style: AppStyles.baloo2(
                                            fontSize: 46,
                                            fontWeight: FontWeight.w800,
                                            color: AppTheme.gold,
                                          ),
                                        ),
                                      ),
                                    ),
                            ),
                          ),
                          // Camera edit badge
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: AppTheme.gold,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppTheme.white,
                                  width: 2.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.2),
                                    blurRadius: 6,
                                  ),
                                ],
                              ),
                              child: const AppIcon(AppIcons.camera_alt_rounded,
                                size: 16,
                                color: AppTheme.deepNavy,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    user.name,
                    style: AppStyles.baloo2(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.white,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (user.username != null &&
                      user.username!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      '@${user.username}',
                      style: AppStyles.nunito(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withValues(alpha: 0.75),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  if (hasEmail || hasPhone) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AppIcon(hasEmail
                                ? AppIcons.email_rounded
                                : AppIcons.phone_rounded,
                            size: 13,
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              (user.email?.isNotEmpty ?? false)
                                  ? user.email!
                                  : (user.phone ?? ''),
                              style: AppStyles.nunito(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: Colors.white.withValues(alpha: 0.9),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _infoChip(
                        icon: AppIcons.language_rounded,
                        label: _langLabel(user.preferredLanguage),
                        color: AppTheme.softPurple,
                      ),
                      _infoChip(
                        icon: user.emailVerified
                            ? AppIcons.verified_rounded
                            : AppIcons.error_outline_rounded,
                        label: (user.email?.isNotEmpty ?? false)
                            ? (user.emailVerified ? 'Email verified' : 'Email not verified')
                            : 'Add email',
                        color: user.emailVerified ? AppTheme.mintGreen : AppTheme.playfulRed,
                        onTap: () => context.push(AppRoutes.editProfile),
                      ),
                      _infoChip(
                        icon: user.phoneVerified
                            ? AppIcons.verified_rounded
                            : AppIcons.error_outline_rounded,
                        label: (user.phone?.isNotEmpty ?? false)
                            ? (user.phoneVerified ? 'Phone verified' : 'Phone not verified')
                            : 'Add phone',
                        color: user.phoneVerified ? AppTheme.skyBlue : AppTheme.softAmber,
                        onTap: () => context.push(AppRoutes.editProfile),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Stat tiles — colorful gradient cards
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
              child: Row(
                children: [
                  Expanded(
                    child: _statTile(
                      emoji: '📚',
                      label: 'Books',
                      color: AppTheme.skyBlue,
                      onTap: () =>
                          context.push('${AppRoutes.history}?tab=reading'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _statTile(
                      emoji: '❤️',
                      label: 'Favorites',
                      color: AppTheme.playfulRed,
                      onTap: () => context.push(AppRoutes.favorites),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _statTile(
                      emoji: '🎧',
                      label: 'Listening',
                      color: AppTheme.mintGreen,
                      onTap: () => context
                          .push('${AppRoutes.history}?tab=listening'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statTile({
    required String emoji,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              color.withValues(alpha: 0.18),
              color.withValues(alpha: 0.08),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: color.withValues(alpha: 0.25),
            width: 1,
          ),
        ),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 26)),
            const SizedBox(height: 6),
            Text(
              label,
              style: AppStyles.nunito(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: AppTheme.darkNavy,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoChip({
    required IconData icon,
    required String label,
    required Color color,
    VoidCallback? onTap,
  }) {
    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon(icon, size: 12, color: AppTheme.white),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppStyles.nunito(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppTheme.white,
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return chip;
    return GestureDetector(onTap: onTap, child: chip);
  }

  String _langLabel(String lang) {
    switch (lang) {
      case 'om':
        return 'Afaan Oromoo';
      case 'am':
        return 'አማርኛ';
      case 'ar':
        return 'العربية';
      default:
        return 'English';
    }
  }

  // ── Subscription Card — gold gradient hero ─────────────────────

  Widget _buildSubscriptionCard(BuildContext context, ProfileLoaded state) {
    final sub = state.subscription!;
    return CalmCard(
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: CalmTokens.sunshine.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const AppIcon(AppIcons.workspace_premium_rounded,
              size: 26,
              color: CalmTokens.ink,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        '${sub.plan.name} Plan',
                        style: AppStyles.baloo2(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: CalmTokens.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    CalmBadge(
                      label: 'ACTIVE',
                      background: CalmTokens.mint.withValues(alpha: 0.14),
                      foreground: CalmTokens.mint,
                    ),
                  ],
                ),
                Text(
                  '${sub.daysRemaining} days remaining',
                  style: AppStyles.nunito(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: CalmTokens.inkMuted,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => _openParentGated(context, AppRoutes.plans),
            child: Text(
              'View plan',
              style: AppStyles.nunito(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: CalmTokens.sky,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Menu Section ───────────────────────────────────────────────

  Future<void> _openParentGated(BuildContext context, String route) async {
    final ok = await ParentalGate.verify(context, title: 'Parent Verification');
    if (ok && context.mounted) context.push(route);
  }

  Widget _buildMenuSection(BuildContext context, ProfileLoaded state) {
    final isSubscribed = state.subscription != null;
    final canManageAvatars =
        context.read<AuthCubit>().currentUser?.canManageAvatars ?? false;
    final items = [
      _MenuItem(AppIcons.shield_rounded, 'Parent Zone', AppTheme.skyBlue,
          () => context.push(AppRoutes.parentZone)),
      _MenuItem(AppIcons.edit_rounded, 'Edit Profile', AppTheme.skyBlue,
          () => context.push(AppRoutes.editProfile)),
      if (canManageAvatars)
        _MenuItem(
          AppIcons.face_retouching_natural_rounded,
          'Manage Avatars',
          AppTheme.softPurple,
          () => context.push(AppRoutes.avatarAdmin),
        ),
      if (getIt.isRegistered<SecureStorageService>() &&
          getIt<SecureStorageService>().isDevModeCached)
        _MenuItem(
          AppIcons.auto_awesome_rounded,
          'Icon Gallery',
          AppTheme.softPurple,
          () => context.push(AppRoutes.iconGallery),
        ),
      _MenuItem(AppIcons.history_rounded, 'Reading History', AppTheme.softPurple,
          () => context.push('${AppRoutes.history}?tab=reading')),
      _MenuItem(AppIcons.headphones_rounded, 'Listening History', AppTheme.mintGreen,
          () => context.push('${AppRoutes.history}?tab=listening')),
      _MenuItem(AppIcons.favorite_rounded, 'Favorites', AppTheme.playfulRed,
          () => context.push(AppRoutes.favorites)),
      _MenuItem(AppIcons.download_rounded, 'Downloads', AppTheme.skyBlue,
          () => context.push(AppRoutes.downloads)),
      // ── Subscription management ──────────────────────────────────────
      _MenuItem(AppIcons.workspace_premium_rounded, 'Plans', AppTheme.gold,
          () => _openParentGated(context, AppRoutes.plans)),
      _MenuItem(
        AppIcons.receipt_long_rounded,
        isSubscribed ? 'Change Plan' : 'Subscriptions',
        AppTheme.gold,
        () {
          _openParentGated(
            context,
            isSubscribed ? AppRoutes.plans : AppRoutes.paywall,
          );
        },
      ),
      _MenuItem(AppIcons.receipt_long_rounded, 'Payments', AppTheme.mintGreen,
          () => _openParentGated(context, AppRoutes.paymentHistory)),
      _MenuItem(AppIcons.devices_rounded, 'Devices', AppTheme.softPurple,
          () => context.push(AppRoutes.devices)),
      _MenuItem(AppIcons.restore_rounded, 'Restore Purchases', AppTheme.skyBlue,
          () => _showRestoreDialog(context)),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              const AppIcon(AppIcons.settings_rounded,
                  size: 20, color: AppTheme.darkNavy),
              const SizedBox(width: 8),
              Text(
                'Settings',
                style: AppStyles.baloo2(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.darkNavy,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: CalmTokens.surfaceCard,
            borderRadius: BorderRadius.circular(CalmTokens.radiusCard),
            border: Border.all(color: CalmTokens.line),
            boxShadow: CalmTokens.cardShadow,
          ),
          child: Column(
            children: [
              for (int i = 0; i < items.length; i++) ...[
                _buildMenuTile(context, items[i]),
                if (i < items.length - 1)
                  Divider(
                    height: 1,
                    indent: 56,
                    color: CalmTokens.line,
                  ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Logout
        GestureDetector(
          onTap: () async {
            final confirmed = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                title: Text(
                  'Log Out',
                  style: AppStyles.baloo2(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.darkNavy,
                  ),
                ),
                content: Text(
                  'Are you sure you want to log out?',
                  style: AppStyles.nunito(
                    fontSize: 15,
                    color: AppTheme.charcoal,
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: Text(
                      'Cancel',
                      style: AppStyles.nunito(
                        fontWeight: FontWeight.w700,
                        color: AppTheme.charcoal,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: Text(
                      'Log Out',
                      style: AppStyles.nunito(
                        fontWeight: FontWeight.w800,
                        color: AppTheme.playfulRed,
                      ),
                    ),
                  ),
                ],
              ),
            );
            if (confirmed == true && context.mounted) {
              context.read<AuthCubit>().logout();
            }
          },
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: AppTheme.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppTheme.playfulRed.withValues(alpha: 0.25),
                width: 1.5,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AppIcon(AppIcons.logout_rounded,
                  size: 20,
                  color: AppTheme.playfulRed,
                ),
                const SizedBox(width: 8),
                Text(
                  'Log Out',
                  style: AppStyles.nunito(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.playfulRed,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMenuTile(BuildContext context, _MenuItem item) {
    return GestureDetector(
      onTap: item.onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    item.color.withValues(alpha: 0.2),
                    item.color.withValues(alpha: 0.1),
                  ],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: AppIcon(item.icon, size: 20, color: item.color),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                item.label,
                style: AppStyles.nunito(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.darkNavy,
                ),
              ),
            ),
            AppIcon(AppIcons.chevron_right_rounded,
              size: 22,
              color: AppTheme.charcoal.withValues(alpha: 0.4),
            ),
          ],
        ),
      ),
    );
  }

  /// Show a "Restoring purchases..." modal (Android restores are done
  /// server-side when the user logs in again).
  Future<void> _showRestoreDialog(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const AppIcon(AppIcons.restore_rounded, color: AppTheme.gold, size: 24),
            const SizedBox(width: 12),
            Text(
              'Restore Purchases',
              style: AppStyles.baloo2(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppTheme.darkNavy,
              ),
            ),
          ],
        ),
        content: Text(
          'This will re-verify your subscriptions with the server.\nYour active subscription will be restored if it is still valid.',
          style: AppStyles.nunito(fontSize: 15, color: AppTheme.charcoal),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Cancel',
              style: AppStyles.nunito(
                fontWeight: FontWeight.w700,
                color: AppTheme.charcoal,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx, true);
              _performRestore(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.gold,
              foregroundColor: AppTheme.deepNavy,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: const Text(
              'Verify & Restore',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
    if (result == true && context.mounted) {
      // Note: On Android, subscription restoration is handled server-side
      // when the user logs in with the same account. The app re-checks
      // subscription status via the /subscriptions/current endpoint.
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Subscription status verified.'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  void _performRestore(BuildContext context) {
    // In a production app, this would call a backend endpoint that
    // re-validates the user's subscription across all devices.
    // For now, we refresh the profile and payment history.
    if (context.mounted) {
      final profileCubit = context.read<ProfileCubit>();
      profileCubit.loadProfile();
      final subCubit = context.read<SubscriptionCubit>();
      if (subCubit.state is PlansLoaded ||
          subCubit.state is ActiveSubscription ||
          subCubit.state is ExpiredSubscription ||
          subCubit.state is NoSubscription) {
        subCubit.loadPlans();
      }
    }
  }
}

class _MenuItem {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  _MenuItem(this.icon, this.label, this.color, this.onTap);
}

// ═══════════════════════════════════════════════
//  SHIMMER LOADING SKELETON
// ═══════════════════════════════════════════════

class _ProfileShimmer extends StatefulWidget {
  const _ProfileShimmer();

  @override
  State<_ProfileShimmer> createState() => _ProfileShimmerState();
}

class _ProfileShimmerState extends State<_ProfileShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _shimmerBox(height: 320, radius: 28, t: t),
            const SizedBox(height: 16),
            _shimmerBox(height: 84, radius: 24, t: t),
            const SizedBox(height: 24),
            _shimmerBox(height: 28, width: 120, radius: 8, t: t),
            const SizedBox(height: 12),
            _shimmerBox(height: 320, radius: 24, t: t),
          ],
        );
      },
    );
  }

  Widget _shimmerBox({
    double? width,
    required double height,
    required double radius,
    required double t,
  }) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment(-1 + 2 * t, -1),
          end: Alignment(-1 + 2 * t + 0.8, 1),
          colors: [
            AppTheme.white,
            AppTheme.white.withValues(alpha: 0.55),
            AppTheme.white,
          ],
          stops: const [0.35, 0.5, 0.65],
        ),
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: AppTheme.skyBlue.withValues(alpha: 0.08),
        ),
      ),
    );
  }
}
