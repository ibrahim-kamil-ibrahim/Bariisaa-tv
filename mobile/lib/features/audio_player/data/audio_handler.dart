import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';

import '../../../core/constants/app_constants.dart';
import '../../../shared/models/models.dart';

/// Bridges just_audio's [AudioPlayer] to `audio_service` so lock-screen,
/// notification, and Bluetooth media controls work. Exposes the SAME player
/// instance the [AudioPlayerCubit] uses — one player, not two.
class BariisaaTvAudioHandler extends BaseAudioHandler {
  final AudioPlayer _player = AudioPlayer();

  BariisaaTvAudioHandler() {
    _player.playerStateStream.listen(_broadcastState);
    _player.positionStream.listen(_broadcastPosition);
    _player.durationStream.listen(_broadcastDuration);
  }

  /// The single shared player used by both this handler and [AudioPlayerCubit].
  AudioPlayer get player => _player;

  void _broadcastState(PlayerState state) {
    playbackState.add(
      playbackState.value.copyWith(
        controls: [
          MediaControl.rewind,
          if (state.playing) MediaControl.pause else MediaControl.play,
          MediaControl.stop,
          MediaControl.fastForward,
        ],
        systemActions: const {
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
        },
        androidCompactActionIndices: const [0, 1, 3],
        processingState: _mapProcessingState(state.processingState),
        playing: state.playing,
      ),
    );
  }

  void _broadcastPosition(Duration position) {
    playbackState.add(
      playbackState.value.copyWith(
        updatePosition: position,
        bufferedPosition: _player.bufferedPosition,
        speed: _player.speed,
      ),
    );
  }

  void _broadcastDuration(Duration? duration) {
    if (duration == null) return;
    final current = mediaItem.valueOrNull;
    if (current != null && current.duration != duration) {
      mediaItem.add(current.copyWith(duration: duration));
    }
  }

  AudioProcessingState _mapProcessingState(ProcessingState s) {
    switch (s) {
      case ProcessingState.idle:
        return AudioProcessingState.idle;
      case ProcessingState.loading:
        return AudioProcessingState.loading;
      case ProcessingState.buffering:
        return AudioProcessingState.buffering;
      case ProcessingState.ready:
        return AudioProcessingState.ready;
      case ProcessingState.completed:
        return AudioProcessingState.completed;
    }
  }

  /// Optional callbacks for next/previous track (used by MusicPlayerCubit).
  Future<void> Function()? onSkipToNext;
  Future<void> Function()? onSkipToPrevious;

  /// Update the notification title/artist/artwork when a new book loads.
  void setBookMediaItem(BookModel book) {
    final artist =
        book.authors.isNotEmpty ? book.authors.first.name : 'Bariisaa TV';
    final cover = book.coverUrl;
    mediaItem.add(
      MediaItem(
        id: book.id,
        title: book.title,
        artist: artist,
        album: 'Bariisaa TV',
        duration: _player.duration,
        artUri: (cover != null && cover.isNotEmpty)
            ? Uri.tryParse(AppConstants.resolveMediaUrl(cover) ?? cover)
            : null,
      ),
    );
  }

  /// Update the notification title/artist/artwork when a music track loads.
  void setTrackMediaItem({
    required String id,
    required String title,
    String? artist,
    String? coverUrl,
    Duration? duration,
  }) {
    mediaItem.add(
      MediaItem(
        id: id,
        title: title,
        artist: (artist != null && artist.isNotEmpty) ? artist : 'Bariisaa Anasheed',
        album: 'Bariisaa TV Anasheed',
        duration: duration ?? _player.duration,
        artUri: (coverUrl != null && coverUrl.isNotEmpty)
            ? Uri.tryParse(AppConstants.resolveMediaUrl(coverUrl) ?? coverUrl)
            : null,
      ),
    );
  }

  @override
  Future<void> play() async => _player.play();

  @override
  Future<void> pause() async => _player.pause();

  @override
  Future<void> stop() async {
    await _player.stop();
    await super.stop();
  }

  @override
  Future<void> seek(Duration position) async => _player.seek(position);

  @override
  Future<void> setSpeed(double speed) async => _player.setSpeed(speed);

  @override
  Future<void> fastForward() async {
    await _skipBy(AppConstants.audioSkipForward.toInt());
  }

  @override
  Future<void> rewind() async {
    await _skipBy(-AppConstants.audioSkipBackward.toInt());
  }

  // Headset/Bluetooth "next"/"previous" buttons are mapped to track changes
  // if registered, or seconds-based skipping otherwise.
  @override
  Future<void> skipToNext() async {
    if (onSkipToNext != null) {
      await onSkipToNext!();
    } else {
      await _skipBy(AppConstants.audioSkipForward.toInt());
    }
  }

  @override
  Future<void> skipToPrevious() async {
    if (onSkipToPrevious != null) {
      await onSkipToPrevious!();
    } else {
      await _skipBy(-AppConstants.audioSkipBackward.toInt());
    }
  }

  Future<void> _skipBy(int seconds) async {
    final duration = _player.duration;
    var target = _player.position + Duration(seconds: seconds);
    if (target < Duration.zero) target = Duration.zero;
    if (duration != null && target > duration) target = duration;
    await _player.seek(target);
  }
}
