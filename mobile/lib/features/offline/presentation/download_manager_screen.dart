import 'package:naik_mobile/shared/icons/app_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import 'package:naik_mobile/shared/styles.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/navigation/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../../shared/animations/animated_widgets.dart';
import '../../../shared/models/models.dart';
import '../presentation/offline_cubit.dart';
import '../domain/offline_state.dart';

class DownloadManagerScreen extends StatefulWidget {
  const DownloadManagerScreen({super.key});

  @override
  State<DownloadManagerScreen> createState() => _DownloadManagerScreenState();
}

class _DownloadManagerScreenState extends State<DownloadManagerScreen> {
  String _selectedFilter = 'all';

  @override
  void initState() {
    super.initState();
    context.read<OfflineCubit>().loadDownloads();
  }

  List<DownloadItemModel> _filterDownloads(List<DownloadItemModel> downloads) {
    if (_selectedFilter == 'books') {
      return downloads
          .where((d) => d.type == 'pdf' || d.type == 'audio')
          .toList();
    }
    if (_selectedFilter == 'music') {
      return downloads.where((d) => d.type == 'music').toList();
    }
    if (_selectedFilter == 'video') {
      return downloads.where((d) => d.type == 'video').toList();
    }
    return downloads;
  }

  String _typeLabel(String type) {
    switch (type) {
      case 'video':
        return 'Video 🎬';
      case 'music':
        return 'Anasheed 🎵';
      case 'audio':
        return 'Audiobook 🎧';
      case 'pdf':
      default:
        return 'E-Book 📖';
    }
  }

  DownloadVisualState _downloadState(DownloadItemModel item) {
    if (item.isCompleted) return DownloadVisualState.completed;
    if (item.isFailed) return DownloadVisualState.failed;
    if (item.isPaused) return DownloadVisualState.paused;
    if (item.isDownloading) return DownloadVisualState.downloading;
    return DownloadVisualState.idle;
  }

  void _openDownloadedItem(BuildContext context, DownloadItemModel item) {
    if (!item.isCompleted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(item.isDownloading
              ? 'Still downloading... ${(item.progress * 100).toInt()}%'
              : 'Download is not ready yet.'),
        ),
      );
      return;
    }

    if (item.type == 'video') {
      context.push(
        AppRoutes.videoPlayer.replaceFirst(':id', item.bookId),
        extra: {'title': item.title, 'thumbnailUrl': item.coverUrl},
      );
    } else if (item.type == 'music') {
      context.push(
        AppRoutes.musicPlayer,
        extra: {
          'track': {
            'id': item.bookId,
            'title': item.title,
            'coverUrl': item.coverUrl,
            'audioUrl': item.localPath ?? '',
          },
        },
      );
    } else if (item.type == 'audio') {
      final book = BookModel(
        id: item.bookId,
        title: item.title,
        coverUrl: item.coverUrl,
        audioFile: AudioFileModel(
          id: '',
          fileUrl: item.localPath ?? '',
          fileSizeBytes: item.totalBytes,
        ),
      );
      context.push(AppRoutes.audioPlayer, extra: book);
    } else {
      // PDF / Book
      final book = BookModel(
        id: item.bookId,
        title: item.title,
        coverUrl: item.coverUrl,
        pdfFile: PdfFileModel(
          id: '',
          fileUrl: item.localPath ?? '',
          fileSizeBytes: item.totalBytes,
        ),
      );
      context.push(AppRoutes.ebookReader, extra: book);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: BariisaaAppBar(
        calm: true,
        title: 'Downloads',
      ),
      bottomNavigationBar: const MainBottomNav(currentIndex: 3),
      body: BlocBuilder<OfflineCubit, OfflineState>(
        builder: (context, state) {
          if (state is OfflineLoading) {
            return ListView.builder(
              itemCount: 4,
              itemBuilder: (_, _) => const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: ShimmerListTile(),
              ),
            );
          }
          if (state is OfflineError) {
            return FunErrorState(
              message: state.message,
              onRetry: () => context.read<OfflineCubit>().loadDownloads(),
            );
          }
          if (state is OfflineLoaded) {
            final filtered = _filterDownloads(state.downloads);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildStorageInfo(context, state),
                _buildFilterChips(context),
                Expanded(
                  child: filtered.isEmpty
                      ? FunEmptyState(
                          icon: AppIcons.download_outlined,
                          title: _selectedFilter == 'all'
                              ? 'Nothing downloaded yet'
                              : 'No $_selectedFilter downloads',
                          subtitle:
                              'Downloaded items will appear here for offline access.',
                          action: AnimatedPrimaryButton(
                            label: 'Browse content',
                            icon: AppIcons.explore_rounded,
                            onPressed: () => context.push(AppRoutes.discovery),
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: () async {
                            context.read<OfflineCubit>().loadDownloads();
                          },
                          child: ListView.separated(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: filtered.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final item = filtered[index];
                              return _buildDownloadItem(context, item);
                            },
                          ),
                        ),
                ),
              ],
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }

  Widget _buildStorageInfo(BuildContext context, OfflineLoaded state) {
    final mbUsed = state.storageUsed / (1024 * 1024);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        children: [
          const Text('💾', style: TextStyle(fontSize: 24)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Storage Used',
                  style: AppStyles.nunito(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.darkNavy,
                  ),
                ),
                Text(
                  '${mbUsed.toStringAsFixed(1)} MB',
                  style: AppStyles.nunito(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.darkNavy,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => _clearAllDownloads(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.playfulRed.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                'Clear All',
                style: AppStyles.nunito(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.darkNavy,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips(BuildContext context) {
    final filters = [
      {'key': 'all', 'label': 'All'},
      {'key': 'books', 'label': 'Books 📚'},
      {'key': 'music', 'label': 'Anasheed 🎵'},
      {'key': 'video', 'label': 'Videos 🎬'},
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Row(
        children: filters.map((f) {
          final isSelected = _selectedFilter == f['key'];
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => setState(() => _selectedFilter = f['key']!),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? AppTheme.skyBlue : AppTheme.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected
                        ? AppTheme.skyBlue
                        : AppTheme.softGrey.withValues(alpha: 0.5),
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: AppTheme.skyBlue.withValues(alpha: 0.25),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  f['label']!,
                  style: AppStyles.nunito(
                    fontSize: 14,
                    fontWeight:
                        isSelected ? FontWeight.w800 : FontWeight.w600,
                    color: isSelected ? AppTheme.white : AppTheme.darkNavy,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildDownloadItem(BuildContext context, DownloadItemModel item) {
    return GestureDetector(
      onTap: () => _openDownloadedItem(context, item),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: AppTheme.cardDecoration(),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: item.coverUrl != null
                  ? CachedNetworkImage(
                      imageUrl: AppConstants.resolveUrl(item.coverUrl!),
                      width: 56,
                      height: 56,
                      fit: BoxFit.cover,
                      memCacheWidth: 112,
                      memCacheHeight: 112,
                      placeholder: (_, _) =>
                          Container(color: AppTheme.softGrey),
                      errorWidget: (_, _, _) => Container(
                        color: AppTheme.softGrey,
                        child: Center(
                          child: Text(
                            item.type == 'video'
                                ? '🎬'
                                : (item.type == 'music' ? '🎵' : '📚'),
                            style: const TextStyle(fontSize: 24),
                          ),
                        ),
                      ),
                    )
                  : Container(
                      width: 56,
                      height: 56,
                      color: AppTheme.softGrey,
                      child: Center(
                        child: Text(
                          item.type == 'video'
                              ? '🎬'
                              : (item.type == 'music' ? '🎵' : '📚'),
                          style: const TextStyle(fontSize: 24),
                        ),
                      ),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: AppStyles.nunito(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.darkNavy,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppTheme.skyBlue.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          _typeLabel(item.type),
                          style: AppStyles.nunito(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.darkNavy,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          item.isDownloading
                              ? 'Downloading...'
                              : item.isPaused
                              ? 'Paused'
                              : item.isCompleted
                              ? 'Ready (tap to play)'
                              : item.isFailed
                              ? 'Failed'
                              : 'Pending',
                          style: AppStyles.nunito(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: item.isCompleted
                                ? AppTheme.mintGreen
                                : AppTheme.darkNavy,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                ),
                if (item.isDownloading || item.isPaused) ...[
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: item.progress,
                      backgroundColor: AppTheme.softGrey,
                      color: AppTheme.skyBlue,
                      minHeight: 6,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${(item.progress * 100).toInt()}%',
                    style: AppStyles.nunito(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.darkNavy,
                    ),
                  ),
                ],
              ],
            ),
          ),
          AnimatedDownloadButton(
            state: _downloadState(item),
            progress: item.progress,
            size: 40,
            onTap: () {
              if (item.isCompleted) {
                _openDownloadedItem(context, item);
              } else if (item.isDownloading) {
                context.read<OfflineCubit>().pauseDownload(item.bookId);
              } else if (item.isPaused || item.isFailed) {
                context.read<OfflineCubit>().resumeDownload(item);
              }
            },
          ),
          PopupMenuButton<String>(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            itemBuilder: (_) => [
              if (item.isDownloading)
                PopupMenuItem(
                  value: 'pause',
                  child: ListTile(
                    leading: const Text('⏸️', style: TextStyle(fontSize: 18)),
                    title: Text(
                      'Pause',
                      style: AppStyles.nunito(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.darkNavy,
                      ),
                    ),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              if (item.isPaused)
                PopupMenuItem(
                  value: 'resume',
                  child: ListTile(
                    leading: const Text('▶️', style: TextStyle(fontSize: 18)),
                    title: Text(
                      'Resume',
                      style: AppStyles.nunito(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.darkNavy,
                      ),
                    ),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              PopupMenuItem(
                value: 'delete',
                child: ListTile(
                  leading: const Text('🗑️', style: TextStyle(fontSize: 18)),
                  title: Text(
                    'Delete',
                    style: AppStyles.nunito(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.darkNavy,
                    ),
                  ),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
            onSelected: (v) {
              switch (v) {
                case 'pause':
                  context.read<OfflineCubit>().pauseDownload(item.bookId);
                  break;
                case 'resume':
                  context.read<OfflineCubit>().resumeDownload(item);
                  break;
                case 'delete':
                  _confirmDeleteSingle(context, item);
                  break;
              }
            },
          ),
        ],
      ),
    ),
  );
}

  Future<void> _confirmDeleteSingle(
    BuildContext context,
    DownloadItemModel item,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          'Delete Download?',
          style: AppStyles.baloo2(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: AppTheme.darkNavy,
          ),
        ),
        content: Text(
          'Are you sure you want to remove "${item.title}" from this device?',
          style: AppStyles.nunito(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppTheme.darkNavy,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Cancel',
              style: AppStyles.nunito(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppTheme.darkNavy,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.playfulRed,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Delete',
              style: AppStyles.nunito(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppTheme.white,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      context.read<OfflineCubit>().deleteDownload(
            item.bookId,
            item.type,
          );
    }
  }

  Future<void> _clearAllDownloads(BuildContext context) async {
    final verified = await ParentalGate.verify(context, title: 'Manage Storage');
    if (!verified || !mounted) return;

    if (!context.mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          'Clear All?',
          style: AppStyles.baloo2(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: AppTheme.darkNavy,
          ),
        ),
        content: Text(
          'Delete all downloaded files from your device?',
          style: AppStyles.nunito(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppTheme.darkNavy,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancel',
              style: AppStyles.nunito(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppTheme.darkNavy,
              ),
            ),
          ),
          GestureDetector(
            onTap: () {
              Navigator.pop(ctx);
              context.read<OfflineCubit>().clearAllDownloads();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(
                color: AppTheme.playfulRed,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                'Clear',
                style: AppStyles.nunito(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
