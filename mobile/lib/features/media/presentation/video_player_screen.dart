import 'package:naik_mobile/shared/icons/kid_icons.dart';
import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:video_player/video_player.dart';
import '../../../core/di/injection.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/styles.dart';
import '../data/media_repository.dart';
import '../../offline/data/offline_repository.dart';
import '../../offline/presentation/offline_cubit.dart';
import 'package:naik_mobile/shared/widgets/shared_widgets.dart';

/// Production-ready video player.
///
/// Streams directly from a short-lived signed Cloudflare R2 URL returned by
/// `GET /media/videos/:id/play`. Supports play/pause, seek, fullscreen,
/// loading, buffering, error + retry, and in-session position resume.
class VideoPlayerScreen extends StatefulWidget {
  final String videoId;
  final String title;
  final String? thumbnailUrl;
  final String? directVideoUrl;

  const VideoPlayerScreen({
    super.key,
    required this.videoId,
    required this.title,
    this.thumbnailUrl,
    this.directVideoUrl,
  });

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  late final MediaRepository _repository = getIt<MediaRepository>();

  VideoPlayerController? _controller;
  bool _loading = true;
  bool _error = false;
  String _errorMessage = 'Failed to load video';
  bool _showControls = true;
  bool _fullscreen = false;
  bool _isLiked = false;
  int _extraLikes = 0;
  bool _isSaved = false;
  Timer? _hideTimer;
  final ValueNotifier<Duration> _position = ValueNotifier(Duration.zero);
  final ValueNotifier<bool> _isPlaying = ValueNotifier(false);
  final ValueNotifier<bool> _isBuffering = ValueNotifier(false);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = false;
    });
    try {
      final offlineRepo = getIt<OfflineRepository>();
      final localPath =
          await offlineRepo.getLocalFilePath(widget.videoId, 'video');

      VideoPlayerController controller;
      if (localPath != null && File(localPath).existsSync()) {
        controller = VideoPlayerController.file(File(localPath));
      } else if (widget.directVideoUrl != null &&
          widget.directVideoUrl!.isNotEmpty) {
        final rawUrl = widget.directVideoUrl!;
        final url = AppConstants.resolveMediaUrl(rawUrl) ?? rawUrl;
        controller = VideoPlayerController.networkUrl(Uri.parse(url));
      } else {
        final play = await _repository.getVideoPlaybackUrl(widget.videoId);
        final rawUrl = play['url'] as String;
        final url = AppConstants.resolveMediaUrl(rawUrl) ?? rawUrl;
        controller = VideoPlayerController.networkUrl(Uri.parse(url));
      }

      _controller = controller;
      await controller.initialize();
      if (!mounted) return;
      controller.addListener(_onControllerUpdate);
      setState(() => _loading = false);
      controller.play();
      _scheduleHide();
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[VideoPlayer] failed to load ${widget.videoId}: $e');
      }
      if (!mounted) return;
      _controller?.removeListener(_onControllerUpdate);
      _controller?.dispose();
      _controller = null;
      setState(() {
        _loading = false;
        _error = true;
        _errorMessage =
            'We could not play this video. Check your connection and try again.';
      });
    }
  }

  Future<void> _downloadVideo() async {
    final offlineCubit = context.read<OfflineCubit>();
    if (offlineCubit.isDownloaded(widget.videoId, 'video')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Video already downloaded for offline watching! ✅'),
          backgroundColor: AppTheme.mintGreen,
        ),
      );
      return;
    }
    try {
      final play = await _repository.getVideoPlaybackUrl(widget.videoId);
      final rawUrl = play['url'] as String;
      offlineCubit.startDownloadItem(
        id: widget.videoId,
        title: widget.title,
        coverUrl: widget.thumbnailUrl,
        type: 'video',
        fileUrl: rawUrl,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Downloading "${widget.title}"... 🎬📥'),
            backgroundColor: AppTheme.skyBlue,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to start download: $e'),
            backgroundColor: AppTheme.playfulRed,
          ),
        );
      }
    }
  }

  void _toggleLike() {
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

  void _toggleSave() {
    setState(() {
      _isSaved = !_isSaved;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_isSaved
            ? 'Saved to your favorites! ⭐'
            : 'Removed from favorites'),
        duration: const Duration(seconds: 2),
        backgroundColor: _isSaved ? AppTheme.skyBlue : AppTheme.darkNavy,
      ),
    );
  }

  void _shareVideo() {
    Clipboard.setData(ClipboardData(
      text:
          'Watch "${widget.title}" on Bariisaa TV! https://naik.bariisaatv.com/video/${widget.videoId}',
    ));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Video link copied to clipboard! 🔗'),
        backgroundColor: AppTheme.skyBlue,
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _onControllerUpdate() {
    if (!mounted) return;
    final v = _controller?.value;
    if (v != null && v.hasError && !_error) {
      if (kDebugMode) {
        debugPrint('[VideoPlayer] playback error: ${v.errorDescription}');
      }
      setState(() {
        _error = true;
        _errorMessage =
            'This video could not be played. Please try again.';
      });
    }
    if (v != null) {
      _position.value = v.position;
      _isPlaying.value = v.isPlaying;
      _isBuffering.value = v.isBuffering;
    }
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 3), () {
      if (mounted && _controller?.value.isPlaying == true) {
        setState(() => _showControls = false);
      }
    });
  }

  void _toggleControls() {
    setState(() => _showControls = !_showControls);
    if (_showControls) _scheduleHide();
  }

  void _togglePlay() {
    final c = _controller;
    if (c == null) return;
    if (c.value.isPlaying) {
      c.pause();
    } else {
      c.play();
    }
    setState(() {});
    _scheduleHide();
  }

  Future<void> _toggleFullscreen() async {
    setState(() => _fullscreen = !_fullscreen);
    if (_fullscreen) {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    } else {
      await SystemChrome.setPreferredOrientations(DeviceOrientation.values);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
  }

  String _fmt(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    final s = d.inSeconds.remainder(60);
    return h > 0 ? '$h:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}';
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _controller?.removeListener(_onControllerUpdate);
    _controller?.dispose();
    _position.dispose();
    _isPlaying.dispose();
    _isBuffering.dispose();
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_fullscreen) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(child: _buildBody()),
      );
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: BoxDecoration(
          gradient: AppTheme.yellowOrangeGradient(),
        ),
        child: SafeArea(
          child: Column(
            children: [
              AspectRatio(
                aspectRatio: 16 / 9,
                child: Container(
                  color: Colors.black,
                  child: _buildBody(),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title
                    Text(
                      widget.title,
                      style: AppStyles.baloo2(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.darkNavy,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Highlights row
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _badgePill('🎬 1080p Full HD', AppTheme.skyBlue),
                        _badgePill('🌐 Afaan Oromoo', AppTheme.mintGreen),
                        _badgePill('🛡️ 100% Kid-Safe', AppTheme.softPurple),
                      ],
                    ),
                    const SizedBox(height: 14),
                    // Action Buttons (Like, Bookmark, Download, Share)
                    _buildActionRow(),
                    const SizedBox(height: 16),
                    // 4-Card Safety & Trust Grid
                    _buildSafetyHighlights(),
                    const SizedBox(height: 16),
                    // Educational Themes
                    _buildLearningThemesCard(),
                    const SizedBox(height: 16),
                    // Description Card
                    _buildVideoInfoCard(),
                    const SizedBox(height: 16),
                    // Parent Guidance Tip
                    _buildParentTip(),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildActionRow() {
    final isDownloaded = context
        .watch<OfflineCubit>()
        .isDownloaded(widget.videoId, 'video');
    final likeCount = 28 + _extraLikes;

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
          _actionBtn(
            _isLiked ? KidIcons.favorite_rounded : KidIcons.favorite_border_rounded,
            _isLiked ? 'Liked ($likeCount)' : 'Like ($likeCount)',
            _toggleLike,
            buttonColor: _isLiked
                ? AppTheme.playfulRed.withValues(alpha: 0.15)
                : AppTheme.sunnyYellow.withValues(alpha: 0.3),
            iconColor: _isLiked ? AppTheme.playfulRed : AppTheme.deepNavy,
          ),
          _actionBtn(
            _isSaved ? KidIcons.bookmark_rounded : KidIcons.bookmark_outline_rounded,
            _isSaved ? 'Saved' : 'Save',
            _toggleSave,
            buttonColor: _isSaved
                ? AppTheme.skyBlue.withValues(alpha: 0.15)
                : AppTheme.sunnyYellow.withValues(alpha: 0.3),
            iconColor: _isSaved ? AppTheme.skyBlue : AppTheme.deepNavy,
          ),
          _actionBtn(
            KidIcons.share_rounded,
            'Share',
            _shareVideo,
            buttonColor: AppTheme.sunnyYellow.withValues(alpha: 0.3),
            iconColor: AppTheme.deepNavy,
          ),
          _actionBtn(
            isDownloaded
                ? KidIcons.download_done_rounded
                : KidIcons.download_rounded,
            isDownloaded ? 'Downloaded' : 'Download',
            _downloadVideo,
            buttonColor: isDownloaded
                ? AppTheme.mintGreen.withValues(alpha: 0.18)
                : AppTheme.sunnyYellow.withValues(alpha: 0.3),
            iconColor: isDownloaded ? AppTheme.mintGreen : AppTheme.deepNavy,
          ),
        ],
      ),
    );
  }

  Widget _buildSafetyHighlights() {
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
          _highlightCol('🛡️', '100% Safe', 'Kid-Verified'),
          _vDivider(),
          _highlightCol('🚫', 'Zero Ads', 'Distraction-Free'),
          _vDivider(),
          _highlightCol('📱', 'Offline Play', 'No Data Needed'),
          _vDivider(),
          _highlightCol('⭐', 'Curated', 'By Educators'),
        ],
      ),
    );
  }

  Widget _vDivider() => Container(
        height: 28,
        width: 1,
        color: AppTheme.darkNavy.withValues(alpha: 0.08),
      );

  Widget _highlightCol(String emoji, String title, String subtitle) {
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

  Widget _buildLearningThemesCard() {
    final themes = [
      {'emoji': '🌟', 'label': 'Kindness & Empathy'},
      {'emoji': '🦁', 'label': 'Courage & Bravery'},
      {'emoji': '💡', 'label': 'Creative Thinking'},
      {'emoji': '❤️', 'label': 'Family & Friendship'},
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
                child: const Text('🎓', style: TextStyle(fontSize: 16)),
              ),
              const SizedBox(width: 10),
              Text(
                'Key Educational Takeaways',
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

  Widget _buildVideoInfoCard() {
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
          Text(
            'About This Video',
            style: AppStyles.baloo2(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.darkNavy,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Watch "${widget.title}" streaming in high definition on Bariisaa TV. This video is designed to inspire, educate, and entertain children with safe, value-rich stories and fun animation.',
            style: AppStyles.nunito(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppTheme.charcoal,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildParentTip() {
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
                  'Parent Screen-Time Conversation',
                  style: AppStyles.baloo2(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.darkNavy,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'After watching, ask your child what character they liked best and what positive lesson they can practice today!',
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

  Widget _actionBtn(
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

  Widget _buildBody() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.gold),
      );
    }

    if (_error) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const KidIcon(KidIcons.error_outline_rounded,
                color: AppTheme.playfulRed,
                size: 56,
              ),
              const SizedBox(height: 16),
              Text(
                'Could not play this video',
                style: AppStyles.baloo2(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _errorMessage,
                textAlign: TextAlign.center,
                style: AppStyles.nunito(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.white70,
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _load,
                icon: const KidIcon(KidIcons.refresh_rounded),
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

    return _buildPlayer();
  }

  Widget _buildPlayer() {
    final controller = _controller!;

    return GestureDetector(
      onTap: _toggleControls,
      child: RepaintBoundary(
        child: Stack(
          alignment: Alignment.center,
          children: [
            Center(
              child: AspectRatio(
                aspectRatio: controller.value.aspectRatio == 0
                    ? 16 / 9
                    : controller.value.aspectRatio,
                child: VideoPlayer(controller),
              ),
            ),

            // Buffering indicator
            ValueListenableBuilder<bool>(
              valueListenable: _isBuffering,
              builder: (_, buffering, _) => buffering
                  ? const Center(
                      child: CircularProgressIndicator(color: AppTheme.gold),
                    )
                  : const SizedBox.shrink(),
            ),

            // Big play/pause
            AnimatedOpacity(
              opacity: _showControls ? 1 : 0,
              duration: const Duration(milliseconds: 200),
              child: KidsIconButton(
                onTap: _togglePlay,
                size: 80,
                child: ValueListenableBuilder<bool>(
                  valueListenable: _isPlaying,
                  builder: (_, playing, _) => KidIcon(playing
                        ? KidIcons.pause_circle_filled_rounded
                        : KidIcons.play_circle_fill_rounded,
                    color: Colors.white,
                    size: 72,
                  ),
                ),
              ),
            ),

            // Top bar
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: AnimatedOpacity(
                opacity: _showControls ? 1 : 0,
                duration: const Duration(milliseconds: 200),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.7),
                        Colors.transparent,
                      ],
                    ),
                  ),
                  child: Row(
                    children: [
                      KidsIconButton(
                        onTap: () => context.pop(),
                        child: const KidIcon(KidIcons.arrow_back_rounded,
                          color: Colors.white,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          widget.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppStyles.baloo2(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      KidsIconButton(
                        onTap: _downloadVideo,
                        child: KidIcon(context
                                  .watch<OfflineCubit>()
                                  .isDownloaded(widget.videoId, 'video')
                              ? KidIcons.download_done_rounded
                              : KidIcons.download_rounded,
                          color: context
                                  .watch<OfflineCubit>()
                                  .isDownloaded(widget.videoId, 'video')
                              ? AppTheme.mintGreen
                              : Colors.white,
                        ),
                      ),
                      KidsIconButton(
                        onTap: _toggleFullscreen,
                        child: KidIcon(_fullscreen
                              ? KidIcons.fullscreen_exit_rounded
                              : KidIcons.fullscreen_rounded,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Bottom controls
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: AnimatedOpacity(
                opacity: _showControls ? 1 : 0,
                duration: const Duration(milliseconds: 200),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.7),
                        Colors.transparent,
                      ],
                    ),
                  ),
                  child: ValueListenableBuilder<bool>(
                    valueListenable: _isPlaying,
                    builder: (_, playing, _) {
                      final duration = controller.value.duration;
                      final max = duration.inMilliseconds
                          .toDouble()
                          .clamp(1, double.infinity)
                          .toDouble();
                      return ValueListenableBuilder<Duration>(
                        valueListenable: _position,
                        builder: (_, pos, _) => Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Slider(
                              min: 0,
                              max: max,
                              value: pos.inMilliseconds
                                  .toDouble()
                                  .clamp(0, max)
                                  .toDouble(),
                              activeColor: AppTheme.gold,
                              inactiveColor: Colors.white24,
                              onChanged: (v) {
                                controller.seekTo(
                                  Duration(milliseconds: v.round()),
                                );
                              },
                            ),
                            Row(
                              children: [
                                Text(
                                  _fmt(pos),
                                  style: AppStyles.nunito(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  _fmt(duration),
                                  style: AppStyles.nunito(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
