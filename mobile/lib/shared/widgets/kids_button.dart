import 'package:flutter/material.dart';
import 'package:naik_mobile/core/theme/kids_brand.dart';
import 'package:naik_mobile/shared/animations/animated_widgets.dart';
import 'package:naik_mobile/shared/loading/app_loading.dart';
import 'package:naik_mobile/shared/styles.dart';

/// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
///  KidsButton â€” Figma brand spec buttons
///
///  primary : 56h, r20, sunny fill, deepNavy label, 3D bottom edge
///  secondary : 56h, r20, white fill, 2px sky border, skyLight shadow
/// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
class KidsButton extends StatelessWidget {
  const KidsButton._({
    super.key,
    required this.child,
    required this.variant,
    this.onPressed,
    this.isLoading = false,
    this.enabled = true,
    this.leadingIcon,
  });

  /// Primary CTA button
  factory KidsButton.primary({
    Key? key,
    required Widget child,
    VoidCallback? onPressed,
    bool isLoading = false,
    bool enabled = true,
    Widget? leadingIcon,
  }) {
    return KidsButton._(
      key: key,
      variant: KidsButtonVariant.primary,
      onPressed: isLoading ? null : onPressed,
      isLoading: isLoading,
      enabled: enabled,
      leadingIcon: leadingIcon,
      child: child,
    );
  }

  /// Secondary / outline button
  factory KidsButton.secondary({
    Key? key,
    required Widget child,
    VoidCallback? onPressed,
    bool isLoading = false,
    bool enabled = true,
    Widget? leadingIcon,
  }) {
    return KidsButton._(
      key: key,
      variant: KidsButtonVariant.secondary,
      onPressed: isLoading ? null : onPressed,
      isLoading: isLoading,
      enabled: enabled,
      leadingIcon: leadingIcon,
      child: child,
    );
  }

  final Widget child;
  final KidsButtonVariant variant;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool enabled;
  final Widget? leadingIcon;

  @override
  Widget build(BuildContext context) {
    return AnimatedPressable(
      onTap: enabled && !isLoading ? onPressed : null,
      pressedScale: 0.95,
      child: Container(
        height: KidsBrand.buttonHeight,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        decoration: BoxDecoration(
          color: variant == KidsButtonVariant.primary
              ? (enabled ? KidsBrand.sunny : KidsBrand.silver.withValues(alpha: 0.3))
              : KidsBrand.white,
          borderRadius: BorderRadius.circular(KidsBrand.radiusButton),
          border: variant == KidsButtonVariant.secondary
              ? Border.all(color: KidsBrand.sky, width: 2)
              : null,
          boxShadow: _buildShadow(),
        ),
        child: isLoading
            ? AppButtonLoader(
                size: 22,
                color: variant == KidsButtonVariant.primary
                    ? KidsBrand.deepNavy
                    : KidsBrand.sky,
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (leadingIcon != null) ...[
                    leadingIcon!,
                    const SizedBox(width: 10),
                  ],
                  DefaultTextStyle.merge(
                    style: AppStyles.baloo2(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: _labelColor,
                    ),
                    child: child,
                  ),
                ],
              ),
      ),
    );
  }

  Color get _labelColor {
    if (!enabled) return KidsBrand.silver;
    switch (variant) {
      case KidsButtonVariant.primary:
        return KidsBrand.deepNavy;
      case KidsButtonVariant.secondary:
        return KidsBrand.sky;
    }
  }

  List<BoxShadow> _buildShadow() {
    if (!enabled) return [];
    switch (variant) {
      case KidsButtonVariant.primary:
        return KidsBrand.button3DEdge();
      case KidsButtonVariant.secondary:
        return [
          BoxShadow(
            color: KidsBrand.skyLight,
            offset: const Offset(0, 4),
            blurRadius: 0,
          ),
        ];
    }
  }
}

enum KidsButtonVariant { primary, secondary }
