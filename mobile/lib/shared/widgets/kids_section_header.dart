import 'package:flutter/material.dart';
import 'package:naik_mobile/core/theme/kids_brand.dart';
import 'package:naik_mobile/shared/styles.dart';

/// ─────────────────────────────────────────────────────────────
///  KidsSectionHeader — Figma brand spec section header
///
///  10px sunny dot + Baloo2 w700 20 navy + right "See all ›"
///  Nunito w800 14 sky.
/// ─────────────────────────────────────────────────────────────
class KidsSectionHeader extends StatelessWidget {
  const KidsSectionHeader({
    super.key,
    required this.title,
    this.seeAllLabel = 'See all ›',
    this.onSeeAll,
  });

  final String title;
  final String seeAllLabel;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: KidsBrand.screenPadding),
      child: Row(
        children: [
          // Sunny dot
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: KidsBrand.sunny,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          // Title
          Expanded(
            child: Text(
              title,
              style: AppStyles.baloo2(
                fontSize: KidsBrand.sectionTitle,
                fontWeight: FontWeight.w700,
                color: KidsBrand.navy,
              ),
            ),
          ),
          // See all
          if (onSeeAll != null)
            GestureDetector(
              onTap: onSeeAll,
              child: Text(
                seeAllLabel,
                style: AppStyles.nunito(
                  fontSize: KidsBrand.label,
                  fontWeight: FontWeight.w800,
                  color: KidsBrand.sky,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
