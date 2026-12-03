import 'package:naik_mobile/shared/icons/app_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:naik_mobile/shared/styles.dart';
import '../../../core/navigation/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../shared/models/models.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../domain/subscription_state.dart';
import 'subscription_cubit.dart';
import '../../auth/domain/auth_state.dart';
import '../../auth/presentation/auth_cubit.dart';

/// Dedicated payment screen with 3 methods:
///  1. Manual    - bank transfer / mobile money (user submits a reference, admin approves)
///  2. Stripe    - international card checkout via Stripe
///  3. ChechePay - hosted ETB checkout (wallets and bank cards)
class PaymentScreen extends StatefulWidget {
  final SubscriptionPlanModel plan;

  const PaymentScreen({super.key, required this.plan});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  int _methodIndex = 2; // 0=Manual payment, 1=Stripe, 2=ChechePay (default)
  String _manualChannel = 'BANK'; // BANK | MOBILE_MONEY
  final _referenceController = TextEditingController();
  final _accountNameController = TextEditingController();
  final _couponController = TextEditingController();

  @override
  void dispose() {
    _referenceController.dispose();
    _accountNameController.dispose();
    _couponController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan;

    return BlocConsumer<SubscriptionCubit, SubscriptionState>(
      listener: _onStateChanged,
      builder: (context, state) {
        final isLoading = state is SubscriptionLoading;
        return Scaffold(
          backgroundColor: Colors.transparent,
          appBar: const BariisaaAppBar(
            title: 'Payment',
            showMenu: false,
            showProfile: false,
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.skyBlue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.skyBlue.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      const Text('🔒', style: TextStyle(fontSize: 22)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Grown-ups only — please complete this step together.',
                          style: AppStyles.nunito(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.darkNavy),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _PlanSummaryCard(plan: plan),
                const SizedBox(height: 20),
                Text('Choose Payment Method', style: AppStyles.baloo2(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.darkNavy)),
                const SizedBox(height: 12),
                _MethodSelector(selected: _methodIndex, onTap: (i) => setState(() => _methodIndex = i)),
                const SizedBox(height: 16),
                if (_methodIndex == 0) _buildManualSection(),
                if (_methodIndex == 1) _buildStripeSection(),
                if (_methodIndex == 2) _buildChechePaySection(),
                const SizedBox(height: 16),
                _buildCouponField(),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: isLoading ? null : () => _pay(plan),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.sunnyYellow,
                      foregroundColor: AppTheme.darkNavy,
                      disabledBackgroundColor: AppTheme.sunnyYellow.withValues(alpha: 0.5),
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    ),
                    child: isLoading
                        ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: AppTheme.darkNavy))
                        : Text(
                            'Pay ${formatMoney(plan.price, plan.currency)}',
                            style: AppStyles.nunito(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.darkNavy),
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: Text(
                    'Ask a grown-up before you pay.',
                    style: AppStyles.nunito(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.charcoal),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ── Manual section ──────────────────────────────────────────────
  Widget _buildManualSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Manual payment',
          style: AppStyles.baloo2(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.darkNavy),
        ),
        const SizedBox(height: 4),
        Text(
          'Transfer the amount using the details below, then submit your transaction reference. An admin verifies it before activating your plan.',
          style: AppStyles.nunito(fontSize: 13, color: AppTheme.charcoal, height: 1.4),
        ),
        const SizedBox(height: 14),
        Text('Send payment to:', style: AppStyles.nunito(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.darkNavy)),
        const SizedBox(height: 10),
        // Channel dropdown
        DropdownButtonFormField<String>(
          initialValue: _manualChannel,
          decoration: InputDecoration(
            labelText: 'Payment channel',
            labelStyle: AppStyles.nunito(fontSize: 13, color: AppTheme.charcoal),
            filled: true,
            fillColor: AppTheme.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppTheme.softGrey)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppTheme.softGrey)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
          items: const [
            DropdownMenuItem(value: 'BANK', child: Text('Bank Transfer')),
            DropdownMenuItem(value: 'MOBILE_MONEY', child: Text('Mobile Money')),
          ],
          onChanged: (v) => setState(() => _manualChannel = v ?? 'BANK'),
        ),
        const SizedBox(height: 12),
        // Account instructions card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.softGrey),
          ),
          child: _manualChannel == 'BANK'
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _infoRow('Bank', 'CBE Bank'),
                    _infoRow('Account', '1000123456789'),
                    _infoRow('Name', 'Bariisaa TV PLC'),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _infoRow('Provider', 'Mobile Money'),
                    _infoRow('Number', '0911000000'),
                    _infoRow('Name', 'Bariisaa TV PLC'),
                  ],
                ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _accountNameController,
          decoration: InputDecoration(
            labelText: 'Your account name (optional)',
            labelStyle: AppStyles.nunito(fontSize: 13, color: AppTheme.charcoal),
            filled: true,
            fillColor: AppTheme.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppTheme.softGrey)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppTheme.softGrey)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
          style: AppStyles.nunito(fontSize: 14, color: AppTheme.darkNavy),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _referenceController,
          decoration: InputDecoration(
            labelText: 'Transaction reference / ID',
            hintText: 'e.g. 1234567890',
            labelStyle: AppStyles.nunito(fontSize: 13, color: AppTheme.charcoal),
            hintStyle: AppStyles.nunito(fontSize: 13, color: AppTheme.charcoal),
            filled: true,
            fillColor: AppTheme.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppTheme.softGrey)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppTheme.softGrey)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
          style: AppStyles.nunito(fontSize: 14, color: AppTheme.darkNavy),
        ),
        const SizedBox(height: 8),
        Text(
          'After sending, enter the reference above. An admin will verify and activate your subscription.',
          style: AppStyles.nunito(fontSize: 12, color: AppTheme.charcoal),
        ),
      ],
    );
  }

  // ── Stripe section ──────────────────────────────────────────────
  Widget _buildStripeSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.skyBlue.withValues(alpha: 0.4), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: AppTheme.darkNavy.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppTheme.skyBlue.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const AppIcon(AppIcons.lock_rounded, color: AppTheme.skyBlue, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pay with Stripe',
                      style: AppStyles.baloo2(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.darkNavy,
                      ),
                    ),
                    Text(
                      'Debit or credit card checkout',
                      style: AppStyles.nunito(fontSize: 12, color: AppTheme.charcoal),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'You will be redirected to Stripe to complete your card payment securely.',
            style: AppStyles.nunito(fontSize: 13, color: AppTheme.charcoal, height: 1.4),
          ),
        ],
      ),
    );
  }
  // ── Coupon field ────────────────────────────────────────────────
  Widget _buildChechePaySection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.gold.withValues(alpha: 0.5), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppTheme.gold.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const AppIcon(AppIcons.account_balance_wallet_rounded, color: AppTheme.gold, size: 26),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pay with ChechePay',
                      style: AppStyles.baloo2(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.darkNavy,
                      ),
                    ),
                    Text(
                      'Mobile wallets and bank cards',
                      style: AppStyles.nunito(fontSize: 12, color: AppTheme.charcoal),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'You will open a secure ChechePay page to finish the payment in ETB. '
            'Your plan starts automatically as soon as the payment is confirmed.',
            style: AppStyles.nunito(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTheme.charcoal,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const AppIcon(AppIcons.shield_rounded, size: 16, color: AppTheme.mintGreen),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Card and wallet details are entered on ChechePay, never in this app.',
                  style: AppStyles.nunito(fontSize: 12, color: AppTheme.charcoal),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCouponField() {
    return TextFormField(
      controller: _couponController,
      decoration: InputDecoration(
        labelText: 'Promo code (optional)',
        labelStyle: AppStyles.nunito(fontSize: 13, color: AppTheme.charcoal),
        prefixIcon: const AppIcon(AppIcons.local_offer_rounded, color: AppTheme.sunnyYellow, size: 20),
        filled: true,
        fillColor: AppTheme.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppTheme.softGrey)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppTheme.softGrey)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      style: AppStyles.nunito(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.darkNavy),
    );
  }

  // ── Pay action ──────────────────────────────────────────────────
  Future<void> _pay(SubscriptionPlanModel plan) async {
    final authCubit = context.read<AuthCubit>();
    final authState = authCubit.state;
    if (authState is AuthGuest ||
        authState is AuthSessionExpired ||
        authState is AuthInitial ||
        authCubit.currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please sign in first to subscribe to a plan.'),
          backgroundColor: Colors.orange,
        ),
      );
      context.push(AppRoutes.login);
      return;
    }

    final verified = await ParentalGate.verify(context, title: 'Parent Verification');
    if (!verified || !mounted) return;

    final cubit = context.read<SubscriptionCubit>();
    final coupon = _couponController.text.trim();

    String gateway;
    switch (_methodIndex) {
      case 0:
        gateway = 'MANUAL';
        break;
      case 1:
        gateway = 'STRIPE';
        break;
      case 2:
        gateway = 'CHECHEPAY';
        break;
      default:
        gateway = 'MANUAL';
    }

    cubit.createSubscription(
      planId: plan.id,
      paymentGateway: gateway,
      couponCode: coupon.isNotEmpty ? coupon : null,
      channel: _methodIndex == 0 ? _manualChannel : null,
      accountName: _methodIndex == 0 && _accountNameController.text.trim().isNotEmpty
          ? _accountNameController.text.trim()
          : null,
      reference: _methodIndex == 0 && _referenceController.text.trim().isNotEmpty
          ? _referenceController.text.trim()
          : null,
    );
  }

  // ── State listener ──────────────────────────────────────────────
  void _onStateChanged(BuildContext context, SubscriptionState state) {
    if (state is PaymentInitiated) {
      if (state.gateway == 'CHECHEPAY') {
        final info = state.checkoutInfo ?? const <String, dynamic>{};
        // Open the pending screen first so the app is polling when the user
        // returns from the hosted checkout, then hand off to the browser.
        context.push(
          AppRoutes.paymentPending,
          extra: {
            'paymentId': state.paymentId,
            'txRef': info['txRef'],
            'amount': state.amount,
            'currency': state.currency,
            'expiresAt': info['expiresAt'],
          },
        );
        if (state.paymentUrl != null && state.paymentUrl!.isNotEmpty) {
          // In-app hosted checkout: no system browser required.
          context.push(AppRoutes.checkout, extra: state.paymentUrl);
        }
      } else if (state.needsWebRedirect) {
        _launchUrl(state.paymentUrl!);
      } else if (state.isManual) {
        _showManualSubmittedDialog();
      }
    } else if (state is SubscriptionError) {
      final msg = state.message.toLowerCase();
      if (msg.contains('expired') ||
          msg.contains('token') ||
          msg.contains('unauthorized') ||
          msg.contains('sign in')) {
        context.read<AuthCubit>().handleSessionExpired();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Your session has expired. Please sign in again.'),
            backgroundColor: Colors.red,
          ),
        );
        context.push(AppRoutes.login);
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(state.message), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _showManualSubmittedDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Payment Submitted', style: AppStyles.baloo2(fontSize: 20, fontWeight: FontWeight.w700)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(AppIcons.check_circle_rounded, size: 56, color: AppTheme.mintGreen),
            const SizedBox(height: 12),
            Text(
              'We received your payment reference. An admin will verify it shortly and activate your subscription.',
              textAlign: TextAlign.center,
              style: AppStyles.nunito(fontSize: 14, color: AppTheme.charcoal),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context); // back to paywall
            },
            child: Text('OK', style: AppStyles.nunito(fontWeight: FontWeight.w700, color: AppTheme.skyBlue)),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppStyles.nunito(fontSize: 13, color: AppTheme.charcoal)),
          Text(value, style: AppStyles.nunito(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.darkNavy)),
        ],
      ),
    );
  }
}

// ── Plan summary card ─────────────────────────────────────────────
class _PlanSummaryCard extends StatelessWidget {
  final SubscriptionPlanModel plan;
  const _PlanSummaryCard({required this.plan});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppTheme.deepNavy, AppTheme.deepNavy.withValues(alpha: 0.85)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppTheme.gold.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(14)),
            child: AppIcon(AppIcons.workspace_premium_rounded, size: 32, color: AppTheme.gold),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(plan.name, style: AppStyles.baloo2(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.white)),
                const SizedBox(height: 2),
                Text(
                  '${plan.durationMonths} month${plan.durationMonths > 1 ? 's' : ''}',
                  style: AppStyles.nunito(fontSize: 13, color: AppTheme.white.withValues(alpha: 0.7)),
                ),
              ],
            ),
          ),
          Text(
            formatMoney(plan.price, plan.currency),
            style: AppStyles.baloo2(fontSize: 22, fontWeight: FontWeight.w800, color: AppTheme.gold),
          ),
        ],
      ),
    );
  }
}

// ── Method selector (Manual / Stripe / ChechePay) ─────────────────
class _MethodSelector extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onTap;
  const _MethodSelector({required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _tab(0, 'Manual', AppIcons.receipt_long_rounded),
        const SizedBox(width: 6),
        _tab(1, 'Stripe', AppIcons.lock_rounded),
        const SizedBox(width: 6),
        _tab(2, 'ChechePay', AppIcons.account_balance_wallet_rounded),
      ],
    );
  }

  Widget _tab(int index, String label, IconData icon) {
    final isSelected = selected == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => onTap(index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.skyBlue.withValues(alpha: 0.1) : AppTheme.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? AppTheme.skyBlue : AppTheme.softGrey,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              AppIcon(icon, size: 20, color: isSelected ? AppTheme.skyBlue : AppTheme.charcoal),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: AppStyles.nunito(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isSelected ? AppTheme.skyBlue : AppTheme.charcoal,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
