import 'package:naik_mobile/core/network/api_error.dart';
import 'dart:async';
import 'dart:io';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:just_audio/just_audio.dart';
import 'music_player_state.dart';
import '../data/music_repository.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/di/injection.dart';
import '../../offline/data/offline_repository.dart';
import '../../audio_player/data/audio_handler.dart';
import '../../audio_player/presentation/audio_player_cubit.dart';

class MusicPlayerCubit extends Cubit<MusicPlayerState> {
  final MusicRepository _repository;
  final BariisaaTvAudioHandler _handler;
  Timer? _sleepTimer;
  StreamSubscription? _positionSub;
  StreamSubscription? _durationSub;
  StreamSubscription? _playerStateSub;
  bool _closed = false;

  /// The shared player owned by [BariisaaTvAudioHandler] which enables
  /// background playback, lock-screen controls, and notification media session.
  AudioPlayer get _player => _handler.player;
  AudioPlayer get player => _player;

  MusicPlayerCubit(this._repository, this._handler) : super(MusicPlayerInitial()) {
    _handler.onSkipToNext = next;
    _handler.onSkipToPrevious = previous;

    _positionSub = _player.positionStream.listen((position) {
      if (_closed) return;
      if (state is MusicPlayerLoaded) {
        // Throttle: only emit when the second changes (positionStream fires
        // ~4x/sec — each emit rebuilds the whole player screen otherwise).
        final loaded = state as MusicPlayerLoaded;
        if (loaded.position.inSeconds == position.inSeconds) return;
        emit(loaded.copyWith(position: position, isPlaying: _player.playing));
      }
    });
    _durationSub = _player.durationStream.listen((duration) {
      if (_closed) return;
      if (state is MusicPlayerLoaded && duration != null) {
        emit((state as MusicPlayerLoaded).copyWith(duration: duration));
      }
    });
    _playerStateSub = _player.playerStateStream.listen((playerState) {
      if (_closed) return;
      if (state is MusicPlayerLoaded) {
        emit(
          (state as MusicPlayerLoaded).copyWith(isPlaying: playerState.playing),
        );
      }
      // Auto-advance to next track
      if (playerState.processingState == ProcessingState.completed) {
        next();
      }
    });
  }

  Future<void> loadTrack(
    Map<String, dynamic> track, {
    List<Map<String, dynamic>> playlist = const [],
    int index = 0,
  }) async {
    if (isClosed) return;
    final id = track['id'] as String? ?? '';

    // If this track is already playing or loaded in session, keep playing without interruption
    if (state is MusicPlayerLoaded && (state as MusicPlayerLoaded).id == id) {
      return;
    }

    // Stop any active audiobook if playing
    try {
      if (getIt.isRegistered<AudioPlayerCubit>()) {
        getIt<AudioPlayerCubit>().stopPlayback();
      }
    } catch (_) {}

    emit(MusicPlayerLoading());
    try {
      final audioUrl = track['audioUrl'] as String? ?? '';
      final resolvedUrl = await _repository.getPlayUrl(id);

      if (isClosed) return;
      final loaded = MusicPlayerLoaded(
        id: id,
        title: track['title'] as String? ?? 'Untitled',
        artist: track['artist'] as String?,
        coverUrl: track['coverUrl'] as String?,
        audioUrl: resolvedUrl ?? audioUrl,
        pdfUrl: track['pdfUrl'] as String?,
        price: (track['price'] as num?)?.toDouble() ?? 0,
        playlist: playlist,
        currentIndex: index,
      );
      emit(loaded);

      // Register track metadata with background audio service
      _handler.setTrackMediaItem(
        id: id,
        title: loaded.title,
        artist: loaded.artist,
        coverUrl: loaded.coverUrl,
      );

      final offlinePath =
          await getIt<OfflineRepository>().getLocalFilePath(id, 'music');
      Duration? initialDuration;
      if (offlinePath != null && File(offlinePath).existsSync()) {
        initialDuration = await _player.setFilePath(offlinePath);
        _player.play();
      } else if (loaded.audioUrl != null && loaded.audioUrl!.isNotEmpty) {
        initialDuration =
            await _player.setUrl(AppConstants.resolveUrl(loaded.audioUrl!));
        _player.play();
      }

      if (initialDuration != null && !isClosed && state is MusicPlayerLoaded) {
        emit((state as MusicPlayerLoaded).copyWith(duration: initialDuration));
        _handler.setTrackMediaItem(
          id: id,
          title: loaded.title,
          artist: loaded.artist,
          coverUrl: loaded.coverUrl,
          duration: initialDuration,
        );
      }
    } catch (e) {
      if (isClosed) return;
      emit(MusicPlayerError(mapApiError(e).message));
    }
  }

  void togglePlayPause() {
    if (state is! MusicPlayerLoaded) return;
    if (_player.playing) {
      _player.pause();
    } else {
      _player.play();
    }
  }

  void seek(Duration position) {
    _player.seek(position);
  }

  void skipForward() {
    if (state is! MusicPlayerLoaded) return;
    final current = state as MusicPlayerLoaded;
    final newPos = current.position + const Duration(seconds: 30);
    _player.seek(newPos > current.duration ? current.duration : newPos);
  }

  void skipBackward() {
    if (state is! MusicPlayerLoaded) return;
    final current = state as MusicPlayerLoaded;
    final newPos = current.position - const Duration(seconds: 10);
    _player.seek(newPos < Duration.zero ? Duration.zero : newPos);
  }

  Future<void> next() async {
    if (state is! MusicPlayerLoaded) return;
    final current = state as MusicPlayerLoaded;
    if (current.playlist.isEmpty) return;
    final nextIndex = (current.currentIndex + 1) % current.playlist.length;
    await loadTrack(
      current.playlist[nextIndex],
      playlist: current.playlist,
      index: nextIndex,
    );
  }

  Future<void> previous() async {
    if (state is! MusicPlayerLoaded) return;
    final current = state as MusicPlayerLoaded;
    if (current.playlist.isEmpty) return;
    final prevIndex =
        (current.currentIndex - 1 + current.playlist.length) %
        current.playlist.length;
    await loadTrack(
      current.playlist[prevIndex],
      playlist: current.playlist,
      index: prevIndex,
    );
  }

  void setPlaybackSpeed(double speed) {
    _player.setSpeed(speed);
    if (state is MusicPlayerLoaded) {
      emit((state as MusicPlayerLoaded).copyWith(playbackSpeed: speed));
    }
  }

  void startSleepTimer(int minutes) {
    _sleepTimer?.cancel();
    _sleepTimer = Timer(Duration(minutes: minutes), () {
      _player.pause();
    });
    if (state is MusicPlayerLoaded) {
      emit((state as MusicPlayerLoaded).copyWith(sleepTimerMinutes: minutes));
    }
  }

  void cancelSleepTimer() {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    if (state is MusicPlayerLoaded) {
      emit((state as MusicPlayerLoaded).copyWith(sleepTimerMinutes: null));
    }
  }

  void stopPlayback() {
    _sleepTimer?.cancel();
    _player.stop();
    if (!isClosed) {
      emit(MusicPlayerInitial());
    }
  }

  @override
  Future<void> close() {
    _closed = true;
    _sleepTimer?.cancel();
    _positionSub?.cancel();
    _durationSub?.cancel();
    _playerStateSub?.cancel();
    // Do NOT dispose _player because BariisaaTvAudioHandler owns it
    // and keeps it playing in background.
    return super.close();
  }
}
