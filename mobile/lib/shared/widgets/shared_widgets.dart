import 'package:naik_mobile/shared/icons/kid_icons.dart';
import 'package:naik_mobile/shared/icons/app_icons.dart';
import 'package:naik_mobile/shared/icons/nav_3d_icons.dart';
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:naik_mobile/shared/styles.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/constants/app_constants.dart';
import '../../core/di/injection.dart';
import '../../core/navigation/app_router.dart';
import '../../core/storage/secure_storage.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/calm_tokens.dart';
import '../../core/theme/kids_brand.dart';
import '../../core/theme/kids_design_tokens.dart';
import 'kids_button.dart';
import 'kids_card.dart';
import '../animations/kids_motion.dart';
import '../animations/animated_widgets.dart';
import '../../features/auth/presentation/auth_cubit.dart';
import '../../features/parent/data/parent_pin_repository.dart';
import '../../features/profile/domain/profile_state.dart';
import '../../features/profile/presentation/profile_cubit.dart';
import '../../features/audio_player/presentation/audio_player_cubit.dart';
import '../../features/audio_player/domain/audio_player_state.dart';
import '../../features/music/presentation/music_player_cubit.dart';
import '../../features/music/presentation/music_player_state.dart';

// ═══════════════════════════════════════════════════════════════
//  EXISTING SHIMMER WIDGETS (kept for loading states)
// ═══════════════════════════════════════════════════════════════

class _FallbackTicker implements TickerProvider {
  @override
  Ticker createTicker(TickerCallback onTick) => Ticker(onTick);
}

class ShimmerTickerHolder extends StatefulWidget {
  const ShimmerTickerHolder({super.key});

  @override
  State<ShimmerTickerHolder> createState() => ShimmerTickerHolderState();
}

class ShimmerTickerHolderState extends State<ShimmerTickerHolder>
    with TickerProviderStateMixin {
  static TickerProvider? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = this;
  }

  @override
  void dispose() {
    if (identical(_ticker, this)) _ticker = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class ShimmerLoading extends StatefulWidget {
  final double width;
  final double height;
  final double borderRadius;
  const ShimmerLoading({
    super.key,
    this.width = double.infinity,
    this.height = 100,
    this.borderRadius = 8,
  });
  @override
  State<ShimmerLoading> createState() => _ShimmerLoadingState();
}

class _ShimmerLoadingState extends State<ShimmerLoading> {
  static AnimationController? _sharedController;
  AnimationController? _localController;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    final ticker = ShimmerTickerHolderState._ticker;
    if (ticker != null) {
      _sharedController ??= AnimationController(
        vsync: ticker,
        duration: const Duration(milliseconds: 1500),
      )..repeat();
      _animation = Tween<double>(begin: -1.0, end: 2.0).animate(
        CurvedAnimation(
          parent: _sharedController!,
          curve: Curves.easeInOutSine,
        ),
      );
    } else {
      _localController = AnimationController(
        vsync: _FallbackTicker(),
        duration: const Duration(milliseconds: 1500),
      )..repeat();
      _animation = Tween<double>(begin: -1.0, end: 2.0).animate(
        CurvedAnimation(parent: _localController!, curve: Curves.easeInOutSine),
      );
    }
  }

  @override
  void dispose() {
    _localController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) => Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              AppTheme.skyBlue.withValues(alpha: 0.18),
              AppTheme.white,
              AppTheme.skyBlue.withValues(alpha: 0.18),
            ],
            stops: [0.0, _animation.value.clamp(0.0, 1.0), 1.0],
          ),
        ),
      ),
    );
  }
}

class ShimmerBookCard extends StatelessWidget {
  const ShimmerBookCard({super.key});
  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 150,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ShimmerLoading(width: 150, height: 200, borderRadius: 20),
          SizedBox(height: 10),
          ShimmerLoading(width: 130, height: 18, borderRadius: 6),
          SizedBox(height: 6),
          ShimmerLoading(width: 90, height: 16, borderRadius: 6),
        ],
      ),
    );
  }
}

class ShimmerListTile extends StatelessWidget {
  const ShimmerListTile({super.key});
  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          ShimmerLoading(width: 64, height: 64, borderRadius: 16),
          SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShimmerLoading(
                  width: double.infinity,
                  height: 20,
                  borderRadius: 6,
                ),
                SizedBox(height: 8),
                ShimmerLoading(width: 150, height: 16, borderRadius: 6),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  KIDS WIDGETS
// ═══════════════════════════════════════════════════════════════

// ── MASCOT ─────────────────────────────────────────────────────
class MascotBubble extends StatelessWidget {
  final String emoji;
  final double size;
  final String? label;
  final Color? backgroundColor;

  const MascotBubble({
    super.key,
    this.emoji = '🦉',
    this.size = 80,
    this.label,
    this.backgroundColor,
  });

  // Pre-set mascots for common states
  static const cheering = MascotBubble(
    emoji: '🎉',
    size: 100,
    label: 'Great job!',
  );
  static const waving = MascotBubble(emoji: '👋', size: 80, label: 'Hi there!');
  static const thinking = MascotBubble(emoji: '🤔', size: 80, label: 'Hmm...');
  static const sleeping = MascotBubble(emoji: '😴', size: 60);
  static const listening = MascotBubble(
    emoji: '🎧',
    size: 80,
    label: 'Listening...',
  );
  static const reading = MascotBubble(
    emoji: '📖',
    size: 80,
    label: 'Reading time!',
  );
  static const oops = MascotBubble(emoji: '😅', size: 90, label: 'Oops!');
  static const empty = MascotBubble(
    emoji: '📭',
    size: 90,
    label: 'Nothing here yet!',
  );
  static const loading = MascotBubble(emoji: '⏳', size: 60);

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size * 1.2,
          height: size * 1.2,
          decoration: BoxDecoration(
            color:
                backgroundColor ?? AppTheme.sunnyYellow.withValues(alpha: 0.2),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppTheme.sunnyYellow.withValues(alpha: 0.25),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Center(
            child: Text(emoji, style: TextStyle(fontSize: size * 0.7)),
          ),
        ),
        if (label != null) ...[
          const SizedBox(height: 12),
          Text(
            label!,
            style: AppStyles.nunito(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppTheme.darkNavy,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }
}

// ── CLAY AVATAR ────────────────────────────────────────────────
/// Clay-style mascot avatar. Resolution order:
///   1. Admin-uploaded avatar (`imageUrl` from ScreenTheme) — the admin
///      can change it from Screen Appearance without a new app release.
///   2. Bundled clay asset (`assets/images/mascot_avatar.png`).
///   3. Emoji mascot bubble (always available).
class ClayAvatar extends StatelessWidget {
  final double size;
  final String fallbackEmoji;
  final Color? backgroundColor;
  final String? imageUrl;

  const ClayAvatar({
    super.key,
    this.size = 140,
    this.fallbackEmoji = '🦉',
    this.backgroundColor,
    this.imageUrl,
  });

  @override
  Widget build(BuildContext context) {
    if (imageUrl != null && imageUrl!.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: AppConstants.resolveUrl(imageUrl!),
        width: size,
        height: size,
        fit: BoxFit.contain,
        memCacheWidth: size.toInt(),
        memCacheHeight: size.toInt(),
        maxWidthDiskCache: (size * 1.5).toInt(),
        fadeInDuration: Duration.zero,
        fadeOutDuration: Duration.zero,
        placeholder: (context, url) => _bundledAvatar(),
        errorWidget: (context, url, error) => _bundledAvatar(),
      );
    }
    return _bundledAvatar();
  }

  Widget _bundledAvatar() {
    return Image.asset(
      'assets/images/mascot_avatar.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) => MascotBubble(
        emoji: fallbackEmoji,
        size: size * 0.75,
        backgroundColor: backgroundColor,
      ),
    );
  }
}

// ── ANIMATED LOGO (Flutter-native, no video dependency) ────────
/// Lightweight logo widget with a gentle scale+opacity pulse.
/// Replaces the previous VideoPlayerController-backed implementation
/// that caused repeated ExoPlayer failures and 540-frame startup jank.
class AnimatedLogo extends StatefulWidget {
  final double size;

  /// When true the pulse animation repeats indefinitely.
  final bool loop;
  final bool showFallback;

  const AnimatedLogo({
    super.key,
    this.size = 100,
    this.loop = false,
    this.showFallback = true,
  });

  @override
  State<AnimatedLogo> createState() => _AnimatedLogoState();
}

class _AnimatedLogoState extends State<AnimatedLogo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );

    _scale = Tween<double>(
      begin: 1.0,
      end: 1.08,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
    _opacity = Tween<double>(
      begin: 0.85,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

    if (widget.loop) {
      _controller.repeat(reverse: true);
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => Transform.scale(
        scale: _scale.value,
        child: Opacity(opacity: _opacity.value, child: child),
      ),
      child: Image.asset(
        'assets/images/logo.png',
        width: widget.size,
        height: widget.size,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => Text(
          'B',
          style: TextStyle(
            fontSize: widget.size * 0.5,
            fontWeight: FontWeight.w700,
            color: AppTheme.gold,
          ),
        ),
      ),
    );
  }
}

// ── BIG TAP BUTTON ─────────────────────────────────────────────
class BigTapButton extends StatefulWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final Color color;
  final double height;
  final double borderRadius;
  final EdgeInsets padding;

  const BigTapButton({
    super.key,
    required this.child,
    this.onPressed,
    this.color = AppTheme.skyBlue,
    this.height = 64,
    this.borderRadius = 22,
    this.padding = const EdgeInsets.symmetric(horizontal: 32, vertical: 18),
  });

  @override
  State<BigTapButton> createState() => _BigTapButtonState();
}

class _BigTapButtonState extends State<BigTapButton> {
  @override
  Widget build(BuildContext context) {
    return AnimatedPressable(
      onTap: widget.onPressed,
      pressedScale: 0.94,
      child: Container(
        height: widget.height,
        padding: widget.padding,
        decoration: AppTheme.funButtonDecoration(
          widget.onPressed != null ? widget.color : AppTheme.softGrey,
        ),
        child: FittedBox(fit: BoxFit.scaleDown, child: widget.child),
      ),
    );
  }
}

// ── BOOK CARD (Kids version) ───────────────────────────────────
class _CoverPlaceholder extends StatelessWidget {
  final bool isAudio;
  const _CoverPlaceholder({required this.isAudio});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: CalmTokens.surfaceMuted,
      child: Center(
        child: KidIcon(isAudio ? KidIcons.headphones_rounded : KidIcons.auto_stories_rounded,
          size: 40,
          color: CalmTokens.inkFaint,
        ),
      ),
    );
  }
}

class KidsBookCard extends StatelessWidget {
  final String title;
  final String? coverUrl;
  final String? authorName;
  final double? rating;
  final double? progress;
  final VoidCallback onTap;
  final bool isAudio;
  final bool isDownloaded;

  const KidsBookCard({
    super.key,
    required this.title,
    this.coverUrl,
    this.authorName,
    this.rating,
    this.progress,
    required this.onTap,
    this.isAudio = false,
    this.isDownloaded = false,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedPressable(
      onTap: onTap,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.hasBoundedWidth ? constraints.maxWidth : 150.0;
          return SizedBox(
            width: w,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 4,
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: CalmTokens.cardShadow,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (coverUrl != null && coverUrl!.trim().isNotEmpty)
                            CachedNetworkImage(
                              imageUrl: AppConstants.resolveUrl(coverUrl!),
                              fit: BoxFit.cover,
                              alignment: Alignment.topCenter,
                              memCacheWidth: w.toInt(),
                              memCacheHeight: (w * 1.5).toInt(),
                              maxWidthDiskCache: (w * 2).toInt(),
                              fadeInDuration: Duration.zero,
                              fadeOutDuration: Duration.zero,
                              placeholder: (_, _) =>
                                  _CoverPlaceholder(isAudio: isAudio),
                              errorWidget: (_, _, _) =>
                                  _CoverPlaceholder(isAudio: isAudio),
                            )
                          else
                            _CoverPlaceholder(isAudio: isAudio),
                          if (isAudio)
                            Positioned(
                              top: 8,
                              right: 8,
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: AppTheme.sunnyYellow,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black26,
                                      blurRadius: 4,
                                    ),
                                  ],
                                ),
                                child: const KidIcon(KidIcons.headphones,
                                  size: 20,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ),
                          if (isDownloaded)
                            Positioned(
                              top: 8,
                              left: 8,
                              child: Container(
                                padding: const EdgeInsets.all(5),
                                decoration: BoxDecoration(
                                  color: AppTheme.mintGreen,
                                  shape: BoxShape.circle,
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Colors.black26,
                                      blurRadius: 4,
                                      offset: Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: const KidIcon(KidIcons.download_done_rounded,
                                  size: 16,
                                  color: AppTheme.white,
                                ),
                              ),
                            ),
                          if (progress != null && progress! > 0)
                            Positioned(
                              bottom: 0,
                              left: 0,
                              right: 0,
                              child: Container(
                                height: 4,
                                decoration: BoxDecoration(
                                  color: AppTheme.softGrey.withValues(
                                    alpha: 0.3,
                                  ),
                                  borderRadius: const BorderRadius.vertical(
                                    bottom: Radius.circular(20),
                                  ),
                                ),
                                child: FractionallySizedBox(
                                  alignment: Alignment.centerLeft,
                                  widthFactor: progress!.clamp(0.0, 1.0),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: AppTheme.mintGreen,
                                      borderRadius: const BorderRadius.vertical(
                                        bottom: Radius.circular(20),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          style: AppStyles.nunito(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textSecondary,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (authorName != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            authorName!,
                            style: AppStyles.nunito(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textMuted,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                        if (rating != null && rating! > 0) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const KidIcon(KidIcons.star_rounded,
                                size: 14,
                                color: CalmTokens.sunshine,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                rating!.toStringAsFixed(1),
                                style: AppStyles.nunito(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: CalmTokens.inkMuted,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ── BOOK LIST TILE (single-column list row) ────────────────────
class BookListTile extends StatelessWidget {
  final String title;
  final String? coverUrl;
  final String? authorName;
  final double? rating;
  final bool isAudio;
  final VoidCallback onTap;

  const BookListTile({
    super.key,
    required this.title,
    this.coverUrl,
    this.authorName,
    this.rating,
    this.isAudio = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: AppTheme.cardDecoration(),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                width: 64,
                height: 84,
                child: CachedNetworkImage(
                  imageUrl: coverUrl != null ? AppConstants.resolveUrl(coverUrl!) : '',
                  fit: BoxFit.cover,
                  memCacheWidth: 64,
                  memCacheHeight: 84,
                  maxWidthDiskCache: 96,
                  fadeInDuration: Duration.zero,
                  fadeOutDuration: Duration.zero,
                  placeholder: (context, url) => Container(
                    color: AppTheme.textMuted,
                    child: const KidIcon(KidIcons.auto_stories,
                      size: 32,
                      color: AppTheme.white,
                    ),
                  ),
                  errorWidget: (context, url, error) => Container(
                    color: AppTheme.textMuted,
                    child: const KidIcon(KidIcons.auto_stories,
                      size: 32,
                      color: AppTheme.white,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    style: AppStyles.baloo2(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textSecondary,
                      height: 1.15,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (authorName != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      authorName!,
                      style: AppStyles.nunito(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textMuted,
                        height: 1.15,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      if (rating != null) ...[
                        ...List.generate(
                          5,
                          (i) => KidIcon(i < rating!.round()
                                ? KidIcons.star_rounded
                                : KidIcons.star_outline,
                            size: 14,
                            color: AppTheme.sunnyYellow,
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      if (isAudio)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.sunnyYellow,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const KidIcon(KidIcons.headphones,
                                size: 12,
                                color: AppTheme.textSecondary,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                'Audio',
                                style: AppStyles.nunito(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const KidIcon(KidIcons.chevron_right_rounded, color: AppTheme.softGrey),
          ],
        ),
      ),
    );
  }
}

// ── CATEGORY BLOB ──────────────────────────────────────────────
class CategoryBlob extends StatelessWidget {
  final IconData? icon;
  final String? emoji;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const CategoryBlob({
    super.key,
    this.icon,
    this.emoji,
    required this.label,
    this.color = AppTheme.skyBlue,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: AppTheme.blobDecoration(color),
            child: Center(
              child: emoji != null
                  ? Text(emoji!, style: const TextStyle(fontSize: 32))
                  : KidIcon(icon!, size: 34, color: AppTheme.white),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: AppStyles.nunito(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppTheme.textSecondary,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

// ── FUN SECTION HEADER ─────────────────────────────────────────
class FunSectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback? onSeeAll;
  final Color iconColor;

  const FunSectionHeader({
    super.key,
    required this.icon,
    required this.title,
    this.onSeeAll,
    this.iconColor = AppTheme.skyBlue,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: KidIcon(icon, size: 22, color: iconColor),
          ),
          const SizedBox(width: 12),
          Text(
            title,
            style: AppStyles.baloo2(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppTheme.textSecondary,
            ),
          ),
          const Spacer(),
          if (onSeeAll != null)
            GestureDetector(
              onTap: onSeeAll,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.skyBlue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'All',
                      style: AppStyles.nunito(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.skyBlue,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const KidIcon(KidIcons.arrow_forward_ios,
                      size: 12,
                      color: AppTheme.skyBlue,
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

// ── FUN EMPTY STATE ────────────────────────────────────────────
class FunEmptyState extends StatelessWidget {
  final String emoji;
  final IconData? icon;
  final String title;
  final String? subtitle;
  final Widget? action;

  const FunEmptyState({
    super.key,
    this.emoji = '📭',
    this.icon,
    required this.title,
    this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: CalmTokens.surfaceMuted,
                shape: BoxShape.circle,
              ),
              child: icon != null
                  ? KidIcon(icon!, size: 36, color: CalmTokens.inkMuted)
                  : Text(emoji, style: const TextStyle(fontSize: 38)),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              style: AppStyles.baloo2(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: CalmTokens.ink,
              ),
              textAlign: TextAlign.center,
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(
                subtitle!,
                style: AppStyles.nunito(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: CalmTokens.inkMuted,
                  height: 1.35,
                ),
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            if (action != null) ...[const SizedBox(height: 24), action!],
          ],
        ),
      ),
    );
  }
}

// ── FUN ERROR STATE ────────────────────────────────────────────
class FunErrorState extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const FunErrorState({
    super.key,
    required this.message,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: CalmTokens.surfaceMuted,
                shape: BoxShape.circle,
              ),
              child: const KidIcon(KidIcons.wifi_off_rounded,
                size: 36,
                color: CalmTokens.inkMuted,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Something went wrong',
              style: AppStyles.baloo2(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: CalmTokens.ink,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: AppStyles.nunito(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: CalmTokens.inkMuted,
                height: 1.35,
              ),
              textAlign: TextAlign.center,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 20),
            if (onRetry != null)
              AnimatedPrimaryButton(
                label: 'Try again',
                icon: KidIcons.refresh_rounded,
                height: 52,
                onPressed: onRetry,
              ),
          ],
        ),
      ),
    );
  }
}

// ── LOADING MASCOT ─────────────────────────────────────────────
class LoadingMascot extends StatefulWidget {
  final String emoji;
  final String? message;
  const LoadingMascot({super.key, this.emoji = '⏳', this.message});
  @override
  State<LoadingMascot> createState() => _LoadingMascotState();
}

class _LoadingMascotState extends State<LoadingMascot>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _bounce;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);
    _bounce = Tween<double>(
      begin: 0,
      end: -12,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _bounce,
            builder: (context, child) => Transform.translate(
              offset: Offset(0, _bounce.value),
              child: Text(widget.emoji, style: const TextStyle(fontSize: 64)),
            ),
          ),
          if (widget.message != null) ...[
            const SizedBox(height: 16),
            Text(
              widget.message!,
              style: AppStyles.nunito(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppTheme.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ── PROGRESS BADGE ─────────────────────────────────────────────
class ProgressBadge extends StatelessWidget {
  final double progress;
  final double size;

  const ProgressBadge({super.key, required this.progress, this.size = 56});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              strokeWidth: 5,
              backgroundColor: AppTheme.softGrey,
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppTheme.successGreen,
              ),
            ),
          ),
          Text(
            progress >= 1.0 ? '⭐' : '${(progress * 100).toInt()}%',
            style: AppStyles.nunito(
              fontSize: progress >= 1.0 ? size * 0.5 : size * 0.3,
              fontWeight: FontWeight.w800,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

// ── SHELF ROW (horizontal scrollable shelf) ────────────────────
class ShelfRow extends StatelessWidget {
  final List<Widget> children;
  final double itemWidth;
  final double itemHeight;

  const ShelfRow({
    super.key,
    required this.children,
    this.itemWidth = 150,
    this.itemHeight = 260,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: itemHeight,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: children.length,
        itemBuilder: (context, index) => Padding(
          padding: const EdgeInsets.only(right: 14),
          child: children[index],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  BACKWARD-COMPATIBLE ALIASES (old widget names → new)
// ═══════════════════════════════════════════════════════════════

class BookCard extends KidsBookCard {
  const BookCard({
    super.key,
    required super.title,
    super.coverUrl,
    super.authorName,
    super.rating,
    required super.onTap,
  });
}

class SectionHeader extends StatelessWidget {
  final String title;
  final VoidCallback? onSeeAll;
  const SectionHeader({super.key, required this.title, this.onSeeAll});
  @override
  Widget build(BuildContext context) {
    return FunSectionHeader(
      icon: KidIcons.auto_stories,
      title: title,
      onSeeAll: onSeeAll,
      iconColor: AppTheme.skyBlue,
    );
  }
}

class EmptyStateWidget extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;
  const EmptyStateWidget({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return FunEmptyState(
      icon: icon,
      title: title,
      subtitle: subtitle,
      action: action,
    );
  }
}

class ErrorStateWidget extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const ErrorStateWidget({
    super.key,
    required this.message,
    required this.onRetry,
  });
  @override
  Widget build(BuildContext context) =>
      FunErrorState(message: message, onRetry: onRetry);
}

// ── MINI PLAYER ────────────────────────────────────────────────
class KidsMiniPlayer extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? coverUrl;
  final bool isPlaying;
  final Duration position;
  final Duration duration;
  final VoidCallback onTap;
  final VoidCallback onPlayPause;
  final VoidCallback? onNext;
  final VoidCallback? onClose;

  const KidsMiniPlayer({
    super.key,
    required this.title,
    this.subtitle,
    this.coverUrl,
    required this.isPlaying,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    required this.onTap,
    required this.onPlayPause,
    this.onNext,
    this.onClose,
  });

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes;
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final progress = (duration.inMilliseconds > 0)
        ? (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.white,
          boxShadow: [
            BoxShadow(
              color: AppTheme.textShadow,
              blurRadius: 12,
              offset: const Offset(0, -4),
            ),
          ],
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Top Progress Bar
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 3.5,
                backgroundColor: AppTheme.sunnyYellow.withValues(alpha: 0.25),
                valueColor:
                    const AlwaysStoppedAnimation<Color>(AppTheme.skyBlue),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    // Artwork / thumbnail
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.12),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: CachedNetworkImage(
                          imageUrl: coverUrl != null
                              ? AppConstants.resolveUrl(coverUrl!)
                              : '',
                          fit: BoxFit.cover,
                          memCacheWidth: 96,
                          memCacheHeight: 96,
                          fadeInDuration: Duration.zero,
                          fadeOutDuration: Duration.zero,
                          placeholder: (_, _) => Container(
                            color: AppTheme.sunnyYellow.withValues(alpha: 0.3),
                          ),
                          errorWidget: (_, _, _) => Container(
                            color: AppTheme.sunnyYellow.withValues(alpha: 0.3),
                            child: const KidIcon(KidIcons.music_note_rounded,
                              size: 26,
                              color: AppTheme.darkNavy,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Title, artist, and playback time
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            title,
                            style: AppStyles.baloo2(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.darkNavy,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              if (subtitle != null && subtitle!.isNotEmpty) ...[
                                Flexible(
                                  child: Text(
                                    subtitle!,
                                    style: AppStyles.nunito(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.charcoal,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  width: 3,
                                  height: 3,
                                  decoration: const BoxDecoration(
                                    color: AppTheme.silver,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                              ],
                              // Real-time music position / duration badge
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color:
                                      AppTheme.skyBlue.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  duration.inSeconds > 0
                                      ? '${_formatDuration(position)} / ${_formatDuration(duration)}'
                                      : _formatDuration(position),
                                  style: AppStyles.nunito(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.skyBlue,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    // Next track button (if playlist has tracks)
                    if (onNext != null)
                      GestureDetector(
                        onTap: onNext,
                        child: Container(
                          width: 36,
                          height: 36,
                          margin: const EdgeInsets.only(right: 6),
                          decoration: BoxDecoration(
                            color: AppTheme.darkNavy.withValues(alpha: 0.06),
                            shape: BoxShape.circle,
                          ),
                          child: const KidIcon(KidIcons.skip_next_rounded,
                            size: 22,
                            color: AppTheme.darkNavy,
                          ),
                        ),
                      ),
                    // Play / Pause button
                    GestureDetector(
                      onTap: onPlayPause,
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppTheme.sunnyYellow,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.textShadow,
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: KidIcon(isPlaying
                              ? KidIcons.pause_rounded
                              : KidIcons.play_arrow_rounded,
                          size: 28,
                          color: AppTheme.deepNavy,
                        ),
                      ),
                    ),
                    // Close / Stop button
                    if (onClose != null)
                      GestureDetector(
                        onTap: onClose,
                        child: Container(
                          width: 32,
                          height: 32,
                          margin: const EdgeInsets.only(left: 4),
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                          ),
                          child: const KidIcon(KidIcons.close_rounded,
                            size: 18,
                            color: AppTheme.silver,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── KIDS ICON BUTTON (56dp target · press-bounce · tap glow) ────
/// A kid-friendly tappable icon: guaranteed 56dp hit area, a bouncy
/// press scale, and a soft glow that blooms behind the icon on tap.
/// Drop-in replacement for `IconButton` for any icon a child presses.
class KidsIconButton extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color glowColor;
  final double size;
  final String? tooltip;
  final String? avatarImageUrl;
  final String fallbackEmoji;
  final Color? softCircleBg;

  const KidsIconButton({
    super.key,
    required this.child,
    this.onTap,
    this.glowColor = AppTheme.sunnyYellow,
    this.size = AppTheme.minTapSize,
    this.tooltip,
    this.avatarImageUrl,
    this.fallbackEmoji = '🦉',
    this.softCircleBg,
  });

  @override
  State<KidsIconButton> createState() => _KidsIconButtonState();
}

class _KidsIconButtonState extends State<KidsIconButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
    _scale = Tween<double>(
      begin: 1.0,
      end: 0.82,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = BariisaaMotion.reducedMotion(context);
    final button = GestureDetector(
      onTapDown: reduceMotion ? null : (_) => _controller.forward(),
      onTapUp: reduceMotion ? null : (_) => _controller.reverse(),
      onTapCancel: reduceMotion ? null : () => _controller.reverse(),
      onTap: widget.onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) => Stack(
            alignment: Alignment.center,
            children: [
              if (widget.softCircleBg != null)
                Container(
                  width: widget.size,
                  height: widget.size,
                  decoration: BoxDecoration(
                    color: widget.softCircleBg,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: widget.softCircleBg!.withValues(alpha: 0.35),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                ),
              // Soft glow that blooms behind the icon on press.
              Container(
                width: widget.size,
                height: widget.size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      widget.glowColor.withValues(
                        alpha: 0.5 * _controller.value,
                      ),
                      widget.glowColor.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
              Transform.scale(
                scale: reduceMotion ? 1.0 : _scale.value,
                child: child,
              ),
            ],
          ),
          child: widget.child,
        ),
      ),
    );

    if (widget.tooltip != null) {
      return Tooltip(message: widget.tooltip!, child: button);
    }
    return button;
  }
}

// ── MAIN BOTTOM NAV (2 + Home + 2 — modern floating center) ────
// ═══════════════════════════════════════════════════════════════
class MainBottomNav extends StatelessWidget {
  final int currentIndex;
  const MainBottomNav({super.key, required this.currentIndex});

  static const List<_NavItem> _items = [
    _NavItem(
      route: AppRoutes.discovery,
      type: Nav3DType.home,
      label: 'Home',
    ),
    _NavItem(
      route: AppRoutes.books,
      type: Nav3DType.library,
      label: 'Library',
    ),
    _NavItem(
      route: AppRoutes.leaderboard,
      type: Nav3DType.leaderboard,
      label: 'Leaderboard',
    ),
    _NavItem(
      route: AppRoutes.downloads,
      type: Nav3DType.downloads,
      label: 'Downloads',
    ),
    _NavItem(
      route: AppRoutes.profile,
      type: Nav3DType.profile,
      label: 'Profile',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        BlocBuilder<AudioPlayerCubit, AudioPlayerState>(
          builder: (context, audioState) {
            if (audioState is AudioPlayerLoaded) {
              final book = audioState.book;
              final author =
                  book.authors.isNotEmpty ? book.authors.first.name : null;
              return KidsMiniPlayer(
                title: book.title,
                subtitle: author,
                coverUrl: book.coverUrl,
                isPlaying: audioState.isPlaying,
                position: audioState.position,
                duration: audioState.duration,
                onTap: () => context.push(AppRoutes.audioPlayer, extra: book),
                onPlayPause: () =>
                    context.read<AudioPlayerCubit>().togglePlayPause(),
                onClose: () => context.read<AudioPlayerCubit>().stopPlayback(),
              );
            }
            return BlocBuilder<MusicPlayerCubit, MusicPlayerState>(
              builder: (context, musicState) {
                if (musicState is MusicPlayerLoaded) {
                  return KidsMiniPlayer(
                    title: musicState.title,
                    subtitle: musicState.artist,
                    coverUrl: musicState.coverUrl,
                    isPlaying: musicState.isPlaying,
                    position: musicState.position,
                    duration: musicState.duration,
                    onTap: () => context.push(
                      AppRoutes.musicPlayer,
                      extra: {
                        'id': musicState.id,
                        'title': musicState.title,
                        'artist': musicState.artist,
                        'coverUrl': musicState.coverUrl,
                        'audioUrl': musicState.audioUrl,
                        'pdfUrl': musicState.pdfUrl,
                        'playlist': musicState.playlist,
                        'index': musicState.currentIndex,
                      },
                    ),
                    onPlayPause: () =>
                        context.read<MusicPlayerCubit>().togglePlayPause(),
                    onNext: musicState.playlist.isNotEmpty
                        ? () => context.read<MusicPlayerCubit>().next()
                        : null,
                    onClose: () =>
                        context.read<MusicPlayerCubit>().stopPlayback(),
                  );
                }
                return const SizedBox.shrink();
              },
            );
          },
        ),
        Container(
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            boxShadow: [
              BoxShadow(
                color: AppTheme.textShadow,
                blurRadius: 18,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
              child: ColoredBox(
                color: CalmTokens.surface.withValues(alpha: 0.85),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: List.generate(
                        _items.length,
                        (i) => _buildItem(context, i),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildItem(BuildContext context, int i) {
    final selected = i == currentIndex;
    final item = _items[i];

    // The Profile tab mirrors the avatar the user picked at signup, in
    // priority order: bundled gender portrait (👧/👦 → boy/girl image),
    // their own uploaded image, then the raw emoji. Signed-out users and
    // unknown values fall back to the generic person icon.
    final profileUser = item.type == Nav3DType.profile
        ? context.watch<AuthCubit>().currentUser
        : null;
    final avatarValue = profileUser?.avatarUrl;
    final avatarEmoji = AppConstants.avatarEmoji(avatarValue);
    final avatarPortrait = AppConstants.genderPortrait(
      avatarValue,
      gender: profileUser?.profileData?['gender']?.toString(),
    );
    final avatarIsImage = AppConstants.isImageAvatar(avatarValue);
    final showProfileAvatar =
        avatarPortrait != null || avatarEmoji != null || avatarIsImage;

    return Expanded(
      child: InkWell(
        onTap: () {
          // Fire navigation immediately, then let the new nav instance (or
          // this one for a same-tab tap) play the icon's own animation.
          final now = DateTime.now();
          nav3dTapNotice.value = Nav3DTapNotice(
            item.type,
            now.microsecondsSinceEpoch,
            now,
          );
          context.go(item.route);
        },
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 64,
                height: 58,
                child: showProfileAvatar
                    ? Center(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          curve: Curves.easeOut,
                          width: selected ? 48 : 44,
                          height: selected ? 48 : 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: selected
                                ? AppTheme.sunnyYellow.withValues(alpha: 0.22)
                                : CalmTokens.line.withValues(alpha: 0.30),
                            border: Border.all(
                              color: selected
                                  ? AppTheme.sunnyYellow
                                  : CalmTokens.line,
                              width: 2,
                            ),
                          ),
                          child: ClipOval(
                            child: avatarPortrait != null
                                ? Image.asset(
                                    avatarPortrait,
                                    width: double.infinity,
                                    height: double.infinity,
                                    fit: BoxFit.cover,
                                    gaplessPlayback: true,
                                  )
                                : avatarIsImage && avatarValue != null
                                ? CachedNetworkImage(
                                    imageUrl:
                                        AppConstants.resolveUrl(avatarValue),
                                    fit: BoxFit.cover,
                                    width: double.infinity,
                                    height: double.infinity,
                                    errorWidget: (_, _, _) => ColoredBox(
                                      color: CalmTokens.line.withValues(
                                        alpha: 0.30,
                                      ),
                                      child: const AppIcon(
                                        AppIcons.person_rounded,
                                        size: 22,
                                        color: CalmTokens.inkMuted,
                                      ),
                                    ),
                                  )
                                : Center(
                                    child: Text(
                                      avatarEmoji ?? '',
                                      style: TextStyle(
                                        fontSize: selected ? 26 : 24,
                                        height: 1,
                                      ),
                                    ),
                                  ),
                          ),
                        ),
                      )
                    : ValueListenableBuilder<Nav3DTapNotice?>(
                        valueListenable: nav3dTapNotice,
                        builder: (context, notice, _) {
                          final recent = notice != null &&
                              DateTime.now().difference(notice.at).inMilliseconds <
                                  1400;
                          final tick = recent && notice.type == item.type
                              ? notice.id
                              : 0;
                          return Nav3DIcon(
                            type: item.type,
                            selected: selected,
                            tapTick: tick,
                          );
                        },
                      ),
              ),
              Text(
                item.label,
                style: AppStyles.nunito(
                  fontSize:
                      item.type == Nav3DType.leaderboard ? 11 : 12,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color:
                      selected ? AppTheme.sunnyYellow : CalmTokens.inkMuted,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final String route;
  final Nav3DType type;
  final String label;
  const _NavItem({
    required this.route,
    required this.type,
    required this.label,
  });
}

// ═══════════════════════════════════════════════════════════════
//  PROFILE SCREEN WIDGETS
// ═══════════════════════════════════════════════════════════════

class AnimatedProgressRing extends StatefulWidget {
  final String emoji;
  final double progress;
  final String label;
  final Color color;
  final double size;
  final double strokeWidth;

  const AnimatedProgressRing({
    super.key,
    required this.emoji,
    required this.progress,
    required this.label,
    this.color = AppTheme.gold,
    this.size = 90,
    this.strokeWidth = 8,
  });

  @override
  State<AnimatedProgressRing> createState() => _AnimatedProgressRingState();
}

class _AnimatedProgressRingState extends State<AnimatedProgressRing>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _animation = Tween<double>(
      begin: 0,
      end: widget.progress,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              AnimatedBuilder(
                animation: _animation,
                builder: (context, child) {
                  return CustomPaint(
                    size: Size(widget.size, widget.size),
                    painter: _RingPainter(
                      progress: _animation.value,
                      color: widget.color,
                      strokeWidth: widget.strokeWidth,
                    ),
                  );
                },
              ),
              Text(
                widget.emoji,
                style: TextStyle(fontSize: widget.size * 0.7, color: AppTheme.textDark),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          widget.label,
          style: AppStyles.nunito(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppTheme.gold,
          ),
        ),
      ],
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color color;
  final double strokeWidth;

  _RingPainter({
    required this.progress,
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    final bgPaint = Paint()
      ..color = color.withValues(alpha: 0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, bgPaint);

    final fgPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final sweepAngle = 2 * 3.14159 * progress;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -3.14159 / 2,
      sweepAngle,
      false,
      fgPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.progress != progress;
}

class GridMenuCard extends StatefulWidget {
  final String emoji;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const GridMenuCard({
    super.key,
    required this.emoji,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  State<GridMenuCard> createState() => _GridMenuCardState();
}

class _GridMenuCardState extends State<GridMenuCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.93,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) {
        _controller.reverse();
        widget.onTap();
      },
      onTapCancel: () => _controller.reverse(),
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) {
          return Transform.scale(scale: _scaleAnimation.value, child: child);
        },
        child: Container(
          height: 90,
          decoration: AppTheme.gridCardDecoration(widget.color),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(widget.emoji, style: const TextStyle(fontSize: 32)),
              const SizedBox(height: 6),
              Text(
                widget.label,
                style: AppStyles.nunito(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textDark,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ConfettiBurst extends StatefulWidget {
  final bool show;
  final Widget child;

  const ConfettiBurst({super.key, required this.show, required this.child});

  @override
  State<ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<ConfettiBurst>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final List<_Particle> _particles = [];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        setState(() => _particles.clear());
      }
    });
  }

  @override
  void didUpdateWidget(ConfettiBurst old) {
    super.didUpdateWidget(old);
    if (widget.show && !old.show) {
      _burst();
    }
  }

  void _burst() {
    final colors = [
      AppTheme.gold,
      AppTheme.errorRed,
      AppTheme.successGreen,
      AppTheme.softPurple,
    ];
    _particles.clear();
    for (var i = 0; i < 20; i++) {
      _particles.add(
        _Particle(
          color: colors[i % colors.length],
          angle: (i * 3.14159 * 2) / 20,
          speed: 80 + (i % 3) * 40,
          size: 6 + (i % 3) * 2,
        ),
      );
    }
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        widget.child,
        if (_particles.isNotEmpty)
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return CustomPaint(
                size: Size.zero,
                painter: _ConfettiPainter(
                  particles: _particles,
                  progress: _controller.value,
                ),
              );
            },
          ),
      ],
    );
  }
}

class _Particle {
  final Color color;
  final double angle;
  final double speed;
  final double size;
  _Particle({
    required this.color,
    required this.angle,
    required this.speed,
    required this.size,
  });
}

class _ConfettiPainter extends CustomPainter {
  final List<_Particle> particles;
  final double progress;

  _ConfettiPainter({required this.particles, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      final paint = Paint()..color = p.color;
      final x = size.width / 2 + p.speed * progress * p.angle;
      final y = -20 + p.speed * progress * 0.5 + 50 * progress * progress;
      canvas.drawCircle(Offset(x, y), p.size * (1 - progress), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) =>
      old.progress != progress;
}

class StreakCounter extends StatefulWidget {
  final int days;

  const StreakCounter({super.key, required this.days});

  @override
  State<StreakCounter> createState() => _StreakCounterState();
}

class _StreakCounterState extends State<StreakCounter>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.days <= 0) return const SizedBox.shrink();
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Transform.scale(
          scale: 1.0 + _controller.value * 0.1,
          child: child,
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppTheme.gold.withValues(alpha: 0.2),
              AppTheme.sunnyYellow.withValues(alpha: 0.15),
            ],
          ),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: AppTheme.softPurple.withValues(alpha: 0.4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🔥', style: TextStyle(fontSize: 20)),
            const SizedBox(width: 8),
            Text(
              '${widget.days} day${widget.days == 1 ? '' : 's'} in a row!',
              style: AppStyles.nunito(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppTheme.darkNavy,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  BARIISAA APP BAR — branded top bar with logo, menu & profile
//  (purple bg, gold accents, kid-friendly, responsive)
// ═══════════════════════════════════════════════════════════════

class BariisaaAppBar extends StatefulWidget implements PreferredSizeWidget {
  /// Overrides the default "Bariisaa TV" title text.
  final String? title;

  /// Shows the All Menu button (grid icon → /menu-all). Defaults to false.
  final bool showMenu;

  /// Shows the profile avatar button (→ /profile). Defaults to false.
  final bool showProfile;

  /// Extra action widgets to show between the menu and profile buttons.
  final List<Widget> actions;

  /// Optional scaffold bottom (e.g. TabBar for History tabs).
  final PreferredSizeWidget? bottom;

  /// Optional pre-resolved avatar URL. When provided, skips AuthCubit lookup.
  final String? avatarUrl;

  /// Optional leading widget override. When null, shows a back button if the route can pop.
  final Widget? leading;

  /// Whether to automatically show a back button if Navigator can pop. Defaults to true.
  final bool showBackIfPossible;

  /// Calm surface (off-white) instead of the brand yellow header.
  final bool calm;

  /// Shows the title text. Defaults to true.
  final bool showTitle;

  const BariisaaAppBar({
    super.key,
    this.title,
    this.showMenu = false,
    this.showProfile = false,
    this.actions = const [],
    this.bottom,
    this.avatarUrl,
    this.leading,
    this.showBackIfPossible = true,
    this.calm = false,
    this.showTitle = true,
  });

  @override
  State<BariisaaAppBar> createState() => _BariisaaAppBarState();

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

class _BariisaaAppBarState extends State<BariisaaAppBar> {

  String? _resolveAvatar() {
    // Use the widget-provided avatar if given.
    if (widget.avatarUrl != null && widget.avatarUrl!.trim().isNotEmpty) {
      return widget.avatarUrl!.trim();
    }

    // Subscribe to the current user so the avatar updates immediately after
    // the profile screen changes it.
    try {
      final avatar = context.select<AuthCubit, String?>(
        (cubit) => cubit.currentUser?.avatarUrl,
      );
      if (avatar != null && avatar.trim().isNotEmpty) {
        return avatar.trim();
      }
    } catch (_) {
      // AuthCubit not in tree or other error — fall through to default.
    }

    // Try the profile cubit as a fallback.
    try {
      final avatar = context.select<ProfileCubit, String?>((cubit) {
        final state = cubit.state;
        return state is ProfileLoaded ? state.user.avatarUrl : null;
      });
      if (avatar != null && avatar.trim().isNotEmpty) {
        return avatar.trim();
      }
    } catch (_) {}

    return null;
  }

  Widget _buildLeading(BuildContext context) {
    if (widget.leading != null) return widget.leading!;
    if (widget.showBackIfPossible && Navigator.of(context).canPop()) {
      return Padding(
        padding: const EdgeInsets.only(left: 8),
        child: Center(
          child: GestureDetector(
            onTap: () => Navigator.of(context).maybePop(),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppTheme.darkNavy.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const KidIcon(KidIcons.arrow_back_rounded,
                size: 22,
                color: AppTheme.darkNavy,
              ),
            ),
          ),
        ),
      );
    }
    return _buildLogo(context);
  }

  @override
  Widget build(BuildContext context) {
    final avatarUrl = _resolveAvatar();

    return AppBar(
      backgroundColor: widget.calm
          ? CalmTokens.surface.withValues(alpha: 0.78)
          : AppTheme.creamBg,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: true,
      toolbarHeight: kToolbarHeight,
      bottom: widget.bottom,
      titleSpacing: 8,
      leading: _buildLeading(context),
      title: widget.showTitle
          ? Text(
              widget.title ?? 'Bariisaa TV',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppStyles.baloo2(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: widget.calm ? CalmTokens.ink : AppTheme.darkNavy,
                height: 1.1,
              ),
            )
          : null,
      actions: [
        ...widget.actions,
        if (widget.showMenu) _buildMenuButton(context),
        if (widget.showProfile)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => context.push(AppRoutes.profile),
              child: _buildProfileAvatar(avatarUrl),
            ),
          ),
      ],
    );
  }

  /// Logo image — placed on the left side of the AppBar.
  Widget _buildLogo(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 12),
      child: Image.asset(
        'assets/images/logo.png',
        width: 32,
        height: 32,
        fit: BoxFit.contain,
        // Never let a decoder failure paint the default red error widget (or
        // its exception text) into the app bar.
        errorBuilder: (_, _, _) => const SizedBox(
          width: 32,
          height: 32,
          child: Center(
            child: Text(
              'B',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppTheme.gold,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// All Menu button — gold rounded square with grid icon.
  Widget _buildMenuButton(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push(AppRoutes.menuAll),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppTheme.skyBlue.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const KidIcon(KidIcons.grid_view_rounded,
          size: 22,
          color: AppTheme.darkNavy,
        ),
      ),
    );
  }

  /// Circular profile avatar with border. Supports both emoji avatars and
  /// image avatars (network or backend-relative path).
  Widget _buildProfileAvatar(String? avatar) {
    final value = avatar?.trim() ?? '';
    final emoji = AppConstants.avatarEmoji(value);
    final isImage = AppConstants.isImageAvatar(value);
    return Container(
      width: 40,
      height: 40,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: AppTheme.gold,
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.gold.withValues(alpha: 0.35),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipOval(
        child: emoji != null
            ? Container(
                color: AppTheme.gold.withValues(alpha: 0.25),
                alignment: Alignment.center,
                child: Text(emoji, style: const TextStyle(fontSize: 22)),
              )
            : isImage
                ? CachedNetworkImage(
                    imageUrl: AppConstants.resolveUrl(value),
                    fit: BoxFit.cover,
                    memCacheWidth: 80,
                    memCacheHeight: 80,
                    placeholder: (_, _) => _defaultAvatar(),
                    errorWidget: (_, _, _) => _defaultAvatar(),
                  )
                : _defaultAvatar(),
      ),
    );
  }

  /// Default avatar — cute owl mascot emoji on a gold gradient circle.
  Widget _defaultAvatar() {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [
            AppTheme.gold,
            AppTheme.gold.withValues(alpha: 0.7),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: const Center(
        child: Text(
          '🦉',
          style: TextStyle(fontSize: 20),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  KIDS DESIGN-SYSTEM FEEDBACK STATES (Phase 0)
//  Consistent kid-friendly empty / loading / error states.
// ═══════════════════════════════════════════════════════════════

/// Loading state — white KidsCard with brand spinner and message.
class KidsLoadingState extends StatelessWidget {
  final String? message;
  const KidsLoadingState({super.key, this.message = 'Getting things ready…'});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: KidsCard(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 48,
              height: 48,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                color: KidsBrand.sunny,
              ),
            ),
            if (message != null) ...[
              const SizedBox(height: 16),
              Text(
                message!,
                style: AppStyles.baloo2(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: KidsBrand.navy,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Friendly empty state — mascot + simple language + big action.
class KidsEmptyState extends StatelessWidget {
  final String emoji;
  final String title;
  final String? subtitle;
  final Widget? action;
  const KidsEmptyState({
    super.key,
    this.emoji = '🎈',
    required this.title,
    this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: KidsCard(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 48)),
            const SizedBox(height: 12),
            Text(
              title,
              style: AppStyles.baloo2(
                fontSize: KidsBrand.sectionTitle,
                fontWeight: FontWeight.w700,
                color: KidsBrand.navy,
              ),
              textAlign: TextAlign.center,
            ),
            if (subtitle != null) ...[
              const SizedBox(height: KidsBrand.spaceSm),
              Text(
                subtitle!,
                style: AppStyles.nunito(
                  fontSize: KidsBrand.body,
                  fontWeight: FontWeight.w600,
                  color: KidsBrand.charcoal,
                ),
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            if (action != null) ...[const SizedBox(height: KidsBrand.spaceLg), action!],
          ],
        ),
      ),
    );
  }
}

/// Friendly error state — mascot, simple language, no technical text.
class KidsErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const KidsErrorState({
    super.key,
    this.message = 'Oops! Something went wrong.',
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: KidsCard(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('😵', style: const TextStyle(fontSize: 48)),
            const SizedBox(height: 12),
            Text(
              'Something went wrong',
              style: AppStyles.baloo2(
                fontSize: KidsBrand.sectionTitle,
                fontWeight: FontWeight.w700,
                color: KidsBrand.navy,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: KidsBrand.spaceSm),
            Text(
              message,
              style: AppStyles.nunito(
                fontSize: KidsBrand.body,
                fontWeight: FontWeight.w600,
                color: KidsBrand.charcoal,
              ),
              textAlign: TextAlign.center,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: KidsBrand.spaceLg),
            KidsButton.primary(
              onPressed: onRetry,
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  DESIGN SYSTEM: BUTTONS, INPUTS & PARENTAL GATE
// ═══════════════════════════════════════════════════════════════

class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color backgroundColor;
  final Color textColor;
  final double height;
  final bool isLoading;

  const PrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.backgroundColor = AppTheme.sunnyYellow,
    this.textColor = AppTheme.deepNavy,
    this.height = 56,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return BouncyScale(
      onTap: isLoading ? null : onPressed,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: onPressed == null
              ? AppTheme.softGrey
              : backgroundColor,
          borderRadius: BorderRadius.circular(KidsDesignTokens.radiusPill),
          boxShadow: onPressed == null
              ? null
              : [
                  BoxShadow(
                    color: backgroundColor.withValues(alpha: 0.35),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Center(
          child: isLoading
              ? SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: textColor,
                  ),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      KidIcon(icon!, size: 22, color: textColor),
                      const SizedBox(width: 8),
                    ],
                    Text(
                      label,
                      style: AppStyles.nunito(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: textColor,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class SecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color backgroundColor;
  final Color textColor;
  final double height;

  const SecondaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.backgroundColor = AppTheme.white,
    this.textColor = AppTheme.darkNavy,
    this.height = 52,
  });

  @override
  Widget build(BuildContext context) {
    return BouncyScale(
      onTap: onPressed,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(KidsDesignTokens.radiusPill),
          boxShadow: [
            BoxShadow(
              color: AppTheme.textShadow,
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                KidIcon(icon!, size: 20, color: textColor),
                const SizedBox(width: 8),
              ],
              Text(
                label,
                style: AppStyles.nunito(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CustomTextField extends StatelessWidget {
  final TextEditingController? controller;
  final String? hintText;
  final String? labelText;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final bool obscureText;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final int maxLines;

  const CustomTextField({
    super.key,
    this.controller,
    this.hintText,
    this.labelText,
    this.prefixIcon,
    this.suffixIcon,
    this.obscureText = false,
    this.keyboardType,
    this.validator,
    this.onChanged,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (labelText != null) ...[
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 6),
            child: Text(
              labelText!,
              style: AppStyles.nunito(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppTheme.deepNavy,
              ),
            ),
          ),
        ],
        TextFormField(
          controller: controller,
          obscureText: obscureText,
          keyboardType: keyboardType,
          validator: validator,
          onChanged: onChanged,
          maxLines: maxLines,
          style: AppStyles.nunito(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppTheme.deepNavy,
          ),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: AppStyles.nunito(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: AppTheme.silver,
            ),
            prefixIcon: prefixIcon != null
                ? KidIcon(prefixIcon!, color: AppTheme.charcoal, size: 22)
                : null,
            suffixIcon: suffixIcon,
            filled: true,
            fillColor: AppTheme.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 16,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(KidsDesignTokens.radiusInput),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(KidsDesignTokens.radiusInput),
              borderSide: BorderSide(
                color: AppTheme.charcoal.withValues(alpha: 0.12),
                width: 1.5,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(KidsDesignTokens.radiusInput),
              borderSide: const BorderSide(
                color: AppTheme.skyBlue,
                width: 2,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(KidsDesignTokens.radiusInput),
              borderSide: const BorderSide(
                color: AppTheme.playfulRed,
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Helper to trigger parent PIN gate checks before sensitive actions.
///
/// On the first visit (when no PIN is set yet), the parent creates a 4–6 digit
/// PIN. On every subsequent visit, the parent enters that PIN instead of solving
/// a math question.
class ParentalGate {
  ParentalGate._();

  static const String storageKey = 'parent_pin_code';
  static const Duration _gracePeriod = Duration(minutes: 5);
  static DateTime? _lastVerifiedAt;

  static void clearSession() {
    _lastVerifiedAt = null;
  }

  static Future<bool> verify(
    BuildContext context, {
    String title = 'For Grown-Ups Only',
  }) async {
    final last = _lastVerifiedAt;
    if (last != null && DateTime.now().difference(last) < _gracePeriod) {
      return true;
    }
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => ParentalGateDialog(title: title),
    );
    final ok = result ?? false;
    if (ok) {
      _lastVerifiedAt = DateTime.now();
    }
    return ok;
  }
}

class ParentalGateDialog extends StatefulWidget {
  final String title;
  const ParentalGateDialog({super.key, required this.title});

  @override
  State<ParentalGateDialog> createState() => _ParentalGateDialogState();
}

class _ParentalGateDialogState extends State<ParentalGateDialog> {
  final _pinController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _loading = true;
  bool _submitting = false;
  bool _createMode = false;
  bool _hasServerPin = false;
  bool _obscurePin = true;
  String? _localPin;
  String? _error;

  @override
  void initState() {
    super.initState();
    _checkPinStatus();
  }

  @override
  void dispose() {
    _pinController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  bool get _isSignedIn {
    try {
      return context.read<AuthCubit>().currentUser != null;
    } catch (_) {
      return false;
    }
  }

  Future<void> _checkPinStatus() async {
    String? localPin;
    try {
      if (getIt.isRegistered<SecureStorageService>()) {
        localPin = await getIt<SecureStorageService>().read(
          key: ParentalGate.storageKey,
        );
      }
    } catch (_) {}

    var serverPinSet = false;
    if ((localPin == null || localPin.isEmpty) &&
        _isSignedIn &&
        getIt.isRegistered<ParentPinRepository>()) {
      try {
        final status = await getIt<ParentPinRepository>()
            .status()
            .timeout(const Duration(seconds: 4));
        serverPinSet = status.pinSet;
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() {
      _localPin = (localPin != null && localPin.isNotEmpty) ? localPin : null;
      _hasServerPin = serverPinSet;
      _createMode = _localPin == null && !_hasServerPin;
      _loading = false;
    });
  }

  Future<void> _submit() async {
    final pin = _pinController.text.trim();
    if (!RegExp(r'^\d{4,6}$').hasMatch(pin)) {
      setState(() => _error = 'Enter a 4 to 6 digit PIN.');
      return;
    }

    if (_createMode) {
      final confirm = _confirmController.text.trim();
      if (pin != confirm) {
        setState(() => _error = 'PINs do not match.');
        return;
      }
      setState(() {
        _submitting = true;
        _error = null;
      });
      try {
        if (getIt.isRegistered<SecureStorageService>()) {
          await getIt<SecureStorageService>().write(
            key: ParentalGate.storageKey,
            value: pin,
          );
        }
      } catch (_) {}
      if (mounted) Navigator.of(context).pop(true);
      return;
    }

    // Verify existing PIN
    if (_localPin != null) {
      if (pin == _localPin) {
        Navigator.of(context).pop(true);
      } else {
        setState(() => _error = 'Incorrect PIN. Try again.');
      }
      return;
    }

    if (_hasServerPin && getIt.isRegistered<ParentPinRepository>()) {
      setState(() {
        _submitting = true;
        _error = null;
      });
      try {
        final valid = await getIt<ParentPinRepository>().verifyPin(pin);
        if (!mounted) return;
        if (valid) {
          try {
            if (getIt.isRegistered<SecureStorageService>()) {
              await getIt<SecureStorageService>().write(
                key: ParentalGate.storageKey,
                value: pin,
              );
            }
          } catch (_) {}
          if (mounted) Navigator.of(context).pop(true);
        } else {
          setState(() {
            _submitting = false;
            _error = 'Incorrect PIN. Try again.';
          });
        }
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _submitting = false;
          _error = 'Incorrect PIN. Try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(KidsDesignTokens.radiusSheet),
      ),
      backgroundColor: AppTheme.white,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: _loading
            ? const SizedBox(
                height: 140,
                child: Center(
                  child: CircularProgressIndicator(color: AppTheme.sunnyYellow),
                ),
              )
            : SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        color: AppTheme.sunnyYellow.withValues(alpha: 0.25),
                        shape: BoxShape.circle,
                      ),
                      child: const KidIcon(
                        KidIcons.lock_rounded,
                        size: 30,
                        color: AppTheme.deepNavy,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      _createMode ? 'Create Parent PIN' : widget.title,
                      style: AppStyles.baloo2(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.deepNavy,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _createMode
                          ? 'Set a 4 to 6 digit PIN to protect Parent Zone, plans, and purchases.'
                          : 'Enter your 4 to 6 digit Parent PIN to continue:',
                      style: AppStyles.nunito(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.charcoal,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 18),
                    _pinField(
                      controller: _pinController,
                      label: _createMode ? 'New PIN (4–6 digits)' : 'Parent PIN',
                      autofocus: true,
                      textInputAction: _createMode
                          ? TextInputAction.next
                          : TextInputAction.done,
                      onSubmitted: _createMode ? null : (_) => _submit(),
                    ),
                    if (_createMode) ...[
                      const SizedBox(height: 12),
                      _pinField(
                        controller: _confirmController,
                        label: 'Confirm PIN',
                        autofocus: false,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _submit(),
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _error!,
                        style: AppStyles.nunito(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.playfulRed,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.sunnyYellow,
                          foregroundColor: AppTheme.deepNavy,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: _submitting ? null : _submit,
                        child: _submitting
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: AppTheme.deepNavy,
                                ),
                              )
                            : Text(
                                _createMode ? 'Save & Continue' : 'Unlock',
                                style: AppStyles.baloo2(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.deepNavy,
                                ),
                              ),
                      ),
                    ),
                    if (!_createMode && _isSignedIn) ...[
                      const SizedBox(height: 6),
                      TextButton(
                        onPressed: () {
                          Navigator.of(context).pop(false);
                          context.push(AppRoutes.parentPin);
                        },
                        child: Text(
                          'Forgot PIN?',
                          style: AppStyles.nunito(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: CalmTokens.sky,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: Text(
                        'Cancel',
                        style: AppStyles.nunito(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.silver,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _pinField({
    required TextEditingController controller,
    required String label,
    required bool autofocus,
    required TextInputAction textInputAction,
    ValueChanged<String>? onSubmitted,
  }) {
    return TextField(
      controller: controller,
      autofocus: autofocus,
      obscureText: _obscurePin,
      keyboardType: TextInputType.number,
      maxLength: 6,
      textInputAction: textInputAction,
      onSubmitted: onSubmitted,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      textAlign: TextAlign.center,
      style: AppStyles.baloo2(
        fontSize: 22,
        fontWeight: FontWeight.w800,
        color: AppTheme.deepNavy,
        letterSpacing: 6,
      ),
      decoration: InputDecoration(
        counterText: '',
        labelText: label,
        labelStyle: AppStyles.nunito(fontSize: 13, color: AppTheme.charcoal),
        filled: true,
        fillColor: CalmTokens.surfaceMuted,
        suffixIcon: IconButton(
          icon: AppIcon(
            _obscurePin
                ? AppIcons.visibility_off_rounded
                : AppIcons.visibility_rounded,
            color: AppTheme.silver,
          ),
          onPressed: () => setState(() => _obscurePin = !_obscurePin),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppTheme.softGrey),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppTheme.softGrey),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: CalmTokens.sky, width: 1.8),
        ),
      ),
    );
  }
}

