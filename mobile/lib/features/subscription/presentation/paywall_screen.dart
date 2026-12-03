import 'package:naik_mobile/shared/icons/app_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:naik_mobile/shared/styles.dart';

import '../../../core/navigation/app_router.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../core/utils/money.dart';
import '../../../shared/animations/animated_widgets.dart';
import '../../../shared/animations/kids_motion.dart';
import '../../../shared/models/models.dart';
import '../../../shared/widgets/calm_widgets.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../domain/subscription_state.dart';
import 'subscription_cubit.dart';

/// Calm paywall. Plans are read from the API; every payment action is still
/// behind [ParentalGate] and the real backend payment flow.
class PaywallScreen extends StatelessWidget {
  const PaywallScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<SubscriptionCubit>().state;
    final isLocked = state.isLocked;
    final accessTier = state.accessTier;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: const BariisaaAppBar(
        calm: true,
        title: 'Premium',
        showMenu: false,
        showProfile: false,
      ),
      body: isLocked
          ? _buildLockedState(context, accessTier)
          : _buildAccessGranted(context),
    );
  }

  Widget _buildLockedState(BuildContext context, String accessTier) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        CalmTokens.screenPadding,
        12,
        CalmTokens.screenPadding,
        32,
      ),
      children: [
        const FadeSlideIn(
          child: CalmPageHeader(
            title: 'Premium library',
            subtitle: 'One plan, every book, story and song',
            icon: AppIcons.workspace_premium_rounded,
          ),
        ),
        const SizedBox(height: CalmTokens.gapMd),
        FadeSlideIn(
          delay: BariisaaMotion.stagger,
          child: CalmCard(
            child: Row(
              children: [
                const AppIcon(AppIcons.lock_outline_rounded,
                  color: CalmTokens.inkMuted,
                ),
                const SizedBox(width: CalmTokens.gap),
                Expanded(
                  child: Text(
                    'This ${accessTier.toLowerCase()} content is part of '
                    'Premium. A parent can choose a plan below.',
                    style: AppStyles.nunito(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: CalmTokens.inkMuted,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: CalmTokens.gapLg),
        const CalmSectionHeader(
          title: 'Available plans',
          actionLabel: null,
          onAction: null,
        ),
        const SizedBox(height: CalmTokens.gap),
        const _BuildPlansList(),
      ],
    );
  }

  Widget _buildAccessGranted(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(CalmTokens.screenPadding),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const AnimatedSuccessCheck(size: 92),
            const SizedBox(height: CalmTokens.gapLg),
            Text(
              'Premium is active',
              style: AppStyles.baloo2(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: CalmTokens.ink,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              'You have access to all available content.',
              style: AppStyles.nunito(
                fontSize: 15,
                color: CalmTokens.inkMuted,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _BuildPlansList extends StatefulWidget {
  const _BuildPlansList();

  @override
  State<_BuildPlansList> createState() => _BuildPlansListState();
}

class _BuildPlansListState extends State<_BuildPlansList> {
  @override
  void initState() {
    super.initState();
    context.read<SubscriptionCubit>().loadPlans();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SubscriptionCubit, SubscriptionState>(
      builder: (context, state) {
        final plans = state is PlansLoaded
            ? state.plans.cast<SubscriptionPlanModel>()
            : <SubscriptionPlanModel>[];
        if (plans.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: AnimatedLoadingDots(label: 'Loading plans'),
            ),
          );
        }
        return Column(
          children: [
            for (var i = 0; i < plans.length; i++)
              FadeSlideIn(
                delay: BariisaaMotion.stagger * i,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _PlanCard(plan: plans[i]),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _PlanCard extends StatelessWidget {
  final SubscriptionPlanModel plan;

  const _PlanCard({required this.plan});

  @override
  Widget build(BuildContext context) {
    final subState = context.watch<SubscriptionCubit>().state;
    final isCurrentlySubscribed = subState is ActiveSubscription &&
        subState.subscription?.plan?.id == plan.id;
    final annual = plan.durationMonths == 12;

    return CalmCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  plan.name,
                  style: AppStyles.baloo2(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: CalmTokens.ink,
                  ),
                ),
              ),
              if (annual)
                const CalmBadge(
                  label: 'BEST VALUE',
                  background: Color(0x1FFFC53D),
                  foreground: CalmTokens.ink,
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${formatMoney(plan.price, plan.currency)}${planPriceSuffix(plan.durationMonths)}',
            style: AppStyles.nunito(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: CalmTokens.inkMuted,
            ),
          ),
          const SizedBox(height: CalmTokens.gap),
          if (isCurrentlySubscribed)
            Row(
              children: [
                const AppIcon(AppIcons.check_circle_rounded,
                  size: 18,
                  color: CalmTokens.mint,
                ),
                const SizedBox(width: 6),
                Text(
                  'Current plan',
                  style: AppStyles.nunito(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: CalmTokens.mint,
                  ),
                ),
              ],
            )
          else
            SizedBox(
              width: double.infinity,
              child: AnimatedPrimaryButton(
                label: 'Choose ${plan.name}',
                icon: AppIcons.lock_open_rounded,
                height: 46,
                backgroundColor: CalmTokens.sunshine,
                textColor: CalmTokens.ink,
                onPressed: () => _subscribeToPlan(context, plan),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _subscribeToPlan(
    BuildContext context,
    SubscriptionPlanModel plan,
  ) async {
    final verified =
        await ParentalGate.verify(context, title: 'Parent Verification');
    if (!verified || !context.mounted) return;
    context.push(AppRoutes.payment, extra: plan);
  }
}
