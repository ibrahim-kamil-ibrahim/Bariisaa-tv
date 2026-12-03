import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../habits/data/habits_repository.dart';
import '../../music/data/music_repository.dart';
import '../../my_captain/data/my_captain_repository.dart';
import '../../my_doctor/data/my_doctor_repository.dart';
import '../../storytelling/data/storytelling_repository.dart';

/// Content types that can appear in the Library all-content feed.
enum LibraryKind { book, music, story, healthTip, achievement, habit }

extension LibraryKindLabel on LibraryKind {
  String get label => switch (this) {
        LibraryKind.book => 'Books',
        LibraryKind.music => 'Anasheed',
        LibraryKind.story => 'Stories',
        LibraryKind.healthTip => 'Doctor',
        LibraryKind.achievement => 'Captain',
        LibraryKind.habit => 'Habits',
      };
}

/// Non-book rails for the Library feed. Books stay in [BooksCubit] because they
/// are paginated; the other types are small, read-only lists.
class LibraryFeedState extends Equatable {
  final bool isLoading;
  final List<Map<String, dynamic>> music;
  final List<Map<String, dynamic>> stories;
  final List<Map<String, dynamic>> healthTips;
  final List<Map<String, dynamic>> achievements;
  final List<Map<String, dynamic>> habits;

  const LibraryFeedState({
    this.isLoading = true,
    this.music = const [],
    this.stories = const [],
    this.healthTips = const [],
    this.achievements = const [],
    this.habits = const [],
  });

  LibraryFeedState copyWith({
    bool? isLoading,
    List<Map<String, dynamic>>? music,
    List<Map<String, dynamic>>? stories,
    List<Map<String, dynamic>>? healthTips,
    List<Map<String, dynamic>>? achievements,
    List<Map<String, dynamic>>? habits,
  }) {
    return LibraryFeedState(
      isLoading: isLoading ?? this.isLoading,
      music: music ?? this.music,
      stories: stories ?? this.stories,
      healthTips: healthTips ?? this.healthTips,
      achievements: achievements ?? this.achievements,
      habits: habits ?? this.habits,
    );
  }

  @override
  List<Object?> get props => [
        isLoading,
        music,
        stories,
        healthTips,
        achievements,
        habits,
      ];
}

class LibraryFeedCubit extends Cubit<LibraryFeedState> {
  final MusicRepository _music;
  final StorytellingRepository _storytelling;
  final MyDoctorRepository _doctor;
  final MyCaptainRepository _captain;
  final HabitsRepository _habits;

  LibraryFeedCubit(
    this._music,
    this._storytelling,
    this._doctor,
    this._captain,
    this._habits,
  ) : super(const LibraryFeedState());

  Future<void> load() async {
    emit(const LibraryFeedState());
    final results = await Future.wait<List<Map<String, dynamic>>>([
      _safe(_music.getMusic),
      _safe(_storytelling.getStories),
      _safe(_doctor.getHealthTips),
      _safe(_captain.getAchievements),
      _safe(_habits.fetchHabits),
    ]);
    if (isClosed) return;
    emit(
      LibraryFeedState(
        isLoading: false,
        music: results[0],
        stories: results[1],
        healthTips: results[2],
        achievements: results[3],
        habits: results[4],
      ),
    );
  }

  /// Each rail is independent: one failing endpoint must not empty the feed.
  Future<List<Map<String, dynamic>>> _safe(
    Future<List<dynamic>> Function() request,
  ) async {
    try {
      final list = await request();
      return list.whereType<Map<String, dynamic>>().toList();
    } catch (_) {
      return const [];
    }
  }
}
