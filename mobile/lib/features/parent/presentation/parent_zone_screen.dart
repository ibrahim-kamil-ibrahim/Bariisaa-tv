import 'package:naik_mobile/shared/icons/app_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:naik_mobile/shared/styles.dart';

import '../../../core/navigation/app_router.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../core/utils/money.dart';
import '../../../shared/animations/animated_widgets.dart';
import '../../../shared/animations/kids_motion.dart';
import '../../../shared/models/models.dart';
import '../../../shared/widgets/calm_widgets.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../../shared/background/live_background_settings.dart';
import '../../auth/presentation/auth_cubit.dart';
import '../../profile/domain/profile_state.dart';
import '../../profile/presentation/profile_cubit.dart';

/// Parent-gated area: account, subscription, payments and safety notes.
///
/// Nothing here is reachable without passing [ParentalGate]. Payment and
/// subscription actions still go through the existing backend flows.
class ParentZoneScreen extends StatefulWidget {
  const ParentZoneScreen({super.key});

  @override
  State<ParentZoneScreen> createState() => _ParentZoneScreenState();
}

class _ParentZoneScreenState extends State<ParentZoneScreen> {
  bool _verified = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _verify());
    final cubit = context.read<ProfileCubit>();
    if (cubit.state is ProfileInitial) {
      cubit.loadProfile();
    }
  }

  Future<void> _verify() async {
    final ok = await ParentalGate.verify(context, title: 'Parent Zone');
    if (!mounted) return;
    if (!ok) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.profile);
      }
      return;
    }
    setState(() => _verified = true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: BariisaaAppBar(calm: true, title: 'Parent Zone'),
      body: !_verified
          ? const Center(
              child: AnimatedLoadingDots(label: 'Waiting for parent check'),
            )
          : BlocBuilder<ProfileCubit, ProfileState>(
              builder: (context, state) {
                final user = state is ProfileLoaded ? state.user : null;
                final sub = state is ProfileLoaded ? state.subscription : null;
                return ListView(
                  padding: const EdgeInsets.fromLTRB(
                    CalmTokens.screenPadding,
                    8,
                    CalmTokens.screenPadding,
                    32,
                  ),
                  children: [
                    const FadeSlideIn(
                      child: CalmPageHeader(
                        title: 'Parent Zone',
                        subtitle: 'Account, plan and safety',
                        icon: AppIcons.shield_rounded,
                      ),
                    ),
                    const SizedBox(height: CalmTokens.gapMd),
                    FadeSlideIn(
                      delay: BariisaaMotion.stagger,
                      child: _accountCard(user),
                    ),
                    const SizedBox(height: CalmTokens.gap),
                    FadeSlideIn(
                      delay: BariisaaMotion.stagger * 2,
                      child: _planCard(sub),
                    ),
                    const SizedBox(height: CalmTokens.gap),
                    FadeSlideIn(
                      delay: BariisaaMotion.stagger * 3,
                      child: _paymentsCard(),
                    ),
                    const SizedBox(height: CalmTokens.gap),
                    FadeSlideIn(
                      delay: BariisaaMotion.stagger * 4,
                      child: _safetyCard(),
                    ),
                    const SizedBox(height: CalmTokens.gap),
                    FadeSlideIn(
                      delay: BariisaaMotion.stagger * 5,
                      child: _pinCard(),
                    ),
                    const SizedBox(height: CalmTokens.gap),
                    FadeSlideIn(
                      delay: BariisaaMotion.stagger * 6,
                      child: _appearanceCard(),
                    ),
                    const SizedBox(height: CalmTokens.gapXl),
                    AnimatedSecondaryButton(
                      label: 'Sign out',
                      icon: AppIcons.logout_rounded,
                      textColor: CalmTokens.coral,
                      borderColor: CalmTokens.coral.withValues(alpha: 0.4),
                      onPressed: _signOut,
                    ),
                  ],
                );
              },
            ),
    );
  }

  Widget _accountCard(UserModel? user) {
    return CalmCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle('Account', AppIcons.person_rounded),
          const SizedBox(height: CalmTokens.gap),
          _row('Name', user?.name ?? '—'),
          _row('Username', user?.username ?? '—'),
          _row(
            'Email',
            user?.email ?? 'Not added',
            verified: user?.emailVerified,
          ),
          _row(
            'Phone',
            user?.phone ?? 'Not added',
            verified: user?.phoneVerified,
          ),
        ],
      ),
    );
  }

  Widget _planCard(SubscriptionModel? sub) {
    final active = sub?.isActive == true;
    return CalmCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle('Subscription', AppIcons.workspace_premium_rounded),
          const SizedBox(height: CalmTokens.gap),
          if (sub == null)
            Text(
              'Free plan — no active subscription.',
              style: _bodyStyle(),
            )
          else ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${sub.plan.name} plan',
                    style: AppStyles.baloo2(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: CalmTokens.ink,
                    ),
                  ),
                ),
                CalmBadge(
                  label: active ? 'ACTIVE' : 'EXPIRED',
                  background: (active ? CalmTokens.mint : CalmTokens.coral)
                      .withValues(alpha: 0.14),
                  foreground: active ? CalmTokens.mint : CalmTokens.coral,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${formatMoney(sub.plan.price, sub.plan.currency)} · '
              '${active ? 'renews' : 'expired'} '
              '${DateFormat('d MMM yyyy').format(sub.endDate.toLocal())}',
              style: _bodyStyle(),
            ),
          ],
          const SizedBox(height: CalmTokens.gap),
          Row(
            children: [
              Expanded(
                child: AnimatedSecondaryButton(
                  label: 'Manage plan',
                  icon: AppIcons.tune_rounded,
                  textColor: CalmTokens.ink,
                  borderColor: CalmTokens.lineStrong,
                  onPressed: () => context.push(AppRoutes.plans),
                ),
              ),
              const SizedBox(width: CalmTokens.gapSm),
              Expanded(
                child: AnimatedSecondaryButton(
                  label: 'Payments',
                  icon: AppIcons.receipt_long_rounded,
                  textColor: CalmTokens.ink,
                  borderColor: CalmTokens.lineStrong,
                  onPressed: () => context.push(AppRoutes.paymentHistory),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _paymentsCard() {
    return CalmCard(
      onTap: () => context.push(AppRoutes.paymentHistory),
      child: Row(
        children: [
          const AppIcon(AppIcons.receipt_long_rounded, color: CalmTokens.sky),
          const SizedBox(width: CalmTokens.gap),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Payment history',
                  style: AppStyles.nunito(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: CalmTokens.ink,
                  ),
                ),
                Text(
                  'Receipts and transaction status',
                  style: _captionStyle(),
                ),
              ],
            ),
          ),
          const AppIcon(AppIcons.chevron_right_rounded, color: CalmTokens.inkFaint),
        ],
      ),
    );
  }

  Widget _safetyCard() {
    return CalmCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle('Safety & privacy', AppIcons.lock_rounded),
          const SizedBox(height: CalmTokens.gap),
          _safetyLine('No ads and no third-party trackers in the kids area.'),
          _safetyLine('Payments and account changes stay behind this gate.'),
          _safetyLine('We only store the data needed to run the library.'),
          const SizedBox(height: CalmTokens.gapSm),
          TextButton(
            onPressed: _showPrivacy,
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              alignment: Alignment.centerLeft,
            ),
            child: Text(
              'Read the privacy note',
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

  Widget _pinCard() {
    return CalmCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle('Parent PIN', AppIcons.password_rounded),
          const SizedBox(height: CalmTokens.gap),
          Text(
            'Set a 4 to 6 digit PIN after verifying your identity. Use it when the app asks for a parent.',
            style: AppStyles.nunito(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: CalmTokens.inkMuted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: CalmTokens.gapSm),
          TextButton(
            onPressed: () => context.push(AppRoutes.parentPin),
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              alignment: Alignment.centerLeft,
            ),
            child: Text(
              'Set or change PIN',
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

  Widget _appearanceCard() {
    return ValueListenableBuilder<bool>(
      valueListenable: LiveBackgroundSettings.enabled,
      builder: (context, enabled, _) {
        return CalmCard(
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: CalmTokens.surfaceMuted,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const AppIcon(AppIcons.auto_awesome_rounded,
                  size: 20,
                  color: CalmTokens.inkMuted,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Animated background',
                      style: AppStyles.baloo2(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: CalmTokens.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      enabled
                          ? 'Gentle sky, clouds and hills behind the app.'
                          : 'Off. Screens use a plain calm surface.',
                      style: AppStyles.nunito(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: CalmTokens.inkMuted,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Switch.adaptive(
                value: enabled,
                activeThumbColor: CalmTokens.sunshine,
                onChanged: LiveBackgroundSettings.setEnabled,
              ),
            ],
          ),
        );
      },
    );
  }

  void _showPrivacy() {
    showBariisaaDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(CalmTokens.radiusSheet),
        ),
        title: const Text('Privacy note'),
        content: Text(
          'Bariisaa TV stores the account details needed to sync progress, '
          'favorites and offline downloads. The kids area has no ads and no '
          'external links. Payment details are handled by the payment '
          'provider and are never stored in the app.\n\n'
          'Parents can manage the plan and payment history from this Parent '
          'Zone. Contact support to delete an account.',
          style: _bodyStyle(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _signOut() async {
    final confirmed = await showBariisaaDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(CalmTokens.radiusSheet),
        ),
        title: const Text('Sign out?'),
        content: const Text(
          'Offline downloads stay on this device. You can sign in again at '
          'any time.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Sign out',
              style: TextStyle(color: CalmTokens.coral),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await context.read<AuthCubit>().logout();
    if (!mounted) return;
    context.go(AppRoutes.login);
  }

  Widget _cardTitle(String title, IconData icon) {
    return Row(
      children: [
        AppIcon(icon, size: 18, color: CalmTokens.inkMuted),
        const SizedBox(width: 8),
        Text(
          title,
          style: AppStyles.baloo2(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: CalmTokens.ink,
          ),
        ),
      ],
    );
  }

  Widget _row(String label, String value, {bool? verified}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          SizedBox(
            width: 86,
            child: Text(label, style: _captionStyle()),
          ),
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppStyles.nunito(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: CalmTokens.ink,
              ),
            ),
          ),
          if (verified != null)
            AppIcon(verified ? AppIcons.verified_rounded : AppIcons.error_outline_rounded,
              size: 16,
              color: verified ? CalmTokens.mint : CalmTokens.sunshine,
            ),
        ],
      ),
    );
  }

  Widget _safetyLine(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: AppIcon(AppIcons.circle, size: 6, color: CalmTokens.inkFaint),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: _bodyStyle())),
        ],
      ),
    );
  }

  TextStyle _bodyStyle() => AppStyles.nunito(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: CalmTokens.inkMuted,
        height: 1.4,
      );

  TextStyle _captionStyle() => AppStyles.nunito(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: CalmTokens.inkMuted,
      );
}
