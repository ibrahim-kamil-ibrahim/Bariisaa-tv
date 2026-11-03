import 'package:flutter_test/flutter_test.dart';
import 'package:naik_mobile/shared/models/models.dart';

void main() {
  group('DownloadItemModel', () {
    test('progress reflects real bytes', () {
      final item = DownloadItemModel(
        bookId: 'b1',
        title: 'Book',
        totalBytes: 1000,
        downloadedBytes: 250,
      );
      expect(item.progress, closeTo(0.25, 0.001));
    });

    test('progress is 0 when totalBytes is 0 (unknown length)', () {
      final item = DownloadItemModel(
        bookId: 'b1',
        title: 'Book',
        totalBytes: 0,
        downloadedBytes: 500,
      );
      expect(item.progress, 0.0);
    });

    test('status getters are correct', () {
      expect(
        DownloadItemModel(bookId: 'b1', title: 'x', status: 'downloading')
            .isDownloading,
        isTrue,
      );
      expect(
        DownloadItemModel(bookId: 'b1', title: 'x', status: 'completed')
            .isCompleted,
        isTrue,
      );
      expect(
        DownloadItemModel(bookId: 'b1', title: 'x', status: 'paused').isPaused,
        isTrue,
      );
      expect(
        DownloadItemModel(bookId: 'b1', title: 'x', status: 'failed').isFailed,
        isTrue,
      );
      expect(
        DownloadItemModel(bookId: 'b1', title: 'x', status: 'pending').isPending,
        isTrue,
      );
    });

    test('toJson / fromJson round-trips all fields', () {
      final item = DownloadItemModel(
        bookId: 'b1',
        title: 'My Book',
        coverUrl: 'https://example.com/cover.jpg',
        type: 'pdf',
        totalBytes: 2048,
        downloadedBytes: 512,
        status: 'downloading',
        localPath: '/tmp/b1_pdf_x.pdf',
      );
      final restored = DownloadItemModel.fromJson(item.toJson());
      expect(restored.bookId, item.bookId);
      expect(restored.title, item.title);
      expect(restored.coverUrl, item.coverUrl);
      expect(restored.type, item.type);
      expect(restored.totalBytes, item.totalBytes);
      expect(restored.downloadedBytes, item.downloadedBytes);
      expect(restored.status, item.status);
      expect(restored.localPath, item.localPath);
    });
  });
}
