import 'package:flutter_test/flutter_test.dart';
import 'package:naik_mobile/features/leaderboard/domain/leaderboard_entry.dart';

void main() {
  test('parses a leaderboard entry', () {
    final entry = LeaderboardEntry.fromJson({
      'id': 'l1',
      'playerName': '  Amina  ',
      'score': 420,
      'rank': 3,
      'avatarUrl': 'avatars/amina.webp',
    });

    expect(entry.id, 'l1');
    expect(entry.playerName, 'Amina');
    expect(entry.score, 420);
    expect(entry.rank, 3);
    expect(entry.avatarUrl, 'avatars/amina.webp');
  });

  test('falls back for missing or blank values', () {
    final entry = LeaderboardEntry.fromJson({
      'id': 'l2',
      'playerName': '   ',
      'avatarUrl': '   ',
    });

    expect(entry.playerName, 'Explorer');
    expect(entry.score, 0);
    expect(entry.rank, 0);
    expect(entry.avatarUrl, isNull);
  });
}
