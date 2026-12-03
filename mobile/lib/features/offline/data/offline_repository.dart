import 'dart:convert';
import 'dart:io';
import 'dart:async';
import 'package:path_provider/path_provider.dart';
import 'package:dio/dio.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../shared/models/models.dart';

class OfflineRepository {
  final ApiClient _apiClient;
  final Map<String, CancelToken> _cancelTokens = {};
  DateTime _lastProgressPersist = DateTime.fromMillisecondsSinceEpoch(0);

  OfflineRepository(this._apiClient);

  Future<List<DownloadItemModel>> getDownloads() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final downloadDir = Directory('${dir.path}/downloads');
      if (!await downloadDir.exists()) return [];
      final jsonFile = File('${dir.path}/downloads/manifest.json');
      if (!await jsonFile.exists()) return [];
      final content = await jsonFile.readAsString();
      if (content.isEmpty) return [];
      final List<dynamic> jsonList = jsonDecode(content) as List<dynamic>;
      return jsonList
          .map((e) => DownloadItemModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _writeManifestAtomically(
    File jsonFile,
    List<DownloadItemModel> items,
  ) async {
    try {
      final tempFile = File('${jsonFile.path}.tmp');
      await tempFile.writeAsString(
        jsonEncode(items.map((e) => e.toJson()).toList()),
      );
      if (await tempFile.exists()) {
        await tempFile.rename(jsonFile.path);
      }
    } catch (_) {
      try {
        await jsonFile.writeAsString(
          jsonEncode(items.map((e) => e.toJson()).toList()),
        );
      } catch (e) {
        // Offline manifest write failed — non-fatal
      }
    }
  }

  Future<void> addToManifest(DownloadItemModel item) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final downloadDir = Directory('${dir.path}/downloads');
      await downloadDir.create(recursive: true);
      final jsonFile = File('${dir.path}/downloads/manifest.json');
      List<DownloadItemModel> items = [];
      if (await jsonFile.exists()) {
        final content = await jsonFile.readAsString();
        if (content.isNotEmpty) {
          final List<dynamic> jsonList = jsonDecode(content) as List<dynamic>;
          items = jsonList
              .map((e) => DownloadItemModel.fromJson(e as Map<String, dynamic>))
              .toList();
        }
      }
      final index = items.indexWhere(
        (d) => d.bookId == item.bookId && d.type == item.type,
      );
      if (index >= 0) {
        items[index] = item;
      } else {
        items.add(item);
      }
      await _writeManifestAtomically(jsonFile, items);
    } catch (_) {}
  }

  Future<String?> getLocalFilePath(String id, String type) async {
    try {
      final items = await getDownloads();
      final item = items.firstWhere(
        (d) => d.bookId == id && d.type == type && d.isCompleted,
        orElse: () => DownloadItemModel(bookId: '', title: ''),
      );
      if (item.localPath != null && item.localPath!.isNotEmpty) {
        final file = File(item.localPath!);
        if (await file.exists()) return item.localPath;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<void> startDownload(
    BookModel book,
    String type, {
    void Function(double)? onProgress,
  }) async {
    final rawFileUrl = type == 'audio'
        ? book.audioFile?.fileUrl
        : book.pdfFile?.fileUrl;
    if (rawFileUrl == null || rawFileUrl.isEmpty) return;

    final fileSizeBytes = type == 'audio'
        ? (book.audioFile?.fileSizeBytes ?? 0)
        : (book.pdfFile?.fileSizeBytes ?? 0);

    await startDownloadItem(
      id: book.id,
      title: book.title,
      coverUrl: book.coverUrl,
      type: type,
      fileUrl: rawFileUrl,
      fileSizeBytes: fileSizeBytes,
      onProgress: onProgress,
    );
  }

  Future<void> startDownloadItem({
    required String id,
    required String title,
    String? coverUrl,
    required String type,
    required String fileUrl,
    int fileSizeBytes = 0,
    void Function(double)? onProgress,
  }) async {
    final dir = await getApplicationDocumentsDirectory();
    final downloadDir = Directory('${dir.path}/downloads');
    await downloadDir.create(recursive: true);

    final resolvedUrl = AppConstants.resolveMediaUrl(fileUrl) ?? fileUrl;

    final item = DownloadItemModel(
      bookId: id,
      title: title,
      coverUrl: coverUrl,
      type: type,
      totalBytes: fileSizeBytes,
      status: 'downloading',
    );
    await addToManifest(item);

    final cancelToken = CancelToken();
    _cancelTokens['${id}_$type'] = cancelToken;

    final rawName = resolvedUrl.split('/').last.split('?').first;
    final ext = type == 'video'
        ? (rawName.endsWith('.mp4') ? rawName : '$rawName.mp4')
        : (type == 'pdf' && !rawName.endsWith('.pdf') ? '$rawName.pdf' : rawName);
    final fileName = '${id}_${type}_$ext';
    final filePath = '${downloadDir.path}/$fileName';

    var receivedBytes = 0;
    try {
      await _apiClient.dio.download(
        resolvedUrl,
        filePath,
        cancelToken: cancelToken,
        onReceiveProgress: (received, total) {
          receivedBytes = received;
          final progress = total != -1 ? received / total : 0.0;
          onProgress?.call(progress);
          _persistProgress(id, type, received, total);
        },
      );

      final finalSize = fileSizeBytes > 0
          ? fileSizeBytes
          : (await File(filePath).length());

      await _updateManifestItem(
        DownloadItemModel(
          bookId: id,
          title: title,
          coverUrl: coverUrl,
          type: type,
          totalBytes: finalSize,
          downloadedBytes: finalSize,
          status: 'completed',
          localPath: filePath,
        ),
      );
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) {
        await _updateManifestItem(
          DownloadItemModel(
            bookId: id,
            title: title,
            coverUrl: coverUrl,
            type: type,
            totalBytes: fileSizeBytes,
            // Keep the bytes already fetched so the paused row still shows
            // real progress instead of snapping back to zero.
            downloadedBytes: receivedBytes,
            status: 'paused',
          ),
        );
      } else {
        await _updateManifestItem(
          DownloadItemModel(
            bookId: id,
            title: title,
            coverUrl: coverUrl,
            type: type,
            totalBytes: fileSizeBytes,
            downloadedBytes: receivedBytes,
            status: 'failed',
          ),
        );
      }
    } finally {
      _cancelTokens.remove('${id}_$type');
    }
  }

  void pauseDownload(String bookId, [String? type]) {
    if (type != null) {
      _cancelTokens['${bookId}_$type']?.cancel();
      return;
    }
    // Cancel EVERY type for this book (audio, pdf, video, music) — the old
    // list only knew about audio/pdf, so video/music downloads could never
    // be paused from the download manager.
    final prefix = '${bookId}_';
    for (final key in _cancelTokens.keys.toList()) {
      if (key.startsWith(prefix)) {
        _cancelTokens[key]?.cancel();
      }
    }
  }

  Future<void> resumeDownload(DownloadItemModel item) async {
    String? fileUrl;
    int totalBytes = item.totalBytes;
    try {
      if (item.type == 'audio' || item.type == 'pdf') {
        final response = await _apiClient.get('/books/${item.bookId}');
        final book = BookModel.fromJson(response.data['data']);
        final rawFileUrl = item.type == 'audio'
            ? book.audioFile?.fileUrl
            : book.pdfFile?.fileUrl;
        fileUrl = rawFileUrl == null
            ? null
            : (AppConstants.resolveMediaUrl(rawFileUrl) ?? rawFileUrl);
        totalBytes = item.type == 'audio'
            ? (book.audioFile?.fileSizeBytes ?? totalBytes)
            : (book.pdfFile?.fileSizeBytes ?? totalBytes);
      } else if (item.type == 'video') {
        final response = await _apiClient.get('/media/videos/${item.bookId}/play');
        final rawUrl = response.data['data']['url'] as String?;
        fileUrl = rawUrl != null ? (AppConstants.resolveMediaUrl(rawUrl) ?? rawUrl) : null;
      } else if (item.type == 'music') {
        final response = await _apiClient.get('/music/${item.bookId}');
        final rawUrl = response.data['data']['audioUrl'] as String?;
        fileUrl = rawUrl != null ? (AppConstants.resolveMediaUrl(rawUrl) ?? rawUrl) : null;
      }
    } catch (_) {
      return;
    }
    if (fileUrl == null) return;
    final dir = await getApplicationDocumentsDirectory();
    final downloadDir = Directory('${dir.path}/downloads');
    await downloadDir.create(recursive: true);
    final rawName = fileUrl.split('/').last.split('?').first;
    final ext = item.type == 'video'
        ? (rawName.endsWith('.mp4') ? rawName : '$rawName.mp4')
        : (item.type == 'pdf' && !rawName.endsWith('.pdf') ? '$rawName.pdf' : rawName);
    final fileName = '${item.bookId}_${item.type}_$ext';
    final filePath = '${downloadDir.path}/$fileName';
    final cancelToken = CancelToken();
    _cancelTokens['${item.bookId}_${item.type}'] = cancelToken;
    try {
      await _apiClient.dio.download(
        fileUrl,
        filePath,
        cancelToken: cancelToken,
        onReceiveProgress: (received, total) {
          _persistProgress(item.bookId, item.type, received, total);
        },
      );
      final finalBytes = totalBytes > 0
          ? totalBytes
          : (await File(filePath).length());
      await _updateManifestItem(
        DownloadItemModel(
          bookId: item.bookId,
          title: item.title,
          coverUrl: item.coverUrl,
          type: item.type,
          totalBytes: finalBytes,
          downloadedBytes: finalBytes,
          status: 'completed',
          localPath: filePath,
        ),
      );
    } on DioException catch (e) {
      if (e.type != DioExceptionType.cancel) {
        await _updateManifestItem(
          DownloadItemModel(
            bookId: item.bookId,
            title: item.title,
            coverUrl: item.coverUrl,
            type: item.type,
            status: 'failed',
          ),
        );
      }
    } finally {
      _cancelTokens.remove('${item.bookId}_${item.type}');
    }
  }

  /// Persist real byte progress to the manifest (throttled) so the download
  /// list shows accurate percentages instead of only 0% / 100%.
  Future<void> _persistProgress(
    String bookId,
    String type,
    int received,
    int total,
  ) async {
    final now = DateTime.now();
    if (now.difference(_lastProgressPersist).inMilliseconds < 500) return;
    _lastProgressPersist = now;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final jsonFile = File('${dir.path}/downloads/manifest.json');
      if (!await jsonFile.exists()) return;
      final content = await jsonFile.readAsString();
      if (content.isEmpty) return;
      final List<dynamic> jsonList = jsonDecode(content) as List<dynamic>;
      final items = jsonList
          .map((e) => DownloadItemModel.fromJson(e as Map<String, dynamic>))
          .toList();
      final index = items.indexWhere(
        (i) => i.bookId == bookId && i.type == type,
      );
      if (index < 0) return;
      final current = items[index];
      items[index] = DownloadItemModel(
        bookId: current.bookId,
        title: current.title,
        coverUrl: current.coverUrl,
        type: current.type,
        totalBytes: total != -1 ? total : current.totalBytes,
        downloadedBytes: received,
        status: 'downloading',
        localPath: current.localPath,
      );
      await _writeManifestAtomically(jsonFile, items);
    } catch (_) {
      // Progress persistence is best-effort; never fail the download.
    }
  }

  Future<void> _updateManifestItem(DownloadItemModel updatedItem) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final jsonFile = File('${dir.path}/downloads/manifest.json');
      if (!await jsonFile.exists()) return;
      final content = await jsonFile.readAsString();
      if (content.isEmpty) return;
      final List<dynamic> jsonList = jsonDecode(content) as List<dynamic>;
      final items = jsonList
          .map((e) => DownloadItemModel.fromJson(e as Map<String, dynamic>))
          .toList();
      final index = items.indexWhere(
        (item) =>
            item.bookId == updatedItem.bookId && item.type == updatedItem.type,
      );
      if (index >= 0) {
        items[index] = updatedItem;
      } else {
        items.add(updatedItem);
      }
      await _writeManifestAtomically(jsonFile, items);
    } catch (_) {
      // Offline manifest update failed — non-fatal
    }
  }

  Future<void> deleteDownload(String bookId, String type) async {
    pauseDownload(bookId, type);
    try {
      final dir = await getApplicationDocumentsDirectory();
      final downloadDir = Directory('${dir.path}/downloads');
      if (await downloadDir.exists()) {
        await for (var entity in downloadDir.list()) {
          if (entity is File &&
              (entity.path.contains('${bookId}_$type') ||
                  entity.path.contains(bookId))) {
            await entity.delete();
          }
        }
      }
      final jsonFile = File('${dir.path}/downloads/manifest.json');
      if (await jsonFile.exists()) {
        final content = await jsonFile.readAsString();
        if (content.isNotEmpty) {
          final List<dynamic> jsonList = jsonDecode(content) as List<dynamic>;
          final items = jsonList
              .map((e) => DownloadItemModel.fromJson(e as Map<String, dynamic>))
              .where((d) => !(d.bookId == bookId && d.type == type))
              .toList();
          await _writeManifestAtomically(jsonFile, items);
        }
      }
    } catch (_) {
      // Offline cleanup failed — non-fatal
    }
  }

  Future<void> clearAllDownloads() async {
    for (final t in _cancelTokens.values) {
      t.cancel();
    }
    _cancelTokens.clear();
    try {
      final dir = await getApplicationDocumentsDirectory();
      final downloadDir = Directory('${dir.path}/downloads');
      if (await downloadDir.exists()) {
        await downloadDir.delete(recursive: true);
      }
    } catch (_) {
      // Offline cleanup failed — non-fatal
    }
  }

  Future<int> getStorageUsed() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final downloadDir = Directory('${dir.path}/downloads');
      if (!await downloadDir.exists()) return 0;
      int totalSize = 0;
      await for (var entity in downloadDir.list(recursive: true)) {
        if (entity is File) totalSize += await entity.length();
      }
      return totalSize;
    } catch (_) {
      return 0;
    }
  }
}
