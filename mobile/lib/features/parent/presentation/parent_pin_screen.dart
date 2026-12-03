import 'package:naik_mobile/shared/icons/app_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:naik_mobile/shared/styles.dart';

import '../../../core/di/injection.dart';
import '../../../core/navigation/app_router.dart';
import '../../../core/network/api_error.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../shared/animations/animated_widgets.dart';
import '../../../shared/widgets/calm_widgets.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../auth/presentation/auth_cubit.dart';
import '../data/parent_pin_repository.dart';
import '../domain/parent_identity_models.dart';

enum _PinStage { loading, intro, pin, done }

/// Parent PIN setup, change and recovery.
///
/// A PIN is always set/changed after a successful identity verification
/// (email code, SMS code or National ID/Fayda).
class ParentPinScreen extends StatefulWidget {
  const ParentPinScreen({super.key});

  @override
  State<ParentPinScreen> createState() => _ParentPinScreenState();
}

class _ParentPinScreenState extends State<ParentPinScreen> {
  final _pinController = TextEditingController();
  final _confirmController = TextEditingController();

  _PinStage _stage = _PinStage.loading;
  ParentPinStatus? _status;
  IdentityVerification? _verification;
  String? _error;
  String? _fieldError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _pinController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  bool get _signedIn {
    try {
      return context.read<AuthCubit>().currentUser != null;
    } catch (_) {
      return false;
    }
  }

  Future<void> _load() async {
    if (!_signedIn) {
      setState(() {
        _stage = _PinStage.intro;
        _error = 'Sign in to create a parent PIN.';
      });
      return;
    }

    setState(() {
      _stage = _PinStage.loading;
      _error = null;
    });
    try {
      final status = await getIt<ParentPinRepository>().status();
      if (!mounted) return;
      setState(() {
        _status = status;
        _stage = _PinStage.intro;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = mapApiError(error).message;
        _stage = _PinStage.intro;
      });
    }
  }

  Future<void> _beginPinFlow() async {
    final verification = await context.push<IdentityVerification>(
      AppRoutes.parentIdentity,
    );
    if (verification == null || !mounted) return;

    setState(() {
      _verification = verification;
      _stage = _PinStage.pin;
      _error = null;
      _fieldError = null;
      _pinController.clear();
      _confirmController.clear();
    });
  }

  Future<void> _savePin() async {
    final pin = _pinController.text.trim();
    final confirm = _confirmController.text.trim();

    if (pin.length < 4 || pin.length > 6) {
      setState(() => _fieldError = 'Use 4 to 6 digits.');
      return;
    }
    if (pin != confirm) {
      setState(() => _fieldError = 'The two PINs do not match.');
      return;
    }
    final verification = _verification;
    if (verification == null) {
      setState(() => _fieldError = 'Verify your identity again.');
      return;
    }

    setState(() {
      _saving = true;
      _fieldError = null;
    });

    try {
      final repo = getIt<ParentPinRepository>();
      if (_status?.pinSet == true) {
        await repo.resetPin(pin, verification.verificationToken);
      } else {
        await repo.setPin(pin, verification.verificationToken);
      }
      if (!mounted) return;
      setState(() {
        _saving = false;
        _stage = _PinStage.done;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _fieldError = mapApiError(error).message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: BariisaaAppBar(
        calm: true,
        title: 'Parent PIN',
        showMenu: false,
        showProfile: false,
        leading: KidsIconButton(
          tooltip: 'Back',
          onTap: () {
            if (_stage == _PinStage.pin) {
              setState(() => _stage = _PinStage.intro);
            } else {
              context.pop();
            }
          },
          child: const AppIcon(AppIcons.arrow_back_rounded,
            color: CalmTokens.ink,
          ),
        ),
      ),
      body: switch (_stage) {
        _PinStage.loading => const Center(
            child: CircularProgressIndicator(color: CalmTokens.sunshine),
          ),
        _PinStage.intro => _intro(context),
        _PinStage.pin => _pinEntry(context),
        _PinStage.done => _done(context),
      },
    );
  }

  Widget _intro(BuildContext context) {
    final pinSet = _status?.pinSet == true;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        const CalmPageHeader(
          title: 'Parent PIN',
          subtitle: 'A short code only a parent or guardian knows.',
          icon: AppIcons.lock_rounded,
        ),
        const SizedBox(height: CalmTokens.gapMd),
        CalmCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'How it works',
                style: AppStyles.baloo2(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: CalmTokens.ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Before setting or changing the PIN, we ask you to verify your identity once. Email, SMS or a National ID (Fayda) all work.',
                style: AppStyles.nunito(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: CalmTokens.inkMuted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              _StatusRow(
                icon: AppIcons.pin_rounded,
                label: 'PIN',
                value: pinSet ? 'Set' : 'Not set',
                positive: pinSet,
              ),
              const SizedBox(height: 8),
              _StatusRow(
                icon: AppIcons.badge_rounded,
                label: 'National ID',
                value: _status?.nationalIdLinked == true
                    ? 'Linked'
                    : 'Not linked',
                positive: _status?.nationalIdLinked == true,
              ),
            ],
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: CalmTokens.gap),
          _ErrorBanner(message: _error!),
        ],
        const SizedBox(height: CalmTokens.gapLg),
        if (!_signedIn) ...[
          AnimatedPrimaryButton(
            label: 'Sign in',
            icon: AppIcons.login_rounded,
            onPressed: () async {
              await context.push(AppRoutes.login);
              if (mounted) await _load();
            },
          ),
        ] else if (pinSet) ...[
          AnimatedPrimaryButton(
            label: 'Change PIN',
            icon: AppIcons.password_rounded,
            onPressed: _beginPinFlow,
          ),
          const SizedBox(height: CalmTokens.gap),
          AnimatedSecondaryButton(
            height: 56,
            label: 'Forgot PIN?',
            icon: AppIcons.help_outline_rounded,
            textColor: CalmTokens.ink,
            borderColor: CalmTokens.line,
            onPressed: _beginPinFlow,
          ),
        ] else
          AnimatedPrimaryButton(
            label: 'Create PIN',
            icon: AppIcons.add_rounded,
            onPressed: _beginPinFlow,
          ),
        const SizedBox(height: CalmTokens.gap),
        Text(
          'A PIN never replaces your account password. It only confirms a grown-up for parent actions.',
          textAlign: TextAlign.center,
          style: AppStyles.nunito(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: CalmTokens.inkFaint,
            height: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _pinEntry(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        const CalmPageHeader(
          title: 'Choose a PIN',
          subtitle: 'Use 4 to 6 digits. Only you should know it.',
          icon: AppIcons.pin_rounded,
        ),
        const SizedBox(height: CalmTokens.gapMd),
        _PinField(
          controller: _pinController,
          label: 'New PIN',
          onChanged: (_) => setState(() => _fieldError = null),
        ),
        const SizedBox(height: CalmTokens.gap),
        _PinField(
          controller: _confirmController,
          label: 'Confirm PIN',
          onChanged: (_) => setState(() => _fieldError = null),
        ),
        if (_fieldError != null) ...[
          const SizedBox(height: CalmTokens.gap),
          _ErrorBanner(message: _fieldError!),
        ],
        const SizedBox(height: CalmTokens.gapLg),
        AnimatedPrimaryButton(
          label: 'Save PIN',
          icon: AppIcons.check_rounded,
          isLoading: _saving,
          onPressed: _saving ? null : _savePin,
        ),
        const SizedBox(height: CalmTokens.gap),
        Text(
          'Verified with ${_verification?.methodLabel ?? 'identity check'}. This verification expires in 10 minutes.',
          textAlign: TextAlign.center,
          style: AppStyles.nunito(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: CalmTokens.inkFaint,
          ),
        ),
      ],
    );
  }

  Widget _done(BuildContext context) {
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
              child: const AppIcon(AppIcons.lock_rounded,
                size: 42,
                color: CalmTokens.mint,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Parent PIN saved',
              textAlign: TextAlign.center,
              style: AppStyles.baloo2(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: CalmTokens.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Use it the next time the app asks for a parent.',
              textAlign: TextAlign.center,
              style: AppStyles.nunito(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: CalmTokens.inkMuted,
              ),
            ),
            const SizedBox(height: 24),
            AnimatedPrimaryButton(
              label: 'Done',
              icon: AppIcons.arrow_forward_rounded,
              onPressed: () => context.pop(true),
            ),
          ],
        ),
      ),
    );
  }
}

class _PinField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final ValueChanged<String> onChanged;

  const _PinField({
    required this.controller,
    required this.label,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      obscureText: true,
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
        labelText: label,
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
    );
  }
}

class _StatusRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool positive;

  const _StatusRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.positive,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        AppIcon(icon, size: 18, color: CalmTokens.inkMuted),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: AppStyles.nunito(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: CalmTokens.inkMuted,
            ),
          ),
        ),
        Text(
          value,
          style: AppStyles.nunito(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: positive ? CalmTokens.mint : CalmTokens.inkMuted,
          ),
        ),
      ],
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;
  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: CalmTokens.coral.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: CalmTokens.coral.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppIcon(AppIcons.info_outline_rounded,
            size: 18,
            color: CalmTokens.coral,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: AppStyles.nunito(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: CalmTokens.ink,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
