import 'package:naik_mobile/shared/icons/kid_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import 'package:naik_mobile/shared/styles.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/di/injection.dart';
import '../../../core/navigation/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../shared/animations/animated_widgets.dart';
import '../../../shared/models/models.dart';
import '../../../shared/widgets/calm_widgets.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../domain/books_state.dart';
import 'books_cubit.dart';
import 'books_widgets.dart';
import 'library_feed_cubit.dart';

/// Library: all-content hub plus one feed of books, music, stories,
/// health tips, achievements and habits.
class BooksScreen extends StatefulWidget {
  const BooksScreen({super.key});

  @override
  State<BooksScreen> createState() => _BooksScreenState();
}

class _BooksScreenState extends State<BooksScreen> {
  final _scrollController = ScrollController();
  LibraryKind? _kind;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.read<BooksCubit>().state is! BooksLoaded) {
        context.read<BooksCubit>().loadInitial();
      }
    });
  }

  void _onScroll() {
    // Books are the only paginated source. In the "All" view we do not
    // paginate: new pages would re-order the mixed list under the user.
    if (_kind != LibraryKind.book) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 400) {
      context.read<BooksCubit>().loadMore();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<LibraryFeedCubit>()..load(),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: BariisaaAppBar(
          calm: true,
          showTitle: false,
          showBackIfPossible: false,
          showMenu: false,
          showProfile: false,
          actions: [
            KidsIconButton(
              tooltip: 'Search',
              onTap: () => context.push(AppRoutes.searchResults),
              child: const KidIcon(KidIcons.search_rounded,
                size: 24,
                color: CalmTokens.inkMuted,
              ),
            ),
            KidsIconButton(
              tooltip: 'Notifications',
              onTap: () => context.push(AppRoutes.notifications),
              child: const KidIcon(KidIcons.notifications_rounded,
                size: 24,
                color: CalmTokens.inkMuted,
              ),
            ),
          ],
        ),
        body: BlocBuilder<BooksCubit, BooksState>(
          builder: (context, booksState) {
            return BlocBuilder<LibraryFeedCubit, LibraryFeedState>(
              builder: (context, feed) {
                final loaded =
                    booksState is BooksLoaded ? booksState : null;
                final kinds = _availableKinds(loaded, feed);
                final selected =
                    _kind != null && kinds.contains(_kind) ? _kind : null;
                final entries = _buildEntries(context, selected, loaded, feed);
                final waitingForBooks =
                    booksState is BooksLoading && entries.isEmpty;

                return RefreshIndicator(
                  color: CalmTokens.sunshine,
                  backgroundColor: CalmTokens.surfaceCard,
                  onRefresh: () async {
                    await Future.wait([
                      context.read<BooksCubit>().loadInitial(),
                      context.read<LibraryFeedCubit>().load(),
                    ]);
                  },
                  child: CustomScrollView(
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      const SliverPadding(
                        padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
                        sliver: SliverToBoxAdapter(child: _LibraryHub()),
                      ),
                      if (loaded != null &&
                          (selected == null ||
                              selected == LibraryKind.book))
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                          sliver: SliverList(
                            delegate: SliverChildListDelegate([
                              ContinueReadingRow(
                                books: loaded.continueReading,
                                onTap: (b) => context.push(
                                  AppRoutes.bookDetail
                                      .replaceFirst(':id', b.id),
                                ),
                              ),
                              AuthorSpotlightRow(
                                authors: loaded.authors,
                                onTap: (a) => context.push(
                                  AppRoutes.authorProfile
                                      .replaceFirst(':id', a.id),
                                ),
                              ),
                            ]),
                          ),
                        ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const CalmSectionHeader(
                                title: 'All content',
                                padding: EdgeInsets.zero,
                              ),
                              if (kinds.length > 1) ...[
                                const SizedBox(height: 10),
                                _KindChips(
                                  kinds: kinds,
                                  selected: selected,
                                  onSelected: (kind) =>
                                      setState(() => _kind = kind),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      if (booksState is BooksError &&
                          (selected == null || selected == LibraryKind.book))
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                          sliver: SliverToBoxAdapter(
                            child: _InlineError(
                              message: booksState.message,
                              onRetry: () =>
                                  context.read<BooksCubit>().loadInitial(),
                            ),
                          ),
                        ),
                      if (waitingForBooks)
                        const SliverPadding(
                          padding: EdgeInsets.fromLTRB(16, 20, 16, 0),
                          sliver: SliverToBoxAdapter(
                            child: _BookListSkeleton(),
                          ),
                        )
                      else if (entries.isEmpty)
                        const SliverPadding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          sliver: SliverToBoxAdapter(
                            child: FunEmptyState(
                              icon: KidIcons.auto_awesome_rounded,
                              title: 'Nothing here yet',
                              subtitle:
                                  'New books, music and stories will appear here.',
                            ),
                          ),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (context, index) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _entryTile(entries[index]),
                              ),
                              childCount: entries.length,
                            ),
                          ),
                        ),
                      if (selected == LibraryKind.book &&
                          loaded != null &&
                          loaded.books.isNotEmpty &&
                          !loaded.isLoadingMore &&
                          !loaded.hasMore)
                        const SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(16, 4, 16, 0),
                            child: _EndOfListLabel(),
                          ),
                        ),
                      if (selected == null &&
                          loaded != null &&
                          loaded.books.isNotEmpty &&
                          (loaded.hasMore || loaded.books.length > 8))
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                            child: Center(
                              child: TextButton.icon(
                                onPressed: () {
                                  setState(() => _kind = LibraryKind.book);
                                  context.read<BooksCubit>().loadMore();
                                },
                                icon: const KidIcon(KidIcons.menu_book_rounded,
                                  size: 18,
                                  color: CalmTokens.sky,
                                ),
                                label: Text(
                                  'See all books',
                                  style: AppStyles.nunito(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: CalmTokens.sky,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      const SliverToBoxAdapter(child: SizedBox(height: 16)),
                    ],
                  ),
                );
              },
            );
          },
        ),
        bottomNavigationBar: const MainBottomNav(currentIndex: 1),
      ),
    );
  }

  List<LibraryKind> _availableKinds(
    BooksLoaded? books,
    LibraryFeedState feed,
  ) {
    return [
      if (books != null && books.books.isNotEmpty) LibraryKind.book,
      if (feed.music.isNotEmpty) LibraryKind.music,
      if (feed.stories.isNotEmpty) LibraryKind.story,
      if (feed.healthTips.isNotEmpty) LibraryKind.healthTip,
      if (feed.achievements.isNotEmpty) LibraryKind.achievement,
      if (feed.habits.isNotEmpty) LibraryKind.habit,
    ];
  }

  List<_FeedEntry> _buildEntries(
    BuildContext context,
    LibraryKind? selected,
    BooksLoaded? books,
    LibraryFeedState feed,
  ) {
    bool wants(LibraryKind kind) => selected == null || selected == kind;
    final entries = <_FeedEntry>[];

    if (wants(LibraryKind.book)) {
      final allBooks = books?.books ?? const <BookModel>[];
      // Keep the "All" feed mixed: show a taste of the catalogue, not 20 rows
      // of books before the first track or story.
      final visibleBooks =
          selected == LibraryKind.book ? allBooks : allBooks.take(8);
      for (final book in visibleBooks) {
        entries.add(_BookEntry(book));
      }
    }
    if (wants(LibraryKind.music)) {
      for (final track in feed.music) {
        final locked = track['isLocked'] == true;
        entries.add(
          _MediaEntry(
            kind: LibraryKind.music,
            icon: KidIcons.music_note_rounded,
            title: _text(track['title']) ?? 'Untitled',
            subtitle: _text(track['artist']),
            imageUrl: _text(track['coverUrl']),
            isLocked: locked,
            onTap: () => context.push(AppRoutes.music),
          ),
        );
      }
    }
    if (wants(LibraryKind.story)) {
      for (final story in feed.stories) {
        final locked = story['isLocked'] == true;
        final category = _text(story['category']);
        entries.add(
          _MediaEntry(
            kind: LibraryKind.story,
            icon: KidIcons.auto_stories_rounded,
            title: _text(story['title']) ?? 'Untitled',
            subtitle: category ?? _text(story['description']),
            imageUrl: _text(story['coverUrl']),
            isLocked: locked,
            onTap: () {
              final id = _text(story['id']);
              if (id == null) return;
              context.push(AppRoutes.storyDetail.replaceFirst(':id', id));
            },
          ),
        );
      }
    }
    if (wants(LibraryKind.healthTip)) {
      for (final tip in feed.healthTips) {
        entries.add(
          _MediaEntry(
            kind: LibraryKind.healthTip,
            icon: KidIcons.medical_services_rounded,
            title: _text(tip['title']) ?? 'Health tip',
            subtitle: _text(tip['description']),
            emoji: _text(tip['emoji']),
            onTap: () => context.push(AppRoutes.myDoctor),
          ),
        );
      }
    }
    if (wants(LibraryKind.achievement)) {
      for (final achievement in feed.achievements) {
        final points = achievement['points'];
        entries.add(
          _MediaEntry(
            kind: LibraryKind.achievement,
            icon: KidIcons.shield_rounded,
            title: _text(achievement['title']) ?? 'Achievement',
            subtitle: points == null ? null : '$points points',
            emoji: _text(achievement['emoji']),
            onTap: () => context.push(AppRoutes.myCaptain),
          ),
        );
      }
    }
    if (wants(LibraryKind.habit)) {
      for (final habit in feed.habits) {
        entries.add(
          _MediaEntry(
            kind: LibraryKind.habit,
            icon: KidIcons.task_alt_rounded,
            title: _text(habit['title']) ?? 'Habit',
            subtitle: _text(habit['category']),
            emoji: _text(habit['emoji']),
            onTap: () => context.push(AppRoutes.habits),
          ),
        );
      }
    }
    return entries;
  }

  String? _text(Object? value) {
    if (value is String && value.trim().isNotEmpty) return value.trim();
    return null;
  }

  Widget _entryTile(_FeedEntry entry) {
    return switch (entry) {
      _BookEntry(:final book) => _bookListTile(book),
      _MediaEntry media => _mediaTile(media),
    };
  }

  Widget _mediaTile(_MediaEntry entry) {
    final imageUrl = entry.imageUrl;
    final hasImage = imageUrl != null && imageUrl.trim().isNotEmpty;

    return AnimatedPressable(
      onTap: entry.onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 104),
        decoration: BoxDecoration(
          color: CalmTokens.surfaceCard,
          borderRadius: BorderRadius.circular(CalmTokens.radiusCard),
          border: Border.all(color: CalmTokens.line),
          boxShadow: CalmTokens.cardShadow,
        ),
        clipBehavior: Clip.antiAlias,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 96,
                child: hasImage
                    ? CachedNetworkImage(
                        imageUrl: AppConstants.resolveUrl(imageUrl),
                        fit: BoxFit.cover,
                        alignment: Alignment.topCenter,
                        memCacheWidth: 192,
                        memCacheHeight: 208,
                        placeholder: (_, _) =>
                            _MediaPlaceholder(entry: entry),
                        errorWidget: (_, _, _) =>
                            _MediaPlaceholder(entry: entry),
                      )
                    : _MediaPlaceholder(entry: entry),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          _MetaTag(
                            label: entry.kind.label.toUpperCase(),
                            background: CalmTokens.surfaceMuted,
                            foreground: CalmTokens.inkMuted,
                            icon: entry.icon,
                          ),
                          if (entry.isLocked)
                            const _MetaTag(
                              label: 'LOCKED',
                              background: CalmTokens.surfaceMuted,
                              foreground: CalmTokens.inkMuted,
                              icon: KidIcons.lock_rounded,
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        entry.title,
                        style: AppStyles.baloo2(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: CalmTokens.ink,
                          height: 1.15,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (entry.subtitle != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          entry.subtitle!,
                          style: AppStyles.nunito(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: CalmTokens.inkMuted,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Center(
                  child: KidIcon(KidIcons.arrow_forward_ios_rounded,
                    size: 15,
                    color: CalmTokens.inkFaint,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bookListTile(BookModel book) {
    final resolvedCover = book.coverUrl != null
        ? AppConstants.resolveUrl(book.coverUrl!)
        : null;
    final isAudio = book.audioFile != null;
    final isLocked = book.isLocked ?? false;
    final authorName =
        book.authors.isNotEmpty ? book.authors.first.name : null;
    final meta = <String>[];
    if (isAudio) {
      final secs = book.audioFile!.durationSeconds;
      final m = secs ~/ 60;
      if (m > 0) meta.add('$m min');
    }
    if (book.categories.isNotEmpty) meta.add(book.categories.first.name);

    return AnimatedPressable(
      onTap: () =>
          context.push(AppRoutes.bookDetail.replaceFirst(':id', book.id)),
      child: Container(
        constraints: const BoxConstraints(minHeight: 132),
        decoration: BoxDecoration(
          color: CalmTokens.surfaceCard,
          borderRadius: BorderRadius.circular(CalmTokens.radiusCard),
          border: Border.all(color: CalmTokens.line),
          boxShadow: CalmTokens.cardShadow,
        ),
        clipBehavior: Clip.antiAlias,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 100,
                child: resolvedCover != null
                    ? CachedNetworkImage(
                        imageUrl: resolvedCover,
                        fit: BoxFit.cover,
                        alignment: Alignment.topCenter,
                        memCacheWidth: 200,
                        memCacheHeight: 268,
                        placeholder: (_, _) => const _CoverPlaceholder(),
                        errorWidget: (_, _, _) => const _CoverPlaceholder(),
                      )
                    : const _CoverPlaceholder(),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          if (book.isPremium)
                            const _MetaTag(
                              label: 'PREMIUM',
                              background: AppTheme.gold,
                              foreground: AppTheme.deepNavy,
                            ),
                          if (isAudio)
                            const _MetaTag(
                              label: 'AUDIO',
                              background: Color(0x262D7FF9),
                              foreground: CalmTokens.sky,
                            ),
                          if (isLocked)
                            const _MetaTag(
                              label: 'LOCKED',
                              background: CalmTokens.surfaceMuted,
                              foreground: CalmTokens.inkMuted,
                              icon: KidIcons.lock_rounded,
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        book.title,
                        style: AppStyles.baloo2(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: CalmTokens.ink,
                          height: 1.15,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (authorName != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          'by $authorName',
                          style: AppStyles.nunito(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: CalmTokens.inkMuted,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      if (book.avgRating > 0 || meta.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            if (book.avgRating > 0) ...[
                              const KidIcon(KidIcons.star_rounded,
                                size: 16,
                                color: CalmTokens.sunshine,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                book.avgRating.toStringAsFixed(1),
                                style: AppStyles.nunito(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: CalmTokens.ink,
                                ),
                              ),
                              const SizedBox(width: 10),
                            ],
                            if (meta.isNotEmpty)
                              Flexible(
                                child: Text(
                                  meta.join(' · '),
                                  style: AppStyles.nunito(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: CalmTokens.inkMuted,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Center(
                  child: KidIcon(KidIcons.arrow_forward_ios_rounded,
                    size: 15,
                    color: CalmTokens.inkFaint,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LibraryHub extends StatelessWidget {
  const _LibraryHub();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CalmSectionHeader(title: 'Content', padding: EdgeInsets.zero),
        SizedBox(height: 10),
        LibraryContentGrid(),
      ],
    );
  }
}

class _KindChips extends StatelessWidget {
  final List<LibraryKind> kinds;
  final LibraryKind? selected;
  final ValueChanged<LibraryKind?> onSelected;

  const _KindChips({
    required this.kinds,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final options = <LibraryKind?>[null, ...kinds];
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.zero,
        itemCount: options.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final kind = options[index];
          final active = kind == selected;
          return AnimatedPressable(
            onTap: () => onSelected(kind),
            pressedScale: 0.96,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: active ? CalmTokens.sunshine : CalmTokens.surfaceCard,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: active ? CalmTokens.sunshine : CalmTokens.line,
                ),
              ),
              child: Text(
                kind?.label ?? 'All',
                style: AppStyles.nunito(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: active ? CalmTokens.ink : CalmTokens.inkMuted,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

sealed class _FeedEntry {
  const _FeedEntry();
}

class _BookEntry extends _FeedEntry {
  final BookModel book;
  const _BookEntry(this.book);
}

class _MediaEntry extends _FeedEntry {
  final LibraryKind kind;
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? imageUrl;
  final String? emoji;
  final bool isLocked;
  final VoidCallback onTap;

  const _MediaEntry({
    required this.kind,
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.imageUrl,
    this.emoji,
    this.isLocked = false,
  });
}

class _MediaPlaceholder extends StatelessWidget {
  final _MediaEntry entry;
  const _MediaPlaceholder({required this.entry});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: CalmTokens.surfaceMuted,
      alignment: Alignment.center,
      child: entry.emoji != null
          ? Text(entry.emoji!, style: const TextStyle(fontSize: 30))
          : KidIcon(entry.icon, size: 30, color: CalmTokens.inkFaint),
    );
  }
}

class _CoverPlaceholder extends StatelessWidget {
  const _CoverPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: CalmTokens.surfaceMuted,
      child: const Center(
        child: KidIcon(KidIcons.menu_book_rounded,
          color: CalmTokens.inkFaint,
          size: 30,
        ),
      ),
    );
  }
}

class _MetaTag extends StatelessWidget {
  final String label;
  final Color background;
  final Color foreground;
  final IconData? icon;

  const _MetaTag({
    required this.label,
    required this.background,
    required this.foreground,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            KidIcon(icon!, size: 10, color: foreground),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: AppStyles.nunito(
              fontSize: 9,
              fontWeight: FontWeight.w800,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _InlineError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: CalmTokens.surfaceCard,
        borderRadius: BorderRadius.circular(CalmTokens.radiusCard),
        border: Border.all(color: CalmTokens.line),
      ),
      child: Row(
        children: [
          const KidIcon(KidIcons.wifi_off_rounded,
            size: 20,
            color: CalmTokens.inkMuted,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Books could not load. $message',
              style: AppStyles.nunito(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: CalmTokens.inkMuted,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: Text(
              'Retry',
              style: AppStyles.nunito(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: CalmTokens.sky,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BookListSkeleton extends StatelessWidget {
  const _BookListSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < 4; i++)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: ShimmerListTile(),
          ),
      ],
    );
  }
}

class _EndOfListLabel extends StatelessWidget {
  const _EndOfListLabel();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        "You've reached the end",
        style: AppStyles.nunito(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: CalmTokens.inkFaint,
        ),
      ),
    );
  }
}
