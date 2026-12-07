import 'package:flutter/material.dart';
import 'package:naik_mobile/core/theme/kids_brand.dart';

/// ─────────────────────────────────────────────────────────────
///  KidsCard — Figma brand spec card
///
///  White fill, 1.5px line border, r24, padding 16 (24 on auth),
///  shadow Offset(0,4) blur 0 #E8EDF3.
/// ─────────────────────────────────────────────────────────────
class KidsCard extends StatelessWidget {
  const KidsCard({
    super.key,
    required this.child,
    this.padding,
    this.onTap,
    this.isAuth = false,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final bool isAuth;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: padding ?? (isAuth ? const EdgeInsets.all(24) : const EdgeInsets.all(16)),
        decoration: BoxDecoration(
          color: KidsBrand.white,
          borderRadius: BorderRadius.circular(KidsBrand.radiusCard),
          border: Border.all(
            color: KidsBrand.line,
            width: 1.5,
          ),
          boxShadow: KidsBrand.cardShadow(),
        ),
        child: child,
      ),
    );
  }
}
