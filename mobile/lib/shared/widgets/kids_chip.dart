import 'package:flutter/material.dart';
import 'package:naik_mobile/core/theme/kids_brand.dart';
import 'package:naik_mobile/shared/styles.dart';
import 'package:naik_mobile/shared/icons/kid_icons.dart';

/// ─────────────────────────────────────────────────────────────
///  KidsChip — Figma brand spec status badge / chip
///
///  Pill radius 100, padding 10x4, brand color at 30% opacity fill,
///  emoji/KidIcon 12 + label Nunito w800 12 navy.
///
///  Variants: READ = sunny, LISTEN = red, PLAY = mint, STORY = purple
/// ─────────────────────────────────────────────────────────────
enum KidsChipVariant { read, listen, play, story }

class KidsChip extends StatelessWidget {
  const KidsChip({
    super.key,
    required this.label,
    this.variant = KidsChipVariant.read,
    this.icon,
    this.emoji,
    this.onTap,
  });

  final String label;
  final KidsChipVariant variant;
  final IconData? icon;
  final String? emoji;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final fillColor = _variantColor.withValues(alpha: 0.3);
    final textColor = _variantColor;

    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: fillColor,
        borderRadius: BorderRadius.circular(KidsBrand.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (emoji != null)
            Text(emoji!, style: const TextStyle(fontSize: 12)),
          if (icon != null)
            KidIcon(icon!, size: 12, color: textColor),
          if (emoji != null || icon != null)
            const SizedBox(width: 4),
          Text(
            label,
            style: AppStyles.nunito(
              fontSize: KidsBrand.chip,
              fontWeight: FontWeight.w800,
              color: textColor,
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return chip;
    return GestureDetector(onTap: onTap, child: chip);
  }

  Color get _variantColor {
    switch (variant) {
      case KidsChipVariant.read:
        return KidsBrand.sunny;
      case KidsChipVariant.listen:
        return KidsBrand.red;
      case KidsChipVariant.play:
        return KidsBrand.mint;
      case KidsChipVariant.story:
        return KidsBrand.purple;
    }
  }
}
