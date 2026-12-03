import 'package:naik_mobile/shared/icons/app_icons.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:naik_mobile/shared/styles.dart';

import '../../../core/di/injection.dart';
import '../../../core/navigation/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../../shared/animations/animated_widgets.dart';
import '../../profile/presentation/profile_cubit.dart';
import '../data/subscription_repository.dart';
import 'subscription_cubit.dart';

/// Kids-first "confirming payment" screen used after the ChechePay hosted
/// checkout opens. It polls the backend, which verifies the transaction
/// server-to-server — the browser redirect never activates anything itself.
class PaymentPendingScreen extends StatefulWidget {
  final String paymentId;
  final String? txRef;
  final double amount;
  final String currency;
  final DateTime? expiresAt;

  const PaymentPendingScreen({
    super.key,
    required this.paymentId,
    this.txRef,
    this.amount = 0,
    this.currency = 'ETB',
    this.expiresAt,
  });

  @override
  State<PaymentPendingScreen> createState() => _PaymentPendingScreenState();
}

class _PaymentPendingScreenState extends State<PaymentPendingScreen> {
  late final SubscriptionRepository _repository = getIt<SubscriptionRepository>();

  Timer? _timer;
  bool _checking = false;
  bool _slow = false;
  String? _checkoutUrl;
  String _message = 'Waiting for ChechePay to confirm your payment...';
  int _checks = 0;

  @override
  void initState() {
    super.initState();
    _check(silent: true);
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _check(silent: true));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _check({bool silent = false}) async {
    if (_checking || !mounted) return;
    setState(() => _checking = true);
    _checks++;

    try {
      final data = await _repository.getPaymentStatus(widget.paymentId);
      if (!mounted) return;

      final status = (data['status'] as String? ?? 'PENDING').toUpperCase();
      final checkoutUrl = data['checkoutUrl']?.toString();
      if (checkoutUrl != null && checkoutUrl.isNotEmpty) {
        _checkoutUrl = checkoutUrl;
      }
      switch (status) {
        case 'COMPLETED':
          _timer?.cancel();
          context.read<SubscriptionCubit>().checkStatus();
          // Keep Profile / Edit Profile in sync with the new plan.
          context.read<ProfileCubit>().refreshSubscription();
          context.go(AppRoutes.paymentSuccess);
          return;
        case 'FAILED':
          _timer?.cancel();
          context.go(
            AppRoutes.paymentFailure,
            extra: data['failureReason']?.toString() ??
                'The payment did not go through. You have not been charged.',
          );
          return;
        case 'EXPIRED':
          _timer?.cancel();
          context.go(
            AppRoutes.paymentFailure,
            extra: 'This checkout expired. Please start a new payment.',
          );
          return;
        case 'CANCELLED':
          _timer?.cancel();
          context.go(AppRoutes.paymentFailure, extra: 'The payment was cancelled.');
          return;
        default:
          setState(() {
            if (_checks >= 6) {
              _slow = true;
              _message =
                  'Still waiting for confirmation. If you finished paying, tap "Check again" in a moment.';
            } else {
              _message = 'Waiting for ChechePay to confirm your payment...';
            }
          });
      }
    } catch (_) {
      if (!mounted) return;
      if (!silent) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not check the payment yet. Please try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  void _openCheckout() {
    final url = _checkoutUrl;
    if (url == null || url.isEmpty) return;
    context.push(AppRoutes.checkout, extra: url);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: BariisaaAppBar(
        calm: true,
        title: 'Confirming Payment',
        showMenu: false,
        showProfile: false,
        leading: KidsIconButton(
          onTap: () => context.go(AppRoutes.plans),
          child: const AppIcon(AppIcons.close_rounded, color: AppTheme.darkNavy),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [AppTheme.sunnyYellow, AppTheme.skyBlue],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.skyBlue.withValues(alpha: 0.25),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Text('⏳', style: TextStyle(fontSize: 56)),
                  ),
                ),
                const SizedBox(height: 24),
                if (widget.amount > 0)
                  Text(
                    formatMoney(widget.amount, widget.currency),
                    style: AppStyles.baloo2(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.darkNavy,
                    ),
                  ),
                const SizedBox(height: 12),
                Text(
                  _message,
                  textAlign: TextAlign.center,
                  style: AppStyles.nunito(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.charcoal,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 20),
                if (!_checking) ...[
                  const AnimatedLoadingDots(
                    color: AppTheme.skyBlue,
                    label: 'Waiting for payment confirmation',
                  ),
                  const SizedBox(height: 12),
                ],
                if (_checking)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: SizedBox(
                      width: 26,
                      height: 26,
                      child: CircularProgressIndicator(strokeWidth: 3, color: AppTheme.skyBlue),
                    ),
                  ),
                if (widget.txRef != null && widget.txRef!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppTheme.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.softGrey),
                    ),
                    child: Text(
                      'Ref: ${widget.txRef}',
                      style: AppStyles.nunito(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.charcoal,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                if (_checkoutUrl != null && _checkoutUrl!.isNotEmpty) ...[
                  BigTapButton(
                    onPressed: _openCheckout,
                    color: AppTheme.gold,
                    child: Text(
                      'Open ChechePay checkout',
                      style: AppStyles.nunito(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.deepNavy,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Finish the payment in the browser, then come back to this screen.',
                    textAlign: TextAlign.center,
                    style: AppStyles.nunito(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.charcoal,
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                BigTapButton(
                  onPressed: _checking ? null : () => _check(),
                  color: AppTheme.skyBlue,
                  child: Text(
                    'Check again',
                    style: AppStyles.nunito(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.white,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                TextButton(
                  onPressed: () => context.go(AppRoutes.plans),
                  child: Text(
                    'Back to plans',
                    style: AppStyles.nunito(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.charcoal,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _slow
                      ? 'Payments can take a minute on mobile money. Your subscription activates automatically.'
                      : 'Keep this screen open. Payment confirmation is automatic.',
                  textAlign: TextAlign.center,
                  style: AppStyles.nunito(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.charcoal.withValues(alpha: 0.8),
                  ),
                ),
                if (widget.expiresAt != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    'This checkout expires at ${_formatTime(widget.expiresAt!)}',
                    textAlign: TextAlign.center,
                    style: AppStyles.nunito(fontSize: 12, color: AppTheme.charcoal),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatTime(DateTime value) {
    final local = value.toLocal();
    final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    final period = local.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }
}
