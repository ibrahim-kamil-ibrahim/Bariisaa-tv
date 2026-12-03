import 'package:naik_mobile/shared/icons/app_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:naik_mobile/shared/styles.dart';

import '../../../core/di/injection.dart';
import '../../../core/navigation/app_router.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../shared/animations/animated_widgets.dart';
import '../../../shared/widgets/calm_widgets.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../auth/presentation/auth_cubit.dart';
import '../data/parent_pin_repository.dart';
import '../domain/parent_identity_models.dart';
import 'parent_identity_cubit.dart';

/// Choose Email code, SMS code or National ID (Fayda) to verify a parent.
///
/// Any successful method returns the same short-lived verification token.
class ParentIdentityScreen extends StatefulWidget {
  const ParentIdentityScreen({super.key});

  @override
  State<ParentIdentityScreen> createState() => _ParentIdentityScreenState();
}

class _ParentIdentityScreenState extends State<ParentIdentityScreen> {
  final _codeController = TextEditingController();
  ParentPinStatus? _status;

  @override
  void initState() {
    super.initState();
    _codeController.addListener(() => setState(() {}));
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    try {
      final status = await getIt<ParentPinRepository>().status();
      if (mounted) setState(() => _status = status);
    } catch (_) {
      // The method chooser still works; the backend rejects unavailable
      // channels with a calm message.
    }
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ParentIdentityCubit(getIt<ParentPinRepository>()),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: BariisaaAppBar(
          calm: true,
          title: 'Verify identity',
          showMenu: false,
          showProfile: false,
          leading: KidsIconButton(
            tooltip: 'Back',
            onTap: () => context.pop(),
            child: const AppIcon(AppIcons.arrow_back_rounded,
              color: CalmTokens.ink,
            ),
          ),
        ),
        body: BlocConsumer<ParentIdentityCubit, ParentIdentityState>(
          listener: (context, state) {
            if (state.stage == ParentIdentityStage.success) {
              _codeController.clear();
            }
          },
          builder: (context, state) {
            return Column(
              children: [
                if (state.busy)
                  const LinearProgressIndicator(
                    minHeight: 2,
                    color: CalmTokens.sunshine,
                    backgroundColor: CalmTokens.line,
                  ),
                Expanded(child: _body(context, state)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _body(BuildContext context, ParentIdentityState state) {
    return switch (state.stage) {
      ParentIdentityStage.choose => _choose(context),
      ParentIdentityStage.codeSent => _code(context, state),
      ParentIdentityStage.success => _success(context, state),
      ParentIdentityStage.error => _error(context, state),
    };
  }

  Widget _choose(BuildContext context) {
    if (!_signedIn) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          const CalmPageHeader(
            title: 'Verify identity',
            subtitle: 'Sign in to a parent account first.',
            icon: AppIcons.lock_rounded,
          ),
          const SizedBox(height: CalmTokens.gapMd),
          CalmCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Parent verification needs an account',
                  style: AppStyles.baloo2(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: CalmTokens.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Guest mode can browse and listen, but a PIN or National ID can only be linked to a signed-in parent account.',
                  style: AppStyles.nunito(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: CalmTokens.inkMuted,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: CalmTokens.gapLg),
          AnimatedPrimaryButton(
            label: 'Sign in',
            icon: AppIcons.login_rounded,
            onPressed: () => context.push(AppRoutes.login),
          ),
        ],
      );
    }

    final emailConfigured = _status?.emailProviderAvailable ?? true;
    final emailContact = _status?.emailAvailable ?? true;
    final smsConfigured = _status?.smsProviderAvailable ?? true;
    final smsContact = _status?.smsAvailable ?? true;
    final emailReady = emailConfigured && emailContact;
    final smsReady = smsConfigured && smsContact;
    final nationalIdReady = _status?.nationalIdAvailable ?? true;
    final anyReady = emailReady || smsReady || nationalIdReady;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        const CalmPageHeader(
          title: 'Verify identity',
          subtitle: 'Choose one way to confirm you are the parent or guardian.',
          icon: AppIcons.verified_user_rounded,
        ),
        const SizedBox(height: CalmTokens.gapMd),
        _MethodTile(
          icon: AppIcons.mail_outline_rounded,
          title: 'Email code',
          subtitle: !emailConfigured
              ? 'Email codes are not available yet.'
              : !emailContact
                  ? 'Add and verify an email in Edit Profile first.'
                  : 'Send a 6-digit code to your verified email.',
          enabled: emailReady,
          onTap: () => context
              .read<ParentIdentityCubit>()
              .sendCode(CodeChannel.email),
        ),
        const SizedBox(height: CalmTokens.gap),
        _MethodTile(
          icon: AppIcons.sms_outlined,
          title: 'SMS code',
          subtitle: !smsConfigured
              ? 'SMS codes are not available yet.'
              : !smsContact
                  ? 'Add and verify a phone in Edit Profile first.'
                  : 'Send a 6-digit code to your verified phone.',
          enabled: smsReady,
          onTap: () =>
              context.read<ParentIdentityCubit>().sendCode(CodeChannel.sms),
        ),
        const SizedBox(height: CalmTokens.gap),
        _MethodTile(
          icon: AppIcons.badge_rounded,
          title: 'Verify with National ID',
          subtitle:
              'Use Fayda. Your ID number, photo and personal data are never stored.',
          onTap: _startNationalId,
        ),
        const SizedBox(height: CalmTokens.gapLg),
        Text(
          anyReady
              ? 'Any one method is enough. This check is only used for parent actions, never for children.'
              : 'No identity check is available yet. Please contact support to enable one.',
          textAlign: TextAlign.center,
          style: AppStyles.nunito(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: CalmTokens.inkMuted,
            height: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _code(BuildContext context, ParentIdentityState state) {
    final channelLabel =
        state.channel == CodeChannel.sms ? 'SMS' : 'email';
    final valid = _codeController.text.trim().length == 6;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        CalmPageHeader(
          title: 'Enter the code',
          subtitle: 'We sent a 6-digit code by $channelLabel to '
              '${state.sentTo ?? 'your verified contact'}.',
          icon: AppIcons.pin_rounded,
        ),
        const SizedBox(height: CalmTokens.gapMd),
        TextField(
          controller: _codeController,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6),
          ],
          style: AppStyles.nunito(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: 8,
            color: CalmTokens.ink,
          ),
          decoration: InputDecoration(
            hintText: '000000',
            counterText: '',
            filled: true,
            fillColor: CalmTokens.surfaceCard,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: CalmTokens.line),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: CalmTokens.line),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: CalmTokens.sky, width: 1.6),
            ),
          ),
        ),
        const SizedBox(height: CalmTokens.gapMd),
        AnimatedPrimaryButton(
          label: 'Verify',
          icon: AppIcons.check_rounded,
          isLoading: state.busy,
          onPressed: valid && !state.busy
              ? () => context
                  .read<ParentIdentityCubit>()
                  .verifyCode(_codeController.text.trim())
              : null,
        ),
        const SizedBox(height: CalmTokens.gap),
        TextButton(
          onPressed: state.busy
              ? null
              : () => context
                  .read<ParentIdentityCubit>()
                  .sendCode(state.channel ?? CodeChannel.email),
          child: Text(
            'Send a new code',
            style: AppStyles.nunito(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: CalmTokens.sky,
            ),
          ),
        ),
        TextButton(
          onPressed: state.busy
              ? null
              : () => context.read<ParentIdentityCubit>().backToChoose(),
          child: Text(
            'Use another method',
            style: AppStyles.nunito(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: CalmTokens.inkMuted,
            ),
          ),
        ),
      ],
    );
  }

  Widget _success(BuildContext context, ParentIdentityState state) {
    final verification = state.verification;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: CalmTokens.mint.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: const AppIcon(AppIcons.verified_rounded,
                size: 44,
                color: CalmTokens.mint,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Identity verified',
              textAlign: TextAlign.center,
              style: AppStyles.baloo2(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: CalmTokens.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              verification?.methodLabel ?? 'Parent identity confirmed',
              textAlign: TextAlign.center,
              style: AppStyles.nunito(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: CalmTokens.inkMuted,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Continue to set or change the parent PIN. This verification expires in 10 minutes.',
              textAlign: TextAlign.center,
              style: AppStyles.nunito(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: CalmTokens.inkFaint,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),
            AnimatedPrimaryButton(
              label: 'Continue',
              icon: AppIcons.arrow_forward_rounded,
              onPressed: verification == null
                  ? null
                  : () => context.pop(verification),
            ),
          ],
        ),
      ),
    );
  }

  Widget _error(BuildContext context, ParentIdentityState state) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: const BoxDecoration(
                color: CalmTokens.surfaceMuted,
                shape: BoxShape.circle,
              ),
              child: const AppIcon(AppIcons.wifi_off_rounded,
                size: 36,
                color: CalmTokens.inkMuted,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'We could not verify your identity',
              textAlign: TextAlign.center,
              style: AppStyles.baloo2(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: CalmTokens.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              state.error ??
                  "We couldn't verify your ID. Try again or use a code instead.",
              textAlign: TextAlign.center,
              style: AppStyles.nunito(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: CalmTokens.inkMuted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),
            AnimatedPrimaryButton(
              label: state.canFallback ? 'Use email or SMS' : 'Try again',
              icon: AppIcons.mail_outline_rounded,
              onPressed: () =>
                  context.read<ParentIdentityCubit>().backToChoose(),
            ),
            const SizedBox(height: 10),
            AnimatedSecondaryButton(
            height: 56,
              label: 'Cancel',
              textColor: CalmTokens.ink,
              borderColor: CalmTokens.line,
              onPressed: () => context.pop(),
            ),
          ],
        ),
      ),
    );
  }

  bool get _signedIn {
    try {
      return context.read<AuthCubit>().currentUser != null;
    } catch (_) {
      return false;
    }
  }

  Future<void> _startNationalId() async {
    if (context.read<ParentIdentityCubit>().state.busy) return;
    final accepted = await context.push<bool>(AppRoutes.nationalIdConsent);
    if (accepted != true || !mounted) return;

    final cubit = context.read<ParentIdentityCubit>();
    final start = await cubit.beginNationalId();
    if (start == null || !mounted) return;

    final callback = await context.push<NationalIdCallback>(
      AppRoutes.nationalIdBrowser,
      extra: start,
    );
    if (!mounted) return;

    if (callback == null) {
      cubit.showError(
        'Verification was cancelled. Try again or use a code instead.',
      );
      return;
    }

    if (!callback.isSuccess) {
      cubit.showError(
        callback.error == 'cancelled'
            ? 'Verification was cancelled. Try again or use a code instead.'
            : "We couldn't verify your ID. Try again or use a code instead.",
      );
      return;
    }

    await cubit.completeNationalId(
      code: callback.code!,
      oidcState: callback.state ?? start.state,
    );
  }
}

class _MethodTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool enabled;

  const _MethodTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: CalmCard(
        onTap: enabled ? onTap : null,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: CalmTokens.surfaceMuted,
                borderRadius: BorderRadius.circular(12),
              ),
              child: AppIcon(icon, size: 22, color: CalmTokens.inkMuted),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppStyles.baloo2(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: CalmTokens.ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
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
            const AppIcon(AppIcons.arrow_forward_ios_rounded,
              size: 14,
              color: CalmTokens.inkFaint,
            ),
          ],
        ),
      ),
    );
  }
}
