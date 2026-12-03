import 'package:naik_mobile/shared/icons/app_icons.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:naik_mobile/shared/styles.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../../shared/animations/animated_widgets.dart';
import '../../../core/navigation/app_router.dart';

class PaymentFailureScreen extends StatelessWidget {
  final String? errorMessage;

  const PaymentFailureScreen({super.key, this.errorMessage});

  @override
  Widget build(BuildContext context) {
    final isAuthError = errorMessage != null &&
        (errorMessage!.toLowerCase().contains('token') ||
            errorMessage!.toLowerCase().contains('expired') ||
            errorMessage!.toLowerCase().contains('sign in') ||
            errorMessage!.toLowerCase().contains('unauthorized'));

    final displayMessage = isAuthError
        ? 'Your login session has expired. Please sign in to complete your payment.'
        : (errorMessage ?? 'Something went wrong. Please try again.');

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: const BariisaaAppBar(
        calm: true,
        title: 'Payment Failed',
        showMenu: false,
        showProfile: false,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedErrorShake(
                child: Container(
                  width: 110,
                  height: 110,
                  decoration: BoxDecoration(
                    color: AppTheme.playfulRed.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: AppIcon(isAuthError ? AppIcons.lock_rounded : AppIcons.error_outline_rounded,
                    size: 58,
                    color: AppTheme.playfulRed,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                displayMessage,
                style: AppStyles.nunito(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.darkNavy,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 36),
              if (isAuthError) ...[
                BigTapButton(
                  onPressed: () => context.go(AppRoutes.login),
                  color: AppTheme.skyBlue,
                  child: Text(
                    'Sign In',
                    style: AppStyles.nunito(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.white,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              BigTapButton(
                onPressed: () => isAuthError ? context.go(AppRoutes.login) : context.pop(),
                color: AppTheme.playfulRed,
                child: Text(
                  isAuthError ? 'Sign In & Retry' : 'Try Again',
                  style: AppStyles.nunito(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.white,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              BigTapButton(
                onPressed: () => context.go(AppRoutes.discovery),
                color: AppTheme.softGrey,
                child: Text(
                  'Go to Menu',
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
