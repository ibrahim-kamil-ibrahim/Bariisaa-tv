import 'package:naik_mobile/shared/icons/kid_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import 'package:naik_mobile/shared/styles.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/di/injection.dart';
import '../../../core/navigation/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../shared/animations/animated_widgets.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../../shared/models/models.dart';
import '../data/discovery_repository.dart';
import '../presentation/book_detail_cubit.dart';
import '../domain/book_detail_state.dart';
import '../../screen_theme/themed_screen_scaffold.dart';
import '../../offline/presentation/offline_cubit.dart';

class BookDetailScreen extends StatelessWidget {
  final String bookId;
  const BookDetailScreen({super.key, required this.bookId});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          BookDetailCubit(getIt<DiscoveryRepository>())..loadBookDetail(bookId),
      child: _BookDetailContent(bookId: bookId),
    );
  }
}

class _BookDetailContent extends StatelessWidget {
  final String bookId;
  const _BookDetailContent({required this.bookId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ThemedScreenScaffold(
        screenKey: 'book_detail',
        child: BlocBuilder<BookDetailCubit, BookDetailState>(
          builder: (context, state) {
            if (state is BookDetailLoading) {
              return const LoadingMascot(message: 'Loading book...');
            }
            if (state is BookDetailError) {
              return FunErrorState(
                message: state.message,
                onRetry: () =>
                    context.read<BookDetailCubit>().loadBookDetail(bookId),
              );
            }
            if (state is BookDetailLoaded) {
              return _buildContent(context, state);
            }
            return const SizedBox.shrink();
          },
        ),
      ),
      bottomNavigationBar: BlocBuilder<BookDetailCubit, BookDetailState>(
        builder: (context, state) {
          if (state is BookDetailLoaded) {
            return _buildActionBar(context, state.book);
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }

  Widget _buildActionBar(BuildContext context, BookModel book) {
    final hasAudio = book.audioFile != null;
    final hasPdf = book.pdfFile != null;
    if (!hasAudio && !hasPdf) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: CalmTokens.surfaceCard,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: const Border(top: BorderSide(color: CalmTokens.line)),
        boxShadow: [
          BoxShadow(
            color: CalmTokens.ink.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            if (hasAudio) ...[
              Expanded(
                child: AnimatedPrimaryButton(
                  label: 'Listen',
                  icon: KidIcons.headphones_rounded,
                  height: 52,
                  backgroundColor: CalmTokens.sunshine,
                  textColor: CalmTokens.ink,
                  onPressed: () =>
                      context.push(AppRoutes.audioPlayer, extra: book),
                ),
              ),
              if (hasPdf) const SizedBox(width: 12),
            ],
            if (hasPdf)
              Expanded(
                child: AnimatedSecondaryButton(
                  label: 'Read',
                  icon: KidIcons.menu_book_rounded,
                  height: 52,
                  textColor: CalmTokens.ink,
                  borderColor: CalmTokens.lineStrong,
                  onPressed: () =>
                      context.push(AppRoutes.ebookReader, extra: book),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, BookDetailLoaded state) {
    final book = state.book;
    final resolvedCover = book.coverUrl != null
        ? AppConstants.resolveUrl(book.coverUrl!)
        : null;
    return CustomScrollView(
      slivers: [
        SliverAppBar(
          expandedHeight: 380,
          pinned: true,
          stretch: true,
          backgroundColor: Colors.transparent,
          flexibleSpace: FlexibleSpaceBar(
            background: Stack(
              fit: StackFit.expand,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.maxWidth;
                    final height = width * 0.75;
                    return resolvedCover != null
                        ? CachedNetworkImage(
                            imageUrl: resolvedCover,
                            fit: BoxFit.cover,
                            memCacheWidth: width.toInt(),
                            memCacheHeight: height.toInt(),
                            maxWidthDiskCache: (width * 1.5).toInt(),
                            fadeInDuration: Duration.zero,
                            fadeOutDuration: Duration.zero,
                            placeholder: (_, _) => Container(
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    AppTheme.darkNavy,
                                    AppTheme.deepNavy,
                                  ],
                                ),
                              ),
                            ),
                            errorWidget: (_, _, _) => Container(
  color: CalmTokens.surfaceMuted,
  child: const Center(
    child: KidIcon(KidIcons.menu_book_rounded,
      size: 48,
      color: CalmTokens.inkFaint,
    ),
  ),
),
                          )
                        : Container(
  color: CalmTokens.surfaceMuted,
  child: const Center(
    child: KidIcon(KidIcons.menu_book_rounded,
      size: 48,
      color: CalmTokens.inkFaint,
    ),
  ),
);
                  },
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.transparent,
                        Color(0xCC1F2A4A),
                        AppTheme.darkNavy,
                      ],
                      stops: [0.0, 0.5, 0.85, 1.0],
                    ),
                  ),
                ),
                Positioned(
                  left: 20,
                  right: 20,
                  bottom: 20,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (book.categories.isNotEmpty) ...[
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: book.categories
                              .take(3)
                              .map(
                                (c) => Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: CalmTokens.surfaceCard
                                        .withValues(alpha: 0.92),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    c.name,
                                    style: AppStyles.nunito(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: CalmTokens.ink,
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                        const SizedBox(height: 10),
                      ],
                      Text(
                        book.title,
                        style: AppStyles.baloo2(
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.white,
                          height: 1.1,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (book.authors.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          'by ${book.authors.map((a) => a.name).join(', ')}',
                          style: AppStyles.nunito(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.white.withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          leading: Padding(
            padding: const EdgeInsets.all(8),
            child: GestureDetector(
              onTap: () => context.pop(),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppTheme.darkNavy.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const KidIcon(KidIcons.arrow_back_rounded,
                  size: 24,
                  color: AppTheme.white,
                ),
              ),
            ),
          ),
        ),

        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (book.ratingCount > 0) ...[
                      ...List.generate(
                        5,
                        (i) => Padding(
                          padding: const EdgeInsets.only(right: 2),
                          child: KidIcon(i < book.avgRating.round()
                                ? KidIcons.star_rounded
                                : KidIcons.star_border_rounded,
                            color: AppTheme.gold,
                            size: 24,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        book.avgRating.toStringAsFixed(1),
                        style: AppStyles.baloo2(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.darkNavy,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '(${book.ratingCount})',
                        style: AppStyles.nunito(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: CalmTokens.inkMuted,
                        ),
                      ),
                    ] else
                      Text(
                        'No ratings yet',
                        style: AppStyles.nunito(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: CalmTokens.inkMuted,
                        ),
                      ),
                    const Spacer(),
                    if (book.isPremium)
                      _BadgeChip(
                        label: 'Premium',
                        icon: KidIcons.workspace_premium_rounded,
                        background: AppTheme.gold,
                        foreground: AppTheme.deepNavy,
                      ),
                    if (book.isFree)
                      _BadgeChip(
                        label: 'Free',
                        icon: KidIcons.redeem_rounded,
                        background: AppTheme.mintGreen,
                        foreground: AppTheme.deepNavy,
                      ),
                    if (book.isPremium || book.isFree)
                      const SizedBox(width: 8),
                    _BadgeChip(
                      label: '${book.viewCount} views',
                      icon: KidIcons.remove_red_eye_rounded,
                      background: AppTheme.white,
                      foreground: AppTheme.charcoal,
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                _buildActionButtons(context, book),

                const SizedBox(height: 24),

                _AboutBookSection(description: book.description),

                const SizedBox(height: 24),

                GestureDetector(
                  onTap: () => _showDownloadDialog(context, book),
                  child: Container(
                    height: 56,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppTheme.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppTheme.skyBlue.withValues(alpha: 0.3),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.skyBlue.withValues(alpha: 0.1),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const KidIcon(KidIcons.download_rounded,
                          size: 22,
                          color: AppTheme.skyBlue,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Download',
                          style: AppStyles.nunito(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.skyBlue,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 28),

                _buildReviewSection(context, state),

                if (state.relatedBooks.isNotEmpty) ...[
                  const SizedBox(height: 28),
                  FunSectionHeader(
                    icon: KidIcons.auto_stories,
                    title: 'You Might Also Like',
                    iconColor: AppTheme.skyBlue,
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 280,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: state.relatedBooks.length,
                      itemBuilder: (context, index) {
                        final related = state.relatedBooks[index];
                        final resolvedRelatedCover = related.coverUrl != null
                            ? AppConstants.resolveUrl(related.coverUrl!)
                            : null;
                        final isRelatedDownloaded = context
                            .watch<OfflineCubit>()
                            .isBookDownloaded(related.id);
                        return Padding(
                          padding: const EdgeInsets.only(right: 14),
                          child: KidsBookCard(
                            title: related.title,
                            coverUrl: resolvedRelatedCover,
                            authorName: related.authors.isNotEmpty
                                ? related.authors.first.name
                                : null,
                            rating: related.avgRating,
                            isAudio: related.audioFile != null,
                            isDownloaded: isRelatedDownloaded,
                            onTap: () => context.push(
                              AppRoutes.bookDetail.replaceFirst(
                                ':id',
                                related.id,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReviewTile(BuildContext context, ReviewModel review) {
    final avatarValue = review.user.avatarUrl?.trim() ?? '';
    final avatarEmoji = AppConstants.avatarEmoji(avatarValue);
    final resolvedAvatar = AppConstants.isImageAvatar(avatarValue)
        ? AppConstants.resolveUrl(avatarValue)
        : null;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.cardDecoration(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: AppTheme.skyBlue.withValues(alpha: 0.2),
            backgroundImage:
                resolvedAvatar != null ? CachedNetworkImageProvider(resolvedAvatar) : null,
            child: resolvedAvatar == null
                ? Text(
                    avatarEmoji ??
                        (review.user.name.isNotEmpty
                            ? review.user.name[0].toUpperCase()
                            : '?'),
                    style: AppStyles.nunito(
                      fontSize: avatarEmoji != null ? 20 : 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.darkNavy,
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      review.user.name,
                      style: AppStyles.nunito(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.darkNavy,
                      ),
                    ),
                    const Spacer(),
                    Row(
                      children: List.generate(
                        5,
                        (i) => KidIcon(i < review.rating.round()
                              ? KidIcons.star_rounded
                              : KidIcons.star_border_rounded,
                          color: AppTheme.gold,
                          size: 16,
                        ),
                      ),
                    ),
                  ],
                ),
                if (review.content != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    review.content!,
                    style: AppStyles.nunito(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.charcoal,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, BookModel book) {
    final hasAudio = book.audioFile != null;
    final hasPdf = book.pdfFile != null;
    if (!hasAudio && !hasPdf) return const SizedBox.shrink();

    final isContentLocked = book.isLocked ?? false;

    void open(String route, Object extra) {
      if (isContentLocked) {
        context.go(AppRoutes.paywall);
      } else {
        context.push(route, extra: extra);
      }
    }

    return Row(
      children: [
        if (hasAudio)
          Expanded(
            child: AnimatedPrimaryButton(
              label: isContentLocked ? 'Parent can unlock' : 'Listen',
              icon: isContentLocked
                  ? KidIcons.lock_rounded
                  : KidIcons.headphones_rounded,
              height: 54,
              backgroundColor: isContentLocked
                  ? CalmTokens.surfaceMuted
                  : CalmTokens.sunshine,
              textColor: CalmTokens.ink,
              onPressed: () => open(AppRoutes.audioPlayer, book),
            ),
          ),
        if (hasAudio && hasPdf) const SizedBox(width: 12),
        if (hasPdf)
          Expanded(
            child: AnimatedSecondaryButton(
              label: isContentLocked ? 'Parent can unlock' : 'Read',
              icon: isContentLocked
                  ? KidIcons.lock_rounded
                  : KidIcons.menu_book_rounded,
              height: 54,
              textColor: CalmTokens.ink,
              borderColor: CalmTokens.lineStrong,
              onPressed: () => open(AppRoutes.ebookReader, book),
            ),
          ),
      ],
    );
  }

  Widget _buildReviewSection(BuildContext context, BookDetailLoaded state) {
    final book = state.book;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FunSectionHeader(
          icon: KidIcons.chat_bubble_outline,
          title: 'Reviews',
          iconColor: AppTheme.playfulRed,
          onSeeAll: () => context.push(
            AppRoutes.reviews.replaceFirst(':bookId', book.id),
          ),
        ),
        if (state.reviews.isNotEmpty)
          ...state.reviews
              .take(3)
              .map((review) => _buildReviewTile(context, review))
        else
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'No reviews yet. Be the first!',
              style: AppStyles.nunito(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppTheme.charcoal,
              ),
            ),
          ),
      ],
    );
  }

  void _showDownloadDialog(BuildContext context, BookModel book) {
    final offlineCubit = context.read<OfflineCubit>();
    final isPdfDownloaded = offlineCubit.isDownloaded(book.id, 'pdf');
    final isAudioDownloaded = offlineCubit.isDownloaded(book.id, 'audio');

    final hasPdf =
        book.pdfFile?.fileUrl != null && book.pdfFile!.fileUrl.isNotEmpty;
    final hasAudio =
        book.audioFile?.fileUrl != null && book.audioFile!.fileUrl.isNotEmpty;

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      backgroundColor: AppTheme.white,
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: AppTheme.softGrey,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Download for Offline',
                  style: AppStyles.baloo2(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.darkNavy,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Enjoy "${book.title}" even when there is no internet connection.',
                  style: AppStyles.nunito(
                    fontSize: 14,
                    color: AppTheme.charcoal,
                  ),
                ),
                const SizedBox(height: 20),
                if (hasPdf) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: CalmTokens.surfaceMuted,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: CalmTokens.line,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppTheme.skyBlue.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const KidIcon(KidIcons.menu_book_rounded,
                            color: AppTheme.skyBlue,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'E-Book (PDF)',
                                style: AppStyles.nunito(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.darkNavy,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                isPdfDownloaded
                                    ? 'Ready to read offline ✅'
                                    : (book.pdfFile?.fileSizeBytes != null &&
                                            book.pdfFile!.fileSizeBytes > 0
                                        ? '${(book.pdfFile!.fileSizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB'
                                        : 'PDF book document'),
                                style: AppStyles.nunito(
                                  fontSize: 13,
                                  color: AppTheme.charcoal,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (isPdfDownloaded)
                          const KidIcon(KidIcons.check_circle_rounded,
                            color: AppTheme.mintGreen,
                            size: 28,
                          )
                        else
                          ElevatedButton(
                            onPressed: () {
                              Navigator.pop(ctx);
                              offlineCubit.startDownload(book, 'pdf');
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                      'Downloading "${book.title}" (PDF)... 📥'),
                                  backgroundColor: AppTheme.skyBlue,
                                ),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.skyBlue,
                              foregroundColor: AppTheme.white,
                              minimumSize: const Size(0, 36),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 8),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                            child: const Text('Download'),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                if (hasAudio) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: CalmTokens.surfaceMuted,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: CalmTokens.line,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppTheme.sunnyYellow.withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const KidIcon(KidIcons.headphones_rounded,
                            color: AppTheme.darkNavy,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Audiobook (Audio)',
                                style: AppStyles.nunito(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.darkNavy,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                isAudioDownloaded
                                    ? 'Ready to listen offline ✅'
                                    : (book.audioFile?.fileSizeBytes != null &&
                                            book.audioFile!.fileSizeBytes > 0
                                        ? '${(book.audioFile!.fileSizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB'
                                        : 'Audio recording'),
                                style: AppStyles.nunito(
                                  fontSize: 13,
                                  color: AppTheme.charcoal,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (isAudioDownloaded)
                          const KidIcon(KidIcons.check_circle_rounded,
                            color: AppTheme.mintGreen,
                            size: 28,
                          )
                        else
                          ElevatedButton(
                            onPressed: () {
                              Navigator.pop(ctx);
                              offlineCubit.startDownload(book, 'audio');
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                      'Downloading "${book.title}" (Audio)... 📥'),
                                  backgroundColor: AppTheme.sunnyYellow,
                                ),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.sunnyYellow,
                              foregroundColor: AppTheme.deepNavy,
                              minimumSize: const Size(0, 36),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 8),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                            child: const Text('Download'),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                if (!hasPdf && !hasAudio)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'No offline media available for this title.',
                      style: AppStyles.nunito(
                          fontSize: 15, color: AppTheme.charcoal),
                    ),
                  ),
                Align(
                  alignment: Alignment.center,
                  child: TextButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      context.push(AppRoutes.downloads);
                    },
                    icon: const KidIcon(KidIcons.folder_open_rounded, size: 18),
                    label: const Text('View All Downloads'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AboutBookSection extends StatefulWidget {
  final String? description;
  const _AboutBookSection({this.description});

  @override
  State<_AboutBookSection> createState() => _AboutBookSectionState();
}

class _AboutBookSectionState extends State<_AboutBookSection> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final text = widget.description ?? 'No description available.';
    final needsExpand = text.length > 150;

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.offWhite,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppTheme.skyBlue.withValues(alpha: 0.12),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
              color: CalmTokens.ink.withValues(alpha: 0.06),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
            ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: needsExpand
                ? () => setState(() => _expanded = !_expanded)
                : null,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppTheme.gold, Color(0xFFFFC93D)],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Center(
                      child: KidIcon(KidIcons.menu_book_rounded,
                        size: 18,
                        color: AppTheme.deepNavy,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'About Book',
                      style: AppStyles.baloo2(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.darkNavy,
                      ),
                    ),
                  ),
                  if (needsExpand)
                    AnimatedRotation(
                      turns: _expanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: const KidIcon(KidIcons.expand_more_rounded,
                        size: 24,
                        color: AppTheme.charcoal,
                      ),
                    ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: Text(
                text,
                style: AppStyles.nunito(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.charcoal,
                  height: 1.5,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            secondChild: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: Text(
                text,
                style: AppStyles.nunito(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.charcoal,
                  height: 1.5,
                ),
              ),
            ),
            crossFadeState: _expanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 200),
          ),
        ],
      ),
    );
  }
}

class _BadgeChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color background;
  final Color foreground;
  const _BadgeChip({
    required this.label,
    required this.icon,
    required this.background,
    required this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          KidIcon(icon, size: 14, color: foreground),
          const SizedBox(width: 4),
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
