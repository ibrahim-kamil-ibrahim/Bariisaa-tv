import '../../../core/network/api_client.dart';
import '../domain/leaderboard_entry.dart';

class LeaderboardRepository {
  final ApiClient _api;

  LeaderboardRepository(this._api);

  Future<List<LeaderboardEntry>> fetchLeaderboard() async {
    final response = await _api.get('/my-captain/leaderboard');
    final data = response.data['data'];
    if (data is! List) {
      throw const FormatException('Unexpected leaderboard response');
    }

    final entries = data
        .whereType<Map>()
        .map((row) => LeaderboardEntry.fromJson(
              Map<String, dynamic>.from(row),
            ))
        .toList();

    entries.sort((a, b) {
      if (a.rank > 0 && b.rank > 0 && a.rank != b.rank) {
        return a.rank.compareTo(b.rank);
      }
      return b.score.compareTo(a.score);
    });
    return entries;
  }
}
