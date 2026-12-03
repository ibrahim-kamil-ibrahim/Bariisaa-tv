import 'package:naik_mobile/shared/icons/kid_icons.dart';
import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:naik_mobile/shared/styles.dart';
import 'package:video_player/video_player.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/di/injection.dart';
import '../../../core/navigation/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../media/data/media_repository.dart';
import '../../media/presentation/youtube_style_player.dart';
import '../../offline/presentation/offline_cubit.dart';
import '../../offline/data/offline_repository.dart';
import '../data/storytelling_repository.dart';
import '../presentation/story_detail_cubit.dart';
import '../domain/story_detail_state.dart';

/// Detail page for a single story: video, title, description and story video.
///
/// Layout: YouTube-style watch page
///   1. App bar (back + title)
///   2. Full-width video player
///   3. Title (large)
///   4. Meta row (views + duration + pills)
///   5. Description (actual description text)
///   6. Action bar (Like / Save / Share)
class StoryDetailScreen extends StatelessWidget {
  final String storyId;
  const StoryDetailScreen({super.key, required this.storyId});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          StoryDetailCubit(getIt<StorytellingRepository>())..loadStory(storyId),
      child: _StoryDetailContent(storyId: storyId),
    );
  }
}

class _StoryDetailContent extends StatefulWidget {
  final String storyId;
  const _StoryDetailContent({required this.storyId});

  @override
  State<_StoryDetailContent> createState() => _StoryDetailContentState();
}

class _StoryDetailContentState extends State<_StoryDetailContent> {
  bool _isLiked = false;
  int _extraLikes = 0;
  bool _isSaved = false;
  bool _isDescriptionExpanded = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: BoxDecoration(
          gradient: AppTheme.yellowOrangeGradient(),
        ),
        child: SafeArea(
          bottom: false,
          child: BlocBuilder<StoryDetailCubit, StoryDetailState>(
            builder: (context, state) {
              if (state is StoryDetailLoading || state is StoryDetailInitial) {
                return const LoadingMascot(message: 'Loading video...');
              }
              if (state is StoryDetailError) {
                return FunErrorState(
                  message: state.message,
                  onRetry: () =>
                      context.read<StoryDetailCubit>().loadStory(widget.storyId),
                );
              }
              if (state is StoryDetailLoaded) {
                return _buildContent(context, state.story, state.relatedStories);
              }
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
  }

  String? _s(dynamic v) => v is String && v.isNotEmpty ? v : null;
  int? _i(dynamic v) => v is int ? v : (v is num ? v.toInt() : null);

  void _toggleLike(BuildContext context) {
    setState(() {
      _isLiked = !_isLiked;
      _extraLikes += _isLiked ? 1 : -1;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_isLiked
            ? 'Added to your liked videos! ❤️'
            : 'Removed from liked videos'),
        duration: const Duration(seconds: 2),
        backgroundColor: _isLiked ? AppTheme.playfulRed : AppTheme.darkNavy,
      ),
    );
  }

  void _toggleSave(BuildContext context, String title) {
    setState(() {
      _isSaved = !_isSaved;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_isSaved
            ? 'Saved "$title" to your favorites! ⭐'
            : 'Removed from favorites'),
        duration: const Duration(seconds: 2),
        backgroundColor: _isSaved ? AppTheme.skyBlue : AppTheme.darkNavy,
      ),
    );
  }

  void _shareVideo(BuildContext context, String title) {
    Clipboard.setData(ClipboardData(
      text:
          'Watch "$title" on Bariisaa TV! https://naik.bariisaatv.com/storytelling/${widget.storyId}',
    ));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Video link copied to clipboard! 🔗'),
        backgroundColor: AppTheme.skyBlue,
        duration: Duration(seconds: 2),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    Map<String, dynamic> story,
    List<Map<String, dynamic>> relatedStories,
  ) {
    final title = _s(story['title']) ?? 'Untitled';
    final cover = _s(story['coverUrl']);
    final resolvedCover = cover != null ? AppConstants.resolveUrl(cover) : null;
    final videoId = _s(story['videoId']);
    final isLocked = story['isLocked'] == true;
    final category = _s(story['category']) ?? 'Stories';
    final ageGroup = _s(story['ageGroup']) ?? 'Ages 3-10';
    final duration = _i(story['durationSeconds']);
    final views = _i(story['viewCount']) ?? 150;
    final description = _s(story['description']);
    final posted = _s(story['postedAt']) ?? _s(story['createdAt']);
    final authorMap = story['author'] is Map<String, dynamic>
        ? story['author'] as Map<String, dynamic>
        : null;
    final authorName = _s(authorMap?['name']) ?? 'Bariisaa Kids Studio';
    final authorPhoto = _s(authorMap?['photoUrl']);

    final isDownloaded = videoId != null &&
        context.watch<OfflineCubit>().isDownloaded(videoId, 'video');

    return CustomScrollView(
      slivers: [
        // ── App bar: back + title + actions ──
        SliverAppBar(
          elevation: 0,
          pinned: true,
          automaticallyImplyLeading: false,
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          flexibleSpace: FlexibleSpaceBar(
            background: Container(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
              child: Row(
                children: [
                  KidsIconButton(
                    onTap: () => context.pop(),
                    child: const KidIcon(KidIcons.arrow_back_rounded,
                      color: AppTheme.darkNavy,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppStyles.baloo2(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.darkNavy,
                      ),
                    ),
                  ),
                  KidsIconButton(
                    onTap: () => _toggleSave(context, title),
                    child: KidIcon(_isSaved
                          ? KidIcons.bookmark_rounded
                          : KidIcons.bookmark_border_rounded,
                      color: _isSaved ? AppTheme.skyBlue : AppTheme.darkNavy,
                      size: 24,
                    ),
                  ),
                  if (!isLocked && videoId != null)
                    KidsIconButton(
                      onTap: () => _downloadVideo(
                        context,
                        story,
                        videoId,
                        title,
                        resolvedCover,
                      ),
                      child: KidIcon(isDownloaded
                            ? KidIcons.download_done_rounded
                            : KidIcons.download_rounded,
                        color: isDownloaded
                            ? AppTheme.mintGreen
                            : AppTheme.darkNavy,
                        size: 24,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),

        // ── Video player ──
        if (videoId != null)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _InlineStoryVideo(
                videoId: videoId,
                title: title,
                posterUrl: resolvedCover,
                showPlaceholder: true,
                onDownload: () => _downloadVideo(
                  context,
                  story,
                  videoId,
                  title,
                  resolvedCover,
                ),
                isDownloaded: isDownloaded,
              ),
            ),
          )
        else if (resolvedCover != null)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: CachedNetworkImage(
                    imageUrl: resolvedCover,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
          ),

        const SliverToBoxAdapter(child: SizedBox(height: 12)),

        // ── Content body ──
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title (large)
                Text(
                  title,
                  style: AppStyles.baloo2(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.darkNavy,
                    height: 1.2,
                  ),
                ),

                const SizedBox(height: 8),

                // Views, duration & quality pills
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const KidIcon(KidIcons.remove_red_eye_rounded,
                          size: 14,
                          color: AppTheme.silver,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _formatViews(views),
                          style: AppStyles.nunito(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.darkNavy,
                          ),
                        ),
                      ],
                    ),
                    if (duration != null && duration > 0)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const KidIcon(KidIcons.access_time_rounded,
                            size: 14,
                            color: AppTheme.silver,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _formatDuration(duration),
                            style: AppStyles.nunito(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.darkNavy,
                            ),
                          ),
                        ],
                      ),
                    _badgePill('🎬 1080p HD', AppTheme.skyBlue),
                    _badgePill('🌐 Afaan Oromoo', AppTheme.mintGreen),
                    _badgePill('👶 $ageGroup', AppTheme.softPurple),
                  ],
                ),

                const SizedBox(height: 14),

                // ── Interactive Action Bar (Directly below Title & Meta) ──
                if (!isLocked && videoId != null)
                  _buildActionBar(
                    context,
                    story,
                    videoId,
                    title,
                    resolvedCover,
                    isDownloaded,
                    views,
                  ),

                if (isLocked) ...[
                  const SizedBox(height: 14),
                  _lockedBanner(context),
                ],

                const SizedBox(height: 18),

                // ── 🛡️ Kid-Safe & Platform Highlights ──
                _buildSafetyAndQualityHighlights(),

                const SizedBox(height: 16),

                // ── 🌟 Educational Values & Themes ("What Kids Learn") ──
                _buildLearningThemesCard(category),

                const SizedBox(height: 16),

                // ── Description Card ──
                _buildDescriptionCard(description, isLocked),

                const SizedBox(height: 16),

                // ── 🎙️ Storyteller Profile ──
                _buildStorytellerCard(authorName, authorPhoto),

                const SizedBox(height: 16),

                // ── 👨‍👩‍👧‍👦 Parent & Child Moment Tip ──
                _buildParentalScreenTimeTip(),

                const SizedBox(height: 24),

                // ── 🎬 Related Videos / Next to Watch ──
                if (relatedStories.isNotEmpty) ...[
                  _buildRelatedStoriesSection(context, relatedStories),
                  const SizedBox(height: 24),
                ],
              ],
            ),
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 32)),
      ],
    );
  }

  /// Action bar: Like, Save, Share, Download.
  Widget _buildActionBar(
    BuildContext context,
    Map<String, dynamic> story,
    String videoId,
    String title,
    String? resolvedCover,
    bool isDownloaded,
    int views,
  ) {
    final likeCount = (views ~/ 3) + 12 + _extraLikes;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppTheme.darkNavy.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _actionButton(
            _isLiked ? KidIcons.favorite_rounded : KidIcons.favorite_border_rounded,
            _isLiked ? 'Liked ($likeCount)' : 'Like ($likeCount)',
            () => _toggleLike(context),
            buttonColor: _isLiked
                ? AppTheme.playfulRed.withValues(alpha: 0.15)
                : AppTheme.sunnyYellow.withValues(alpha: 0.3),
            iconColor: _isLiked ? AppTheme.playfulRed : AppTheme.deepNavy,
          ),
          _actionButton(
            _isSaved ? KidIcons.bookmark_rounded : KidIcons.bookmark_outline_rounded,
            _isSaved ? 'Saved' : 'Save',
            () => _toggleSave(context, title),
            buttonColor: _isSaved
                ? AppTheme.skyBlue.withValues(alpha: 0.15)
                : AppTheme.sunnyYellow.withValues(alpha: 0.3),
            iconColor: _isSaved ? AppTheme.skyBlue : AppTheme.deepNavy,
          ),
          _actionButton(
            KidIcons.share_rounded,
            'Share',
            () => _shareVideo(context, title),
            buttonColor: AppTheme.sunnyYellow.withValues(alpha: 0.3),
            iconColor: AppTheme.deepNavy,
          ),
          _actionButton(
            isDownloaded
                ? KidIcons.download_done_rounded
                : KidIcons.download_rounded,
            isDownloaded ? 'Downloaded' : 'Download',
            () => _downloadVideo(
              context,
              story,
              videoId,
              title,
              resolvedCover,
            ),
            buttonColor: isDownloaded
                ? AppTheme.mintGreen.withValues(alpha: 0.18)
                : AppTheme.sunnyYellow.withValues(alpha: 0.3),
            iconColor: isDownloaded ? AppTheme.mintGreen : AppTheme.deepNavy,
          ),
        ],
      ),
    );
  }

  /// 4 quick badge highlights verifying safety, quality, and kid friendliness.
  Widget _buildSafetyAndQualityHighlights() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppTheme.skyBlue.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _highlightTile('🛡️', '100% Safe', 'Kid-Verified'),
          _divider(),
          _highlightTile('🚫', 'Zero Ads', 'Distraction-Free'),
          _divider(),
          _highlightTile('📱', 'Offline Play', 'No Wi-Fi Needed'),
          _divider(),
          _highlightTile('⭐', 'Family', 'Approved'),
        ],
      ),
    );
  }

  Widget _divider() => Container(
        height: 28,
        width: 1,
        color: AppTheme.darkNavy.withValues(alpha: 0.08),
      );

  Widget _highlightTile(String emoji, String title, String subtitle) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(emoji, style: const TextStyle(fontSize: 18)),
        const SizedBox(height: 2),
        Text(
          title,
          style: AppStyles.nunito(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: AppTheme.darkNavy,
          ),
        ),
        Text(
          subtitle,
          style: AppStyles.nunito(
            fontSize: 9,
            fontWeight: FontWeight.w600,
            color: AppTheme.charcoal.withValues(alpha: 0.7),
          ),
        ),
      ],
    );
  }

  /// Educational takeaway themes and character morals.
  Widget _buildLearningThemesCard(String category) {
    final themes = [
      {'emoji': '🤝', 'label': 'Kindness & Helping', 'oromo': 'Gaarummaa'},
      {'emoji': '🦁', 'label': 'Courage & Bravery', 'oromo': 'Gootummaa'},
      {'emoji': '💡', 'label': 'Creative Thinking', 'oromo': 'Kalaqa'},
      {'emoji': '❤️', 'label': 'Family & Respect', 'oromo': 'Kabaja'},
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.sunnyYellow.withValues(alpha: 0.22),
            AppTheme.white,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppTheme.sunnyYellow.withValues(alpha: 0.4),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppTheme.sunnyYellow,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text('🌟', style: TextStyle(fontSize: 16)),
              ),
              const SizedBox(width: 10),
              Text(
                'What Kids Learn in This Video',
                style: AppStyles.baloo2(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.darkNavy,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: themes.map((t) {
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.darkNavy.withValues(alpha: 0.04),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(t['emoji']!, style: const TextStyle(fontSize: 14)),
                    const SizedBox(width: 6),
                    Text(
                      t['label']!,
                      style: AppStyles.nunito(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.darkNavy,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  /// Description card with Expand / Collapse toggle.
  Widget _buildDescriptionCard(String? description, bool isLocked) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppTheme.darkNavy.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Description & Story Overview',
                style: AppStyles.baloo2(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.darkNavy,
                ),
              ),
              const Spacer(),
              if (isLocked)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.deepNavy.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    '🔒 Premium',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.gold,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (description != null && description.isNotEmpty) ...[
            Text(
              description,
              maxLines: _isDescriptionExpanded ? null : 3,
              overflow: _isDescriptionExpanded
                  ? TextOverflow.visible
                  : TextOverflow.ellipsis,
              style: AppStyles.nunito(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppTheme.charcoal,
                height: 1.5,
              ),
            ),
            if (description.length > 120) ...[
              const SizedBox(height: 6),
              GestureDetector(
                onTap: () => setState(
                    () => _isDescriptionExpanded = !_isDescriptionExpanded),
                child: Text(
                  _isDescriptionExpanded ? 'Show Less ▲' : 'Show More ▼',
                  style: AppStyles.nunito(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.skyBlue,
                  ),
                ),
              ),
            ],
          ] else
            Text(
              'Enjoy this fun and inspiring story curated specially for kids on Bariisaa TV!',
              style: AppStyles.nunito(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.silver,
                height: 1.5,
              ),
            ),
        ],
      ),
    );
  }

  /// Storyteller / Narrator profile card.
  Widget _buildStorytellerCard(String name, String? photoUrl) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppTheme.darkNavy.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: photoUrl != null && photoUrl.isNotEmpty
                ? CachedNetworkImage(
                    imageUrl: AppConstants.resolveUrl(photoUrl),
                    width: 44,
                    height: 44,
                    fit: BoxFit.cover,
                    placeholder: (_, _) => Container(color: AppTheme.softGrey),
                    errorWidget: (_, _, _) => Container(
                      width: 44,
                      height: 44,
                      color: AppTheme.skyBlue.withValues(alpha: 0.15),
                      child: const Center(
                        child: Text('🎙️', style: TextStyle(fontSize: 22)),
                      ),
                    ),
                  )
                : Container(
                    width: 44,
                    height: 44,
                    color: AppTheme.skyBlue.withValues(alpha: 0.15),
                    child: const Center(
                      child: Text('🎙️', style: TextStyle(fontSize: 22)),
                    ),
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      name,
                      style: AppStyles.nunito(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.darkNavy,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const KidIcon(KidIcons.verified_rounded,
                      size: 15,
                      color: AppTheme.skyBlue,
                    ),
                  ],
                ),
                Text(
                  'Original Bariisaa TV Storyteller',
                  style: AppStyles.nunito(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.charcoal.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Gentle guidance for parents to engage with children.
  Widget _buildParentalScreenTimeTip() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.mintGreen.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.mintGreen.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('👨‍👩‍👧‍👦', style: TextStyle(fontSize: 24)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Parent & Child Moment',
                  style: AppStyles.baloo2(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.darkNavy,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'After watching, ask your child: "What was your favorite part of the story, and what would you do if you were in their shoes?"',
                  style: AppStyles.nunito(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.charcoal,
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

  /// Related stories carousel with thumbnails and direct tap-to-watch.
  Widget _buildRelatedStoriesSection(
    BuildContext context,
    List<Map<String, dynamic>> related,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text('🎬', style: TextStyle(fontSize: 20)),
            const SizedBox(width: 8),
            Text(
              'More Stories to Watch',
              style: AppStyles.baloo2(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppTheme.darkNavy,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 195,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: related.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, i) {
              final item = related[i];
              final id = _s(item['id']) ?? '';
              final title = _s(item['title']) ?? 'Untitled';
              final cover = _s(item['coverUrl']);
              final duration = _i(item['durationSeconds']);

              return GestureDetector(
                onTap: () {
                  if (id.isNotEmpty) {
                    context.pushReplacement(
                      AppRoutes.storyDetail.replaceFirst(':id', id),
                    );
                  }
                },
                child: Container(
                  width: 155,
                  decoration: BoxDecoration(
                    color: AppTheme.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.darkNavy.withValues(alpha: 0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(16),
                        ),
                        child: Stack(
                          children: [
                            AspectRatio(
                              aspectRatio: 16 / 10,
                              child: cover != null
                                  ? CachedNetworkImage(
                                      imageUrl: AppConstants.resolveUrl(cover),
                                      fit: BoxFit.cover,
                                      placeholder: (_, _) => Container(
                                        color: AppTheme.softGrey,
                                      ),
                                      errorWidget: (_, _, _) => Container(
                                        color: AppTheme.softPurple
                                            .withValues(alpha: 0.2),
                                        child: const Center(
                                          child: Text('🎬',
                                              style: TextStyle(fontSize: 24)),
                                        ),
                                      ),
                                    )
                                  : Container(
                                      color: AppTheme.softPurple
                                          .withValues(alpha: 0.2),
                                      child: const Center(
                                        child: Text('🎬',
                                            style: TextStyle(fontSize: 24)),
                                      ),
                                    ),
                            ),
                            if (duration != null && duration > 0)
                              Positioned(
                                bottom: 6,
                                right: 6,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.75),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    _formatDuration(duration),
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            const Positioned(
                              top: 6,
                              left: 6,
                              child: CircleAvatar(
                                radius: 12,
                                backgroundColor: Color(0x99000000),
                                child: KidIcon(KidIcons.play_arrow_rounded,
                                  size: 16,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppStyles.baloo2(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.darkNavy,
                            height: 1.15,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  /// Small badge pill.
  Widget _badgePill(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: color.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Text(
        text,
        style: AppStyles.nunito(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: AppTheme.darkNavy,
        ),
      ),
    );
  }

  /// Locked-content banner.
  Widget _lockedBanner(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppTheme.playfulRed.withValues(alpha: 0.25),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.playfulRed.withValues(alpha: 0.1),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppTheme.playfulRed.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const KidIcon(KidIcons.lock_outline_rounded,
              size: 28,
              color: AppTheme.playfulRed,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '🔒 Premium Content',
                  style: AppStyles.baloo2(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.darkNavy,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'This story is for Premium subscribers only.',
                  style: AppStyles.nunito(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.charcoal,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          ElevatedButton(
            onPressed: () => context.push(AppRoutes.paywall),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.gold,
              foregroundColor: AppTheme.deepNavy,
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            child: const Text(
              'Unlock',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _downloadVideo(
    BuildContext context,
    Map<String, dynamic> story,
    String videoId,
    String title,
    String? coverUrl,
  ) async {
    final offlineCubit = context.read<OfflineCubit>();
    if (offlineCubit.isDownloaded(videoId, 'video')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Video already downloaded for offline watching! ✅'),
          backgroundColor: AppTheme.mintGreen,
        ),
      );
      return;
    }
    try {
      final repo = getIt<MediaRepository>();
      final play = await repo.getVideoPlaybackUrl(videoId);
      final rawUrl = play['url'] as String;
      offlineCubit.startDownloadItem(
        id: videoId,
        title: title,
        coverUrl: coverUrl,
        type: 'video',
        fileUrl: rawUrl,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Downloading "$title"... 🎬📥'),
            backgroundColor: AppTheme.skyBlue,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Download failed: $e'),
            backgroundColor: AppTheme.playfulRed,
          ),
        );
      }
    }
  }

  /// Action button: icon + label, compact.
  Widget _actionButton(
    IconData icon,
    String label,
    VoidCallback onTap, {
    Color? buttonColor,
    Color? iconColor,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: buttonColor ?? AppTheme.sunnyYellow,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppTheme.textShadow,
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: KidIcon(icon,
              size: 22,
              color: iconColor ?? AppTheme.deepNavy,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: AppStyles.nunito(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: AppTheme.darkNavy,
            ),
          ),
        ],
      ),
    );
  }

  /// YouTube-style pill badge.
  Widget _pill(String label, Color background, Color foreground) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: background.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: AppStyles.nunito(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: foreground,
        ),
      ),
    );
  }

  /// Format view count like YouTube: 1.2K, 1.5M
  String _formatViews(int views) {
    if (views < 1000) return '$views views';
    if (views < 1000000) {
      final k = views / 1000;
      final s = k % 1 == 0 ? '${k.toInt()}K' : '${k.toStringAsFixed(1)}K';
      return '$s views';
    }
    final m = views / 1000000;
    final s = m % 1 == 0 ? '${m.toInt()}M' : '${m.toStringAsFixed(1)}M';
    return '$s views';
  }

  /// Format date string to relative (e.g. "2 days ago")
  String _formatDate(String iso) {
    try {
      final d = DateTime.parse(iso);
      final now = DateTime.now();
      final diff = now.difference(d);
      if (diff.inDays > 0) return '${diff.inDays}d ago';
      if (diff.inHours > 0) return '${diff.inHours}h ago';
      if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
      return 'just now';
    } catch (_) {
      return iso;
    }
  }

  String _formatDuration(int seconds) {
    if (seconds <= 0) return '';
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }
}

/// Inline story player: poster + play overlay that turns into a real
/// video surface with play/pause, seek slider, time labels, buffering
/// and a fullscreen button on the same detail screen.
///
/// CONSISTENT CONTROLLER LIFECYCLE
/// The [VideoPlayerController] is created exactly once on first load.
/// Subsequent calls to [_load] only toggle play/pause — never create a
/// new controller. This prevents the "Release → Init → Release → Init"
/// cycle that kills MediaCodec handlers on the emulator.
class _InlineStoryVideo extends StatefulWidget {
  final String? videoId;
  final String title;
  final String? posterUrl;
  final bool showPlaceholder;
  final VoidCallback? onDownload;
  final bool isDownloaded;

  const _InlineStoryVideo({
    required this.videoId,
    required this.title,
    this.posterUrl,
    this.showPlaceholder = false,
    this.onDownload,
    this.isDownloaded = false,
  });

  @override
  State<_InlineStoryVideo> createState() => _InlineStoryVideoState();
}

class _InlineStoryVideoState extends State<_InlineStoryVideo> {
  late final MediaRepository _repository = getIt<MediaRepository>();

  /// The single controller that owns the MediaCodec + video surface.
  /// Created exactly once on first load. Subsequent calls to _load() only
  /// toggle play/pause. The caller (YoutubeStylePlayer) owns disposal.
  VideoPlayerController? _controller;

  /// True after the controller has been initialized (even if it is
  /// currently disposed/restarting). Used to avoid re-creating the
  /// controller on a new _load() call.
  bool _controllerInitialized = false;

  bool _loading = false;
  bool _error = false;
  String _errorMessage = 'Failed to load video';

  @override
  void dispose() {
    // Dispose the controller when leaving the screen (including back button).
    // The controller is NOT restarted automatically — the next visit will
    // re-initialise it via _load().
    if (_controller != null) {
      _controller!.removeListener(_onControllerUpdate);
      _controller!.dispose();
      _controller = null;
    }
    _controllerInitialized = false;
    super.dispose();
  }

  /// Safely toggle play/pause. Used when the controller is already
  /// initialised (e.g. user taps the play button on the poster).
  void _togglePlay() {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;
    if (c.value.isPlaying) {
      c.pause();
    } else {
      c.play();
    }
  }

  /// Load the video URL and create/initialise the controller.
  ///
  /// The controller is created exactly once. If it already exists and is
  /// initialised, this method only toggles play/pause.
  Future<void> _load() async {
    if (_loading) return;

    // Already loaded: just toggle playback.
    if (_controller != null && _controllerInitialized) {
      _togglePlay();
      return;
    }

    if (_controllerInitialized) {
      // Controller exists but is null — it was disposed (e.g. screen exit).
      // Reset the flag so _load() can re-create it.
      _controllerInitialized = false;
    }

    setState(() {
      _loading = true;
      _error = false;
      _errorMessage = 'Failed to load video';
    });

    try {
      final offlinePath = await getIt<OfflineRepository>()
          .getLocalFilePath(widget.videoId!, 'video');
      VideoPlayerController controller;
      if (offlinePath != null && File(offlinePath).existsSync()) {
        controller = VideoPlayerController.file(File(offlinePath));
      } else {
        final play = await _repository.getVideoPlaybackUrl(widget.videoId!);
        // Rewrite http://localhost:3000 → platform base (10.0.2.2 on Android dev)
        // so local-storage playback works on the emulator; other URLs pass through.
        final url = AppConstants.resolveUrl(play['url'] as String);

        // ── URL protocol check ──
        if (url.startsWith('http://') &&
            !url.startsWith('http://localhost') &&
            !url.startsWith('http://10.0.2.2') &&
            !url.startsWith('http://127.0.0.1')) {
          if (!mounted) return;
          setState(() {
            _loading = false;
            _error = true;
            _errorMessage =
                'Insecure video URL. Use https or localhost. Got: $url';
          });
          return;
        }

        controller = VideoPlayerController.networkUrl(Uri.parse(url));
      }
      await controller.initialize();

      if (!mounted) {
        await controller.dispose();
        return;
      }

      // Remove any existing listener before replacing the controller.
      _controller?.removeListener(_onControllerUpdate);

      // Store the new controller — this is the single source of truth.
      _controller = controller;
      _controllerInitialized = true;

      controller.addListener(_onControllerUpdate);

      // Start playing immediately.
      controller.play();

      // Update UI.
      setState(() {
        _loading = false;
        _error = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = true;
        _errorMessage =
            e.toString().replaceFirst('Exception: ', 'Failed to load video: ');
      });
    }
  }

  /// Called when the controller's internal state changes.
  /// Updates the UI via setState (not via ValueListenableBuilder because
  /// we are inside a StatefulWidget, not a ValueListenableBuilder).
  void _onControllerUpdate() {
    if (!mounted) return;
    final v = _controller?.value;
    if (v == null) return;
    if (v.hasError && !_error) {
      setState(() {
        _error = true;
        _errorMessage = v.errorDescription ?? 'Playback error';
      });
      return;
    }
    if (!_loading) return;
    // Early exit if still loading — don't trigger UI update until ready.
    if (v.isPlaying && !v.isBuffering) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Loading state
    if (_loading) {
      return _frame(
        const Center(
          child: CircularProgressIndicator(color: AppTheme.gold),
        ),
      );
    }

    // Error state
    if (_error) {
      return _frame(
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const KidIcon(KidIcons.error_outline_rounded,
                color: AppTheme.playfulRed,
                size: 40,
              ),
              const SizedBox(height: 8),
              Text(
                _errorMessage,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppStyles.nunito(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _controllerInitialized ? _load : null,
                icon: const KidIcon(KidIcons.refresh_rounded, size: 18),
                label: const Text('Retry'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.gold,
                  foregroundColor: AppTheme.darkText,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Ready state — show the video player
    final controller = _controller;
    if (controller == null || !_controllerInitialized) {
      return widget.showPlaceholder ? _poster() : const SizedBox.shrink();
    }

    // Use ValueListenableBuilder to ensure the play/pause button
    // and progress bar update correctly when the controller's state changes.
    return ValueListenableBuilder<bool>(
      valueListenable: _getPlayStateNotifier(),
      builder: (context, isPlaying, _) {
        return _player(isPlaying);
      },
    );
  }

  /// A ValueNotifier that mirrors the controller's isPlaying state.
  /// Used by the parent _player() widget for the play/pause button.
  ValueNotifier<bool> _getPlayStateNotifier() {
    // Lazy create the notifier
    return _playStateNotifier ??=
        ValueNotifier<bool>(_controller?.value.isPlaying ?? false);
  }

  ValueNotifier<bool>? _playStateNotifier;

  /// Build the video player with the given play state.
  Widget _player(bool isPlaying) {
    // The YoutubeStylePlayer uses its own _isPlaying ValueNotifier
    // (updated by the controller listener) for the play/pause button.
    // isPlaying is passed via ValueListenableBuilder to keep UI in sync.
    return YoutubeStylePlayer(
      controller: _controller!,
      onDownload: widget.onDownload,
      isDownloaded: widget.isDownloaded,
    );
  }

  /// Wrap child with a dark-bleed frame (16:9, rounded corners).
  Widget _frame(Widget child) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: Container(
          color: AppTheme.darkNavy,
          child: child,
        ),
      ),
    );
  }

  /// Show the video poster (cover image + play overlay).
  Widget _poster() {
    final poster = widget.posterUrl;
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (poster != null)
              CachedNetworkImage(
                imageUrl: poster,
                fit: BoxFit.cover,
                fadeInDuration: Duration.zero,
                fadeOutDuration: Duration.zero,
                errorWidget: (_, _, _) => _posterFallback(),
              )
            else
              _posterFallback(),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black26,
                    Colors.black54,
                  ],
                ),
              ),
            ),
            Center(
              child: KidsIconButton(
                onTap: _load,
                glowColor: AppTheme.gold,
                child: const KidIcon(KidIcons.play_circle_fill_rounded,
                  color: Colors.white,
                  size: 68,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _posterFallback() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppTheme.sunnyYellow, AppTheme.skyBlue],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: const Center(
        child: Text('🎬', style: TextStyle(fontSize: 48)),
      ),
    );
  }
}


