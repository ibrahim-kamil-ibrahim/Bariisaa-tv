/// One row from `GET /my-captain/leaderboard`.
class LeaderboardEntry {
  final String id;
  final String playerName;
  final int score;
  final int rank;
  final String? avatarUrl;

  const LeaderboardEntry({
    required this.id,
    required this.playerName,
    required this.score,
    required this.rank,
    this.avatarUrl,
  });

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) {
    final avatar = json['avatarUrl']?.toString().trim();
    return LeaderboardEntry(
      id: json['id']?.toString() ?? '',
      playerName: json['playerName']?.toString().trim().isNotEmpty == true
          ? json['playerName'].toString().trim()
          : 'Explorer',
      score: (json['score'] as num?)?.toInt() ?? 0,
      rank: (json['rank'] as num?)?.toInt() ?? 0,
      avatarUrl: avatar == null || avatar.isEmpty ? null : avatar,
    );
  }
}
