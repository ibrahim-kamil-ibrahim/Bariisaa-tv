import 'package:naik_mobile/shared/icons/kid_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:naik_mobile/shared/styles.dart';
import '../../../core/navigation/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../core/constants/app_constants.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../../shared/widgets/content_cards.dart';
import '../../../features/auth/presentation/auth_guard.dart';
import '../presentation/music_cubit.dart';
import '../domain/music_state.dart';

enum _AnasheedMediaTab { audio, video }

class MusicScreen extends StatefulWidget {
  const MusicScreen({super.key});

  @override
  State<MusicScreen> createState() => _MusicScreenState();
}

class _MusicScreenState extends State<MusicScreen> {
  _AnasheedMediaTab _mediaTab = _AnasheedMediaTab.audio;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final cubit = context.read<MusicCubit>();
      if (cubit.state is MusicInitial) {
        cubit.loadMusic();
      }
    });
  }

  bool _isVideoTrack(Map<String, dynamic> track) {
    final videoUrl = track['videoUrl'] as String?;
    final videoId = track['videoId'] as String?;
    final mediaType = (track['mediaType'] as String?)?.toLowerCase();
    final type = (track['type'] as String?)?.toLowerCase();
    return (videoUrl != null && videoUrl.isNotEmpty) ||
        (videoId != null && videoId.isNotEmpty) ||
        mediaType == 'video' ||
        type == 'video';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: BariisaaAppBar(
        calm: true,
        title: 'Anasheed',
      ),
      body: BlocBuilder<MusicCubit, MusicState>(
          builder: (context, state) {
            if (state is MusicLoading) {
              return _buildShimmer();
            }
            if (state is MusicError) {
              return FunErrorState(
                message: state.message,
                onRetry: () => context.read<MusicCubit>().loadMusic(),
              );
            }
            if (state is MusicLoaded) {
              if (state.music.isEmpty && state.genres.isEmpty) {
                return const FunEmptyState(
                  emoji: '🎵',
                  title: 'No Anasheed Yet',
                  subtitle: 'Anasheed audio and video will appear here once added.',
                );
              }
              return _buildContent(context, state);
            }
            return const SizedBox.shrink();
          },
      ),
      bottomNavigationBar: const MainBottomNav(currentIndex: 1),
    );
  }

  Widget _buildShimmer() {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.62,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: 6,
      itemBuilder: (_, _) => const ContentCardSkeleton(),
    );
  }

  Widget _buildContent(BuildContext context, MusicLoaded state) {
    final isVideoTab = _mediaTab == _AnasheedMediaTab.video;
    final featured = state.featured
        .where((t) => isVideoTab ? _isVideoTrack(t) : !_isVideoTrack(t))
        .toList();
    final baseTracks = state.selectedGenre != null
        ? state.filteredMusic
        : state.music;
    final allTracks = baseTracks
        .where((t) => isVideoTab ? _isVideoTrack(t) : !_isVideoTrack(t))
        .toList();

    return RefreshIndicator(
      onRefresh: () async => context.read<MusicCubit>().loadMusic(),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: _buildMediaTabs(),
            ),
          ),

          // Genre filter chips
          if (state.genres.isNotEmpty)
            SliverToBoxAdapter(
              child: SizedBox(
                height: 48,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: state.genres.length + 1,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      final selected = state.selectedGenre == null;
                      return GestureDetector(
                        onTap: () =>
                            context.read<MusicCubit>().selectGenre(null),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppTheme.skyBlue
                                : AppTheme.white,
                            borderRadius: BorderRadius.circular(
                              AppTheme.chipRadius,
                            ),
                          ),
                          child: Text(
                            'All',
                            style: AppStyles.nunito(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: selected
                                  ? AppTheme.white
                                  : AppTheme.darkText,
                            ),
                          ),
                        ),
                      );
                    }
                    final genre = state.genres[index - 1];
                    final name = genre['name'] as String? ?? '';
                    final selected = state.selectedGenre == name;
                    return GestureDetector(
                      onTap: () =>
                          context.read<MusicCubit>().selectGenre(name),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: selected ? AppTheme.skyBlue : AppTheme.white,
                          borderRadius: BorderRadius.circular(
                            AppTheme.chipRadius,
                          ),
                        ),
                        child: Text(
                          name,
                          style: AppStyles.nunito(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color:
                                selected ? AppTheme.white : AppTheme.darkText,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),

          const SliverToBoxAdapter(child: SizedBox(height: 12)),

          // Featured section
          if (featured.isNotEmpty && state.selectedGenre == null) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    const Text('⭐', style: TextStyle(fontSize: 20)),
                    const SizedBox(width: 8),
                    Text(
                      'Featured',
                      style: AppStyles.baloo2(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.darkNavy,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 10)),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 200,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: featured.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 14),
                  itemBuilder: (context, index) =>
                      _featuredCard(context, featured[index], featured, index),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 20)),
          ],

          // All Tracks header
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Text(isVideoTab ? '🎬' : '🎵', style: const TextStyle(fontSize: 20)),
                  const SizedBox(width: 8),
                  Text(
                    state.selectedGenre != null
                        ? '${state.selectedGenre}'
                        : (isVideoTab ? 'Anasheed Video' : 'Anasheed Audio'),
                    style: AppStyles.baloo2(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.darkNavy,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${allTracks.length} ${allTracks.length == 1 ? 'track' : 'tracks'}',
                    style: AppStyles.nunito(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.charcoal,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 10)),

          // Track list
          if (allTracks.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: FunEmptyState(
                  emoji: isVideoTab ? '🎬' : '🎵',
                  title: isVideoTab ? 'No Anasheed Video Yet' : 'No Anasheed Audio Found',
                  subtitle: state.selectedGenre != null
                      ? 'Try a different genre'
                      : (isVideoTab
                          ? 'Anasheed music videos will appear here once added.'
                          : 'Anasheed audio tracks will appear here once added.'),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) => _musicTile(
                    context,
                    allTracks[index],
                    allTracks,
                    index,
                  ),
                  childCount: allTracks.length,
                ),
              ),
            ),

          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }

  Widget _featuredCard(
    BuildContext context,
    Map<String, dynamic> track,
    List<Map<String, dynamic>> playlist,
    int index,
  ) {
    final title = track['title'] as String? ?? 'Untitled';
    final artist = track['artist'] as String?;
    final coverUrl = track['coverUrl'] as String?;
    final resolvedCover =
        coverUrl != null ? AppConstants.resolveUrl(coverUrl) : null;
    final genre = track['genre'] as String?;
    final duration = _formatDuration(track['durationSeconds'] as int? ?? 0);
    final isLocked = track['isLocked'] as bool? ?? false;

    return GestureDetector(
      onTap: () => _openPlayer(context, track, playlist, index),
      child: Container(
        width: 300,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: CalmTokens.ink.withValues(alpha: 0.06),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
            ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (resolvedCover != null)
                CachedNetworkImage(
                  imageUrl: resolvedCover,
                  fit: BoxFit.cover,
                  memCacheWidth: 600,
                  memCacheHeight: 400,
                  placeholder: (_, _) => Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppTheme.darkNavy, AppTheme.deepNavy],
                      ),
                    ),
                  ),
                  errorWidget: (_, _, _) => _featuredFallback(),
                )
              else
                _featuredFallback(),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.transparent,
                      Color(0xCC1F2A4A),
                    ],
                    stops: [0.3, 0.7, 1.0],
                  ),
                ),
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 16,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isLocked)
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.deepNavy.withValues(alpha: 0.8),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const KidIcon(KidIcons.workspace_premium_rounded,
                              size: 12,
                              color: AppTheme.gold,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              'PREMIUM',
                              style: AppStyles.nunito(
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.gold,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (genre != null && genre.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.gold,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          genre.toUpperCase(),
                          style: AppStyles.nunito(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.deepNavy,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    Text(
                      title,
                      style: AppStyles.baloo2(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.white,
                        height: 1.1,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (artist != null && artist.isNotEmpty) ...[
                          Expanded(
                            child: Text(
                              artist,
                              style: AppStyles.nunito(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color:
                                    AppTheme.white.withValues(alpha: 0.85),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                        if (duration.isNotEmpty) ...[
                          Text(
                            duration,
                            style: AppStyles.nunito(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color:
                                  AppTheme.white.withValues(alpha: 0.7),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              Positioned(
                top: 12,
                right: 12,
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppTheme.gold,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.gold.withValues(alpha: 0.4),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: const KidIcon(KidIcons.play_arrow_rounded,
                    size: 26,
                    color: AppTheme.deepNavy,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _featuredFallback() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppTheme.sunnyYellow, AppTheme.skyBlue],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: const Center(
        child: KidIcon(KidIcons.music_note, size: 64, color: AppTheme.white),
      ),
    );
  }

  Widget _musicTile(
    BuildContext context,
    Map<String, dynamic> track,
    List<Map<String, dynamic>> playlist,
    int index,
  ) {
    final title = track['title'] as String? ?? 'Untitled';
    final artist = track['artist'] as String?;
    final coverUrl = track['coverUrl'] as String?;
    final resolvedCover =
        coverUrl != null ? AppConstants.resolveUrl(coverUrl) : null;
    final genre = track['genre'] as String?;
    final duration = _formatDuration(track['durationSeconds'] as int? ?? 0);
    final playCount = track['playCount'] as int? ?? 0;
    final isLocked = track['isLocked'] as bool? ?? false;

    return GestureDetector(
      onTap: () => _openPlayer(context, track, playlist, index),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppTheme.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isLocked
                ? AppTheme.gold.withValues(alpha: 0.45)
                : AppTheme.skyBlue.withValues(alpha: 0.12),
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
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                width: 60,
                height: 60,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    resolvedCover != null
                    ? CachedNetworkImage(
                        imageUrl: resolvedCover,
                        fit: BoxFit.cover,
                        memCacheWidth: 120,
                        memCacheHeight: 120,
                        placeholder: (_, _) => Container(
                          color: AppTheme.skyBlueLight,
                          child: const KidIcon(KidIcons.music_note,
                            size: 28,
                            color: AppTheme.white,
                          ),
                        ),
                        errorWidget: (_, _, _) => Container(
                          color: AppTheme.skyBlueLight,
                          child: const KidIcon(KidIcons.music_note,
                            size: 28,
                            color: AppTheme.white,
                          ),
                        ),
                      )
                    : Container(
                        color: AppTheme.skyBlueLight,
                        child: const KidIcon(KidIcons.music_note,
                          size: 28,
                          color: AppTheme.white,
                        ),
                      ),
                    if (isLocked)
                      Container(
                        decoration: BoxDecoration(
                          color: AppTheme.deepNavy.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Center(
                          child: KidIcon(KidIcons.lock_rounded,
                            size: 22,
                            color: AppTheme.gold,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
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
                  if (isLocked) ...[
                    const SizedBox(height: 2),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        KidIcon(KidIcons.workspace_premium_rounded,
                          size: 12,
                          color: AppTheme.gold,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          'PREMIUM',
                          style: AppStyles.nunito(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.gold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 2),
                  if (artist != null && artist.isNotEmpty)
                    Text(
                      artist,
                      style: AppStyles.nunito(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.charcoal.withValues(alpha: 0.7),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      if (genre != null && genre.isNotEmpty) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.skyBlue.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            genre,
                            style: AppStyles.nunito(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.skyBlue,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      if (duration.isNotEmpty) ...[
                        KidIcon(KidIcons.schedule_rounded,
                          size: 12,
                          color: AppTheme.charcoal.withValues(alpha: 0.5),
                        ),
                        const SizedBox(width: 3),
                        Text(
                          duration,
                          style: AppStyles.nunito(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.charcoal.withValues(alpha: 0.6),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      if (playCount > 0) ...[
                        KidIcon(KidIcons.play_circle_outline_rounded,
                          size: 12,
                          color: AppTheme.charcoal.withValues(alpha: 0.5),
                        ),
                        const SizedBox(width: 3),
                        Text(
                          '$playCount',
                          style: AppStyles.nunito(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.charcoal.withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            GestureDetector(
              onTap: () => _openPlayer(context, track, playlist, index),
              child: Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                  color: AppTheme.sunnyYellow,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x33F0C040),
                      blurRadius: 8,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: const KidIcon(KidIcons.play_arrow_rounded,
                  size: 24,
                  color: AppTheme.deepNavy,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMediaTabs() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: CalmTokens.ink.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _mediaTabChip(
              label: 'Anasheed Audio',
              icon: KidIcons.music_note,
              selected: _mediaTab == _AnasheedMediaTab.audio,
              onTap: () => setState(() => _mediaTab = _AnasheedMediaTab.audio),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _mediaTabChip(
              label: 'Anasheed Video',
              icon: KidIcons.play_circle_outline_rounded,
              selected: _mediaTab == _AnasheedMediaTab.video,
              onTap: () => setState(() => _mediaTab = _AnasheedMediaTab.video),
            ),
          ),
        ],
      ),
    );
  }

  Widget _mediaTabChip({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? AppTheme.sunnyYellow : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            KidIcon(
              icon,
              size: 18,
              color: selected ? AppTheme.deepNavy : AppTheme.charcoal,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: AppStyles.nunito(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: selected ? AppTheme.deepNavy : AppTheme.charcoal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openPlayer(
    BuildContext context,
    Map<String, dynamic> track,
    List<Map<String, dynamic>> playlist,
    int index,
  ) async {
    final id = track['id'] as String?;
    if (id == null) return;
    final signedIn = await requireAuthentication(context);
    if (!signedIn || !context.mounted) return;
    final isLocked = track['isLocked'] as bool? ?? false;
    if (isLocked) {
      context.push(AppRoutes.paywall);
      return;
    }
    final videoId = track['videoId'] as String?;
    final videoUrl = track['videoUrl'] as String?;
    if (_isVideoTrack(track)) {
      if (videoId != null && videoId.isNotEmpty) {
        context.push(
          AppRoutes.videoPlayer.replaceFirst(':id', videoId),
          extra: {
            'title': track['title'] ?? 'Anasheed Video',
            'thumbnailUrl': track['coverUrl'],
          },
        );
        return;
      }
      if (videoUrl != null && videoUrl.isNotEmpty) {
        context.push(
          AppRoutes.videoPlayer.replaceFirst(':id', id),
          extra: {
            'title': track['title'] ?? 'Anasheed Video',
            'thumbnailUrl': track['coverUrl'],
            'videoUrl': videoUrl,
          },
        );
        return;
      }
    }
    context.push(
      AppRoutes.musicPlayer,
      extra: {...track, 'playlist': playlist, 'index': index},
    );
  }

  String _formatDuration(int seconds) {
    if (seconds <= 0) return '';
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }
}
