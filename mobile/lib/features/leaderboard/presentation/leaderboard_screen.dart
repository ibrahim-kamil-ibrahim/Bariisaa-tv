import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:naik_mobile/shared/styles.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../shared/icons/kid_icons.dart';
import '../../../shared/icons/nav_3d_icons.dart';
import '../../../shared/widgets/calm_widgets.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../domain/leaderboard_entry.dart';
import 'leaderboard_cubit.dart';

/// Public leaderboard shown in the centre of the bottom navigation.
class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  @override
  void initState() {
    super.initState();
    context.read<LeaderboardCubit>().load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: BariisaaAppBar(calm: true, title: 'Leaderboard'),
      body: BlocBuilder<LeaderboardCubit, LeaderboardState>(
        builder: (context, state) {
          if (state is LeaderboardLoading) {
            return const LoadingMascot(message: 'Counting the stars...');
          }
          if (state is LeaderboardError) {
            return FunErrorState(
              message: state.message,
              onRetry: () => context.read<LeaderboardCubit>().load(),
            );
          }
          if (state is LeaderboardLoaded) {
            return _buildContent(context, state.entries);
          }
          return const SizedBox.shrink();
        },
      ),
      bottomNavigationBar: const MainBottomNav(currentIndex: 2),
    );
  }

  Widget _buildContent(
    BuildContext context,
    List<LeaderboardEntry> entries,
  ) {
    final ranked = <LeaderboardEntry>[];
    for (var i = 0; i < entries.length; i++) {
      final entry = entries[i];
      ranked.add(
        LeaderboardEntry(
          id: entry.id,
          playerName: entry.playerName,
          score: entry.score,
          rank: entry.rank > 0 ? entry.rank : i + 1,
          avatarUrl: entry.avatarUrl,
        ),
      );
    }
    ranked.sort((a, b) => a.rank.compareTo(b.rank));
    final top = ranked.take(3).toList();
    final rest = ranked.length > 3 ? ranked.sublist(3) : const <LeaderboardEntry>[];

    return RefreshIndicator(
      color: CalmTokens.sunshine,
      onRefresh: () => context.read<LeaderboardCubit>().load(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          _header(),
          if (ranked.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: FunEmptyState(
                icon: KidIcons.workspace_premium_rounded,
                title: 'No explorers yet',
                subtitle:
                    'Finish a book, story or habit to earn stars and appear on the leaderboard.',
                action: FilledButton.icon(
                  onPressed: () => context.read<LeaderboardCubit>().load(),
                  icon: const KidIcon(KidIcons.refresh_rounded, size: 18),
                  label: const Text('Refresh'),
                ),
              ),
            )
          else ...[
            if (top.isNotEmpty) ...[
              const SizedBox(height: 18),
              _podium(top),
            ],
            if (rest.isNotEmpty) ...[
              const SizedBox(height: 24),
              const CalmSectionHeader(title: 'All explorers'),
              const SizedBox(height: 8),
              for (var i = 0; i < rest.length; i++)
                _rankRow(rest[i], isLast: i == rest.length - 1),
            ],
          ],
        ],
      ),
    );
  }

  Widget _header() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 18, 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            CalmTokens.sunshine.withValues(alpha: 0.30),
            CalmTokens.surfaceCard,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(CalmTokens.radiusSheet),
        border: Border.all(color: CalmTokens.sunshine.withValues(alpha: 0.40)),
        boxShadow: CalmTokens.cardShadow,
      ),
      child: Row(
        children: [
          const SizedBox(
            width: 80,
            height: 80,
            child: Nav3DIcon(
              type: Nav3DType.leaderboard,
              selected: true,
              size: 80,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Top explorers',
                  style: AppStyles.baloo2(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: CalmTokens.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Stars earned from reading, stories and healthy habits.',
                  style: AppStyles.nunito(
                    fontSize: 13,
                    height: 1.35,
                    color: CalmTokens.inkMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _podium(List<LeaderboardEntry> top) {
    final ordered = top.length == 3
        ? [top[1], top[0], top[2]]
        : top;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < ordered.length; i++)
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: i == 1 ? 4 : 2),
              child: _PodiumCard(
                entry: ordered[i],
                first: ordered[i] == top.first,
              ),
            ),
          ),
      ],
    );
  }

  Widget _rankRow(LeaderboardEntry entry, {bool isLast = false}) {
    final rankColor = _rankColor(entry.rank);
    return Container(
      margin: EdgeInsets.only(bottom: isLast ? 0 : 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: CalmTokens.surfaceCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: CalmTokens.line),
        boxShadow: CalmTokens.cardShadow,
      ),
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: Text(
              '#${entry.rank}',
              style: AppStyles.baloo2(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: rankColor,
              ),
            ),
          ),
          _avatar(entry, 38),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              entry.playerName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppStyles.nunito(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: CalmTokens.ink,
              ),
            ),
          ),
          Text(
            '${NumberFormat.decimalPattern().format(entry.score)} pts',
            style: AppStyles.nunito(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: CalmTokens.inkMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _avatar(LeaderboardEntry entry, double size) {
    final value = entry.avatarUrl;
    final initial = entry.playerName.trim().isEmpty
        ? '?'
        : entry.playerName.trim()[0].toUpperCase();
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: CalmTokens.lavender,
        shape: BoxShape.circle,
      ),
      child: Text(
        initial,
        style: AppStyles.baloo2(
          fontSize: size * 0.42,
          fontWeight: FontWeight.w700,
          color: CalmTokens.ink,
        ),
      ),
    );

    if (value == null || value.isEmpty) return fallback;

    if (AppConstants.isImageAvatar(value)) {
      return ClipOval(
        child: CachedNetworkImage(
          imageUrl: AppConstants.resolveUrl(value),
          width: size,
          height: size,
          fit: BoxFit.cover,
          placeholder: (_, _) => fallback,
          errorWidget: (_, _, _) => fallback,
        ),
      );
    }

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: CalmTokens.sunshine.withValues(alpha: 0.18),
        shape: BoxShape.circle,
      ),
      child: Text(value, style: TextStyle(fontSize: size * 0.48)),
    );
  }

  Color _rankColor(int rank) {
    switch (rank) {
      case 1:
        return const Color(0xFFD99A00);
      case 2:
        return const Color(0xFF7C8FA6);
      case 3:
        return const Color(0xFFB87333);
      default:
        return CalmTokens.inkFaint;
    }
  }
}

class _PodiumCard extends StatelessWidget {
  final LeaderboardEntry entry;
  final bool first;

  const _PodiumCard({required this.entry, required this.first});

  @override
  Widget build(BuildContext context) {
    final accent = switch (entry.rank) {
      1 => const Color(0xFFFFC53D),
      2 => const Color(0xFFC9D3E0),
      3 => const Color(0xFFD9A066),
      _ => CalmTokens.sunshine,
    };
    return Transform.translate(
      offset: Offset(0, first ? -10 : 0),
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 12, 8, 10),
        decoration: BoxDecoration(
          color: CalmTokens.surfaceCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: accent.withValues(alpha: 0.65)),
          boxShadow: CalmTokens.cardShadow,
        ),
        child: Column(
          children: [
            if (first)
              const Padding(
                padding: EdgeInsets.only(bottom: 2),
                child: KidIcon(KidIcons.workspace_premium_rounded, size: 26),
              ),
            Stack(
              clipBehavior: Clip.none,
              children: [
                _LeaderboardAvatar(entry: entry, size: first ? 58 : 48),
                Positioned(
                  right: -4,
                  bottom: -4,
                  child: Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                      border: Border.all(color: CalmTokens.surfaceCard, width: 2),
                    ),
                    child: Text(
                      '${entry.rank}',
                      style: AppStyles.nunito(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: CalmTokens.ink,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            Text(
              entry.playerName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppStyles.nunito(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: CalmTokens.ink,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              '${NumberFormat.decimalPattern().format(entry.score)} pts',
              style: AppStyles.nunito(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: CalmTokens.inkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LeaderboardAvatar extends StatelessWidget {
  final LeaderboardEntry entry;
  final double size;

  const _LeaderboardAvatar({required this.entry, required this.size});

  @override
  Widget build(BuildContext context) {
    final value = entry.avatarUrl;
    final initial = entry.playerName.trim().isEmpty
        ? '?'
        : entry.playerName.trim()[0].toUpperCase();
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: CalmTokens.lavender,
        shape: BoxShape.circle,
      ),
      child: Text(
        initial,
        style: AppStyles.baloo2(
          fontSize: size * 0.42,
          fontWeight: FontWeight.w700,
          color: CalmTokens.ink,
        ),
      ),
    );

    if (value == null || value.isEmpty) return fallback;
    if (AppConstants.isImageAvatar(value)) {
      return ClipOval(
        child: CachedNetworkImage(
          imageUrl: AppConstants.resolveUrl(value),
          width: size,
          height: size,
          fit: BoxFit.cover,
          placeholder: (_, _) => fallback,
          errorWidget: (_, _, _) => fallback,
        ),
      );
    }
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: CalmTokens.sunshine.withValues(alpha: 0.18),
        shape: BoxShape.circle,
      ),
      child: Text(value, style: TextStyle(fontSize: size * 0.48)),
    );
  }
}
