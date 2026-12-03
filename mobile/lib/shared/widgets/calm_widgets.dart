import 'package:flutter/material.dart';
import 'package:naik_mobile/shared/styles.dart';

import '../../core/theme/calm_tokens.dart';
import '../animations/animated_widgets.dart';
import 'package:naik_mobile/shared/icons/app_icons.dart';
import 'package:naik_mobile/shared/icons/kid_icons.dart';

/// ─────────────────────────────────────────────────────────────
///  Calm UI primitives for the Bariisaa TV pilot redesign.
/// ─────────────────────────────────────────────────────────────
class CalmCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color color;
  final double radius;

  const CalmCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(CalmTokens.gapMd),
    this.onTap,
    this.color = CalmTokens.surfaceCard,
    this.radius = CalmTokens.radiusCard,
  });

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: CalmTokens.line),
        boxShadow: CalmTokens.cardShadow,
      ),
      child: child,
    );
    if (onTap == null) return card;
    return AnimatedPressable(onTap: onTap, pressedScale: 0.98, child: card);
  }
}

/// Section title with an optional quiet "See all" action.
class CalmSectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Color accent;
  final EdgeInsetsGeometry padding;

  const CalmSectionHeader({
    super.key,
    required this.title,
    this.actionLabel = 'See all',
    this.onAction,
    this.accent = CalmTokens.sunshine,
    this.padding = const EdgeInsets.symmetric(
      horizontal: CalmTokens.screenPadding,
    ),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              style: AppStyles.baloo2(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: CalmTokens.ink,
              ),
            ),
          ),
          if (onAction != null)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onAction,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      actionLabel ?? 'See all',
                      style: AppStyles.nunito(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: CalmTokens.sky,
                      ),
                    ),
                    const SizedBox(width: 2),
                    const AppIcon(AppIcons.chevron_right_rounded,
                      size: 18,
                      color: CalmTokens.sky,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Small quiet status chip (one per card).
class CalmBadge extends StatelessWidget {
  final String label;
  final Color background;
  final Color foreground;
  final IconData? icon;

  const CalmBadge({
    super.key,
    required this.label,
    this.background = CalmTokens.surfaceMuted,
    this.foreground = CalmTokens.inkMuted,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            KidIcon(icon!, size: 12, color: foreground),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: AppStyles.nunito(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }
}

/// Calm page header used by detail/list screens.
class CalmPageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData icon;
  final Widget? trailing;

  const CalmPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.icon = AppIcons.auto_stories_rounded,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return CalmCard(
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: CalmTokens.sunshine.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(14),
            ),
            child: KidIcon(icon, color: CalmTokens.ink, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppStyles.baloo2(
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    color: CalmTokens.ink,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: AppStyles.nunito(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: CalmTokens.inkMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Yellow primary action in the calm language.
class CalmPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;

  const CalmPrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedPrimaryButton(
      label: label,
      onPressed: onPressed,
      icon: icon,
      isLoading: isLoading,
      backgroundColor: CalmTokens.sunshine,
      textColor: CalmTokens.ink,
      borderRadius: CalmTokens.radiusButton,
    );
  }
}
