import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:naik_mobile/shared/styles.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../../shared/animations/animated_widgets.dart';
import '../../../core/navigation/app_router.dart';

class PaymentSuccessScreen extends StatelessWidget {
  final String? message;

  const PaymentSuccessScreen({super.key, this.message});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: const BariisaaAppBar(
        calm: true,
        title: 'Payment Successful',
        showMenu: false,
        showProfile: false,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const AnimatedSuccessCheck(size: 110),
              const SizedBox(height: 24),
              Text(
                message ?? 'Your subscription is now active.',
                style: AppStyles.nunito(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.darkNavy,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 36),
              BigTapButton(
                onPressed: () => context.go(AppRoutes.discovery),
                color: AppTheme.mintGreen,
                child: Text(
                  'Continue Reading',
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
      ),
    );
  }
}
