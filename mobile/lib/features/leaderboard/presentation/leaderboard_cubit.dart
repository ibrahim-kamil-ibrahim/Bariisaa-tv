import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/api_error.dart';
import '../data/leaderboard_repository.dart';
import '../domain/leaderboard_entry.dart';

abstract class LeaderboardState {
  const LeaderboardState();
}

class LeaderboardLoading extends LeaderboardState {
  const LeaderboardLoading();
}

class LeaderboardLoaded extends LeaderboardState {
  final List<LeaderboardEntry> entries;
  const LeaderboardLoaded(this.entries);
}

class LeaderboardError extends LeaderboardState {
  final String message;
  const LeaderboardError(this.message);
}

class LeaderboardCubit extends Cubit<LeaderboardState> {
  final LeaderboardRepository _repository;

  LeaderboardCubit(this._repository) : super(const LeaderboardLoading());

  Future<void> load() async {
    emit(const LeaderboardLoading());
    try {
      final entries = await _repository.fetchLeaderboard();
      if (!isClosed) emit(LeaderboardLoaded(entries));
    } catch (error) {
      if (!isClosed) emit(LeaderboardError(mapApiError(error).message));
    }
  }
}
