import 'package:naik_mobile/shared/icons/app_icons.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:naik_mobile/shared/styles.dart';

import '../../../core/theme/calm_tokens.dart';
import '../../../shared/animations/animated_widgets.dart';
import '../../../shared/widgets/calm_widgets.dart';
import '../../../shared/widgets/shared_widgets.dart';

/// Consent screen shown before leaving the app for Fayda.
///
/// The back arrow is always available; nothing is sent until the parent
/// explicitly continues.
class NationalIdConsentScreen extends StatefulWidget {
  const NationalIdConsentScreen({super.key});

  @override
  State<NationalIdConsentScreen> createState() =>
      _NationalIdConsentScreenState();
}

class _NationalIdConsentScreenState extends State<NationalIdConsentScreen> {
  bool _accepted = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: BariisaaAppBar(
        calm: true,
        title: 'National ID',
        showMenu: false,
        showProfile: false,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          const CalmPageHeader(
            title: 'Verify with National ID',
            subtitle: 'Use Fayda to confirm you are the parent or guardian.',
            icon: AppIcons.badge_rounded,
          ),
          const SizedBox(height: CalmTokens.gapMd),
          const _ConsentCard(
            icon: AppIcons.verified_user_rounded,
            title: 'What we check',
            body:
                'Fayda confirms your identity. You will sign in with your FIN/FAN and the one-time code Fayda sends to your registered phone.',
          ),
          const SizedBox(height: CalmTokens.gap),
          const _ConsentCard(
            icon: AppIcons.lock_person_rounded,
            title: 'Why we ask',
            body:
                'A parent or guardian must be an adult. This check protects the Parent PIN, plans and payment screens from children.',
          ),
          const SizedBox(height: CalmTokens.gap),
          const _ConsentCard(
            icon: AppIcons.shield_outlined,
            title: 'What we never store',
            body:
                'We do not keep your ID number, photo, name or address. Only a one-way hashed check is kept, so we can recognise the same verified parent next time.',
          ),
          const SizedBox(height: CalmTokens.gapLg),
          Semantics(
            checked: _accepted,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => setState(() => _accepted = !_accepted),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    SizedBox(
                      width: 32,
                      height: 32,
                      child: Checkbox(
                        value: _accepted,
                        onChanged: (value) =>
                            setState(() => _accepted = value ?? false),
                        activeColor: CalmTokens.sunshine,
                        checkColor: CalmTokens.ink,
                        side: const BorderSide(color: CalmTokens.lineStrong),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'I understand and agree to verify my identity with Fayda.',
                        style: AppStyles.nunito(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: CalmTokens.ink,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: CalmTokens.gapLg),
          AnimatedPrimaryButton(
            label: 'Continue to Fayda',
            icon: AppIcons.open_in_new_rounded,
            onPressed: _accepted ? () => context.pop(true) : null,
          ),
          const SizedBox(height: CalmTokens.gap),
          AnimatedSecondaryButton(
            height: 56,
            label: 'Use email or SMS instead',
            icon: AppIcons.mail_outline_rounded,
            textColor: CalmTokens.ink,
            borderColor: CalmTokens.line,
            onPressed: () => context.pop(false),
          ),
        ],
      ),
    );
  }
}

class _ConsentCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  const _ConsentCard({
    required this.icon,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return CalmCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: CalmTokens.surfaceMuted,
              borderRadius: BorderRadius.circular(12),
            ),
            child: AppIcon(icon, size: 20, color: CalmTokens.inkMuted),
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
                const SizedBox(height: 4),
                Text(
                  body,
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
        ],
      ),
    );
  }
}
