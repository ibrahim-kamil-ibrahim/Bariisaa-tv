import 'package:naik_mobile/shared/icons/app_icons.dart';
import 'package:naik_mobile/shared/icons/kid_icons.dart';
import '../../../core/di/injection.dart';
import '../../../core/storage/secure_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import 'package:naik_mobile/shared/styles.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/navigation/app_router.dart';
import '../../../core/theme/kids_brand.dart';
import '../../../shared/widgets/kids_button.dart';
import '../../../shared/widgets/kids_card.dart';
import '../../../shared/widgets/kids_chip.dart';
import '../../../shared/widgets/kids_section_header.dart';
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
                    return const KidsLoadingState(
                      message: 'Loading profile...',
                    );
                  }
                  if (state is ProfileError) {
                    return KidsErrorState(
                      message: state.message,
                      onRetry: () =>
                          context.read<ProfileCubit>().loadProfile(),
                    );
                  }
                  if (state is ProfileLoaded) {
                    return _buildContent(context, state);
                  }
                  return const KidsLoadingState(
                    message: 'Loading profile...',
                  );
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

  // ── Guest Profile ──────────────────────────────────────

  Widget _buildGuestProfile(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(KidsBrand.spaceXl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [KidsBrand.sky, KidsBrand.skyLight],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: KidsBrand.sky.withValues(alpha: 0.35),
                    blurRadius: 24,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: const Center(
                child: Text('👋', style: TextStyle(fontSize: 52)),
              ),
            ),
            const SizedBox(height: KidsBrand.spaceLg),
            Text(
              'Hello, Guest!',
              style: AppStyles.baloo2(
                fontSize: KidsBrand.h1,
                fontWeight: FontWeight.w700,
                color: KidsBrand.navy,
              ),
            ),
            const SizedBox(height: KidsBrand.spaceSm),
            Text(
              'Create an account to save your\nfavorites, history and progress.',
              textAlign: TextAlign.center,
              style: AppStyles.nunito(
                fontSize: KidsBrand.body,
                fontWeight: FontWeight.w600,
                color: KidsBrand.charcoal,
                height: 1.4,
              ),
            ),
            const SizedBox(height: KidsBrand.spaceSection),
            SizedBox(
              width: double.infinity,
              height: KidsBrand.buttonHeight,
              child: KidsButton.primary(
                onPressed: () => context.push(AppRoutes.signup),
                leadingIcon: const KidIcon(KidIcons.person_add_rounded,
                  size: 20, color: KidsBrand.deepNavy),
                child: const Text('Create Account'),
              ),
            ),
            const SizedBox(height: KidsBrand.spaceMd),
            SizedBox(
              width: double.infinity,
              height: KidsBrand.buttonHeight,
              child: KidsButton.secondary(
                onPressed: () => context.push(AppRoutes.login),
                child: const Text('Sign In'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Authenticated Content ──────────────────────────────

  Widget _buildContent(BuildContext context, ProfileLoaded state) {
    final user = state.user;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        KidsBrand.screenPadding,
        12,
        KidsBrand.screenPadding,
        100,
      ),
      children: [
        _buildIdentityCard(context, user),
        const SizedBox(height: KidsBrand.spaceMd),
        if (state.subscription != null) ...[
          _buildSubscriptionCard(context, state),
          const SizedBox(height: KidsBrand.spaceMd),
        ],
        _buildMenuSection(context, state),
      ],
    );
  }

  // ── Identity Card ──────────────────────────────────────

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

    return KidsCard(
      isAuth: true,
      child: Column(
        children: [
          // Header with brand gradient (purple → blue)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(24, 30, 24, 26),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [KidsBrand.purple, KidsBrand.sky],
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
                              color: KidsBrand.sunny,
                              width: 3.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: KidsBrand.sunny.withValues(alpha: 0.45),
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
                                    color: KidsBrand.deepNavy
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
                                      color: KidsBrand.deepNavy
                                          .withValues(alpha: 0.35),
                                      child: const AppIcon(
                                        AppIcons.person_rounded,
                                        size: 54,
                                        color: KidsBrand.white,
                                      ),
                                    ),
                                    errorWidget: (_, _, _) => Container(
                                      color: KidsBrand.deepNavy
                                          .withValues(alpha: 0.35),
                                      child: Center(
                                        child: Text(
                                          initial,
                                          style: AppStyles.baloo2(
                                            fontSize: 46,
                                            fontWeight: FontWeight.w800,
                                            color: KidsBrand.sunny,
                                          ),
                                        ),
                                      ),
                                    ),
                                  )
                                : Container(
                                    color: KidsBrand.deepNavy
                                        .withValues(alpha: 0.35),
                                    child: Center(
                                      child: Text(
                                        initial,
                                        style: AppStyles.baloo2(
                                          fontSize: 46,
                                          fontWeight: FontWeight.w800,
                                          color: KidsBrand.sunny,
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
                              color: KidsBrand.sunny,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: KidsBrand.white,
                                width: 2.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.2),
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                            child: const AppIcon(
                              AppIcons.camera_alt_rounded,
                              size: 16,
                              color: KidsBrand.deepNavy,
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
                    color: KidsBrand.white,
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
                      fontSize: KidsBrand.secondary,
                      fontWeight: FontWeight.w600,
                      color: KidsBrand.white.withValues(alpha: 0.75),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                if (hasEmail || hasPhone) ...[
                  const SizedBox(height: KidsBrand.spaceSm),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: KidsBrand.white.withValues(alpha: 0.15),
                      borderRadius:
                          BorderRadius.circular(KidsBrand.radiusPill),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppIcon(
                          hasEmail
                              ? AppIcons.email_rounded
                              : AppIcons.phone_rounded,
                          size: 13,
                          color: KidsBrand.white.withValues(alpha: 0.85),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            (user.email?.isNotEmpty ?? false)
                                ? user.email!
                                : (user.phone ?? ''),
                            style: AppStyles.nunito(
                              fontSize: KidsBrand.minFontSize,
                              fontWeight: FontWeight.w600,
                              color: KidsBrand.white.withValues(alpha: 0.9),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: KidsBrand.spaceMd),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: KidsBrand.spaceSm,
                  runSpacing: KidsBrand.spaceXs,
                  children: [
                    KidsChip(
                      icon: AppIcons.language_rounded,
                      label: _langLabel(user.preferredLanguage),
                      variant: KidsChipVariant.story,
                    ),
                    KidsChip(
                      icon: user.emailVerified
                          ? AppIcons.verified_rounded
                          : AppIcons.error_outline_rounded,
                      label: (user.email?.isNotEmpty ?? false)
                          ? (user.emailVerified
                              ? 'Email verified'
                              : 'Email not verified')
                          : 'Add email',
                      variant: user.emailVerified
                          ? KidsChipVariant.play
                          : KidsChipVariant.listen,
                      onTap: () => context.push(AppRoutes.editProfile),
                    ),
                    KidsChip(
                      icon: user.phoneVerified
                          ? AppIcons.verified_rounded
                          : AppIcons.error_outline_rounded,
                      label: (user.phone?.isNotEmpty ?? false)
                          ? (user.phoneVerified
                              ? 'Phone verified'
                              : 'Phone not verified')
                          : 'Add phone',
                      variant: user.phoneVerified
                          ? KidsChipVariant.read
                          : KidsChipVariant.story,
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
                    color: KidsBrand.sky,
                    onTap: () =>
                        context.push('${AppRoutes.history}?tab=reading'),
                  ),
                ),
                const SizedBox(width: KidsBrand.spaceSm),
                Expanded(
                  child: _statTile(
                    emoji: '❤️',
                    label: 'Favorites',
                    color: KidsBrand.red,
                    onTap: () => context.push(AppRoutes.favorites),
                  ),
                ),
                const SizedBox(width: KidsBrand.spaceSm),
                Expanded(
                  child: _statTile(
                    emoji: '🎧',
                    label: 'Listening',
                    color: KidsBrand.mint,
                    onTap: () => context
                        .push('${AppRoutes.history}?tab=listening'),
                  ),
                ),
              ],
            ),
          ),
        ],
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
          borderRadius: BorderRadius.circular(KidsBrand.radiusButton),
          border: Border.all(
            color: color.withValues(alpha: 0.25),
            width: 1,
          ),
        ),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 26)),
            const SizedBox(height: KidsBrand.spaceXs),
            Text(
              label,
              style: AppStyles.nunito(
                fontSize: KidsBrand.minFontSize,
                fontWeight: FontWeight.w800,
                color: KidsBrand.navy,
              ),
            ),
          ],
        ),
      ),
    );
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

  // ── Subscription Card ──────────────────────────────────

  Widget _buildSubscriptionCard(BuildContext context, ProfileLoaded state) {
    final sub = state.subscription!;
    return KidsCard(
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: KidsBrand.sunny.withValues(alpha: 0.18),
              borderRadius:
                  BorderRadius.circular(KidsBrand.radiusButton),
            ),
            child: const AppIcon(
              AppIcons.workspace_premium_rounded,
              size: 26,
              color: KidsBrand.navy,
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
                          fontSize: KidsBrand.cardTitle,
                          fontWeight: FontWeight.w700,
                          color: KidsBrand.navy,
                        ),
                      ),
                    ),
                    const SizedBox(width: KidsBrand.spaceSm),
                    KidsChip(
                      label: 'ACTIVE',
                      variant: KidsChipVariant.play,
                    ),
                  ],
                ),
                Text(
                  '${sub.daysRemaining} days remaining',
                  style: AppStyles.nunito(
                    fontSize: KidsBrand.secondary,
                    fontWeight: FontWeight.w600,
                    color: KidsBrand.charcoal,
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
                fontSize: KidsBrand.label,
                fontWeight: FontWeight.w800,
                color: KidsBrand.sky,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Menu Section ───────────────────────────────────────

  Future<void> _openParentGated(BuildContext context, String route) async {
    final ok = await ParentalGate.verify(context, title: 'Parent Verification');
    if (ok && context.mounted) context.push(route);
  }

  Widget _buildMenuSection(BuildContext context, ProfileLoaded state) {
    final isSubscribed = state.subscription != null;
    final canManageAvatars =
        context.read<AuthCubit>().currentUser?.canManageAvatars ?? false;
    final items = [
      _MenuItem(
        AppIcons.shield_rounded,
        'Parent Zone',
        KidsBrand.sky,
        () => context.push(AppRoutes.parentZone),
      ),
      _MenuItem(
        AppIcons.edit_rounded,
        'Edit Profile',
        KidsBrand.sky,
        () => context.push(AppRoutes.editProfile),
      ),
      if (canManageAvatars)
        _MenuItem(
          AppIcons.face_retouching_natural_rounded,
          'Manage Avatars',
          KidsBrand.purple,
          () => context.push(AppRoutes.avatarAdmin),
        ),
      if (getIt.isRegistered<SecureStorageService>() &&
          getIt<SecureStorageService>().isDevModeCached)
        _MenuItem(
          AppIcons.auto_awesome_rounded,
          'Icon Gallery',
          KidsBrand.purple,
          () => context.push(AppRoutes.iconGallery),
        ),
      _MenuItem(
        AppIcons.history_rounded,
        'Reading History',
        KidsBrand.purple,
        () => context.push('${AppRoutes.history}?tab=reading'),
      ),
      _MenuItem(
        AppIcons.headphones_rounded,
        'Listening History',
        KidsBrand.mint,
        () => context.push('${AppRoutes.history}?tab=listening'),
      ),
      _MenuItem(
        AppIcons.favorite_rounded,
        'Favorites',
        KidsBrand.red,
        () => context.push(AppRoutes.favorites),
      ),
      _MenuItem(
        AppIcons.download_rounded,
        'Downloads',
        KidsBrand.sky,
        () => context.push(AppRoutes.downloads),
      ),
      _MenuItem(
        AppIcons.workspace_premium_rounded,
        'Plans',
        KidsBrand.sunny,
        () => _openParentGated(context, AppRoutes.plans),
      ),
      _MenuItem(
        AppIcons.receipt_long_rounded,
        isSubscribed ? 'Change Plan' : 'Subscriptions',
        KidsBrand.sunny,
        () {
          _openParentGated(
            context,
            isSubscribed ? AppRoutes.plans : AppRoutes.paywall,
          );
        },
      ),
      _MenuItem(
        AppIcons.receipt_long_rounded,
        'Payments',
        KidsBrand.mint,
        () => _openParentGated(context, AppRoutes.paymentHistory),
      ),
      _MenuItem(
        AppIcons.devices_rounded,
        'Devices',
        KidsBrand.purple,
        () => context.push(AppRoutes.devices),
      ),
      _MenuItem(
        AppIcons.restore_rounded,
        'Restore Purchases',
        KidsBrand.sky,
        () => _showRestoreDialog(context),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KidsSectionHeader(
          title: 'Settings',
          onSeeAll: null,
        ),
        const SizedBox(height: KidsBrand.spaceMd),
        KidsCard(
          child: Column(
            children: [
              for (int i = 0; i < items.length; i++) ...[
                _buildMenuTile(context, items[i]),
                if (i < items.length - 1)
                  Divider(
                    height: 1,
                    indent: 56,
                    color: KidsBrand.line,
                  ),
              ],
            ],
          ),
        ),
        const SizedBox(height: KidsBrand.spaceMd),
        // Logout
        GestureDetector(
          onTap: () async {
            final confirmed = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                shape: RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(KidsBrand.radiusSheet),
                ),
                title: Text(
                  'Log Out',
                  style: AppStyles.baloo2(
                    fontSize: KidsBrand.screenTitle,
                    fontWeight: FontWeight.w700,
                    color: KidsBrand.navy,
                  ),
                ),
                content: Text(
                  'Are you sure you want to log out?',
                  style: AppStyles.nunito(
                    fontSize: KidsBrand.body,
                    fontWeight: FontWeight.w600,
                    color: KidsBrand.charcoal,
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: Text(
                      'Cancel',
                      style: AppStyles.nunito(
                        fontWeight: FontWeight.w700,
                        color: KidsBrand.charcoal,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: Text(
                      'Log Out',
                      style: AppStyles.nunito(
                        fontWeight: FontWeight.w800,
                        color: KidsBrand.red,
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
          child: KidsCard(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AppIcon(
                  AppIcons.logout_rounded,
                  size: 20,
                  color: KidsBrand.red,
                ),
                const SizedBox(width: KidsBrand.spaceSm),
                Text(
                  'Log Out',
                  style: AppStyles.nunito(
                    fontSize: KidsBrand.body,
                    fontWeight: FontWeight.w800,
                    color: KidsBrand.red,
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
        padding: const EdgeInsets.symmetric(
          horizontal: KidsBrand.spaceMd,
          vertical: 14,
        ),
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
                borderRadius:
                    BorderRadius.circular(KidsBrand.radiusXs),
              ),
              child: AppIcon(item.icon, size: 20, color: item.color),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                item.label,
                style: AppStyles.nunito(
                  fontSize: KidsBrand.body,
                  fontWeight: FontWeight.w700,
                  color: KidsBrand.navy,
                ),
              ),
            ),
            AppIcon(
              AppIcons.chevron_right_rounded,
              size: 22,
              color: KidsBrand.charcoal.withValues(alpha: 0.4),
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
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(KidsBrand.radiusSheet),
        ),
        title: Row(
          children: [
            const AppIcon(
              AppIcons.restore_rounded,
              color: KidsBrand.sunny,
              size: 24,
            ),
            const SizedBox(width: 12),
            Text(
              'Restore Purchases',
              style: AppStyles.baloo2(
                fontSize: KidsBrand.screenTitle,
                fontWeight: FontWeight.w700,
                color: KidsBrand.navy,
              ),
            ),
          ],
        ),
        content: Text(
          'This will re-verify your subscriptions with the server.\nYour active subscription will be restored if it is still valid.',
          style: AppStyles.nunito(
            fontSize: KidsBrand.body,
            color: KidsBrand.charcoal,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Cancel',
              style: AppStyles.nunito(
                fontWeight: FontWeight.w700,
                color: KidsBrand.charcoal,
              ),
            ),
          ),
          KidsButton.primary(
            onPressed: () {
              Navigator.pop(ctx, true);
              _performRestore(context);
            },
            child: const Text('Verify & Restore'),
          ),
        ],
      ),
    );
    if (result == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Subscription status verified.'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  void _performRestore(BuildContext context) {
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
          padding: const EdgeInsets.all(KidsBrand.screenPadding),
          children: [
            _shimmerBox(height: 320, radius: KidsBrand.radiusCard, t: t),
            const SizedBox(height: KidsBrand.spaceMd),
            _shimmerBox(height: 84, radius: KidsBrand.radiusCard, t: t),
            const SizedBox(height: KidsBrand.spaceLg),
            _shimmerBox(height: 28, width: 120, radius: KidsBrand.radiusXs, t: t),
            const SizedBox(height: KidsBrand.spaceMd),
            _shimmerBox(height: 320, radius: KidsBrand.radiusCard, t: t),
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
            KidsBrand.white,
            KidsBrand.white.withValues(alpha: 0.55),
            KidsBrand.white,
          ],
          stops: const [0.35, 0.5, 0.65],
        ),
        border: Border.all(
          color: KidsBrand.sky.withValues(alpha: 0.08),
        ),
      ),
    );
  }
}
