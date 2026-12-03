import 'dart:async';

import 'package:naik_mobile/shared/icons/kid_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:naik_mobile/shared/styles.dart';
import '../../../core/di/injection.dart';
import '../../../core/navigation/app_router.dart';
import '../../../core/network/api_error.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../shared/animations/animated_widgets.dart';
import '../../../shared/models/models.dart';
import '../../../core/theme/kids_design_tokens.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../data/discovery_repository.dart';
import '../presentation/discovery_cubit.dart';
import '../domain/discovery_state.dart';
import '../../music/data/music_repository.dart';
import '../../my_captain/data/my_captain_repository.dart';
import '../../my_doctor/data/my_doctor_repository.dart';
import '../../offline/presentation/offline_cubit.dart';
import '../../storytelling/data/storytelling_repository.dart';

enum _SearchKind { all, book, music, story, captain, doctor }

class SearchResultsScreen extends StatefulWidget {
  final String query;
  const SearchResultsScreen({super.key, this.query = ''});

  @override
  State<SearchResultsScreen> createState() => _SearchResultsScreenState();
}

class _SearchResultsScreenState extends State<SearchResultsScreen> {
  final _searchController = TextEditingController();
  String? _selectedCategoryId;
  String? _selectedLanguage;
  _SearchKind _selectedKind = _SearchKind.all;

  Timer? _debounce;
  bool _isLoading = false;
  bool _hasSearched = false;
  String? _error;
  int _searchSeq = 0;

  // Cached catalogs for instant first-letter live search (like Google).
  Future<void>? _catalogLoad;
  List<BookModel> _cachedBooks = const [];
  List<Map<String, dynamic>> _cachedMusic = const [];
  List<Map<String, dynamic>> _cachedStories = const [];
  List<Map<String, dynamic>> _cachedCaptain = const [];
  List<Map<String, dynamic>> _cachedDoctor = const [];

  List<BookModel> _books = const [];
  List<Map<String, dynamic>> _music = const [];
  List<Map<String, dynamic>> _stories = const [];
  List<Map<String, dynamic>> _captain = const [];
  List<Map<String, dynamic>> _doctor = const [];

  @override
  void initState() {
    super.initState();
    _searchController.text = widget.query;
    final cubit = context.read<DiscoveryCubit>();
    final discoveryState = cubit.state;
    if (discoveryState is CategoriesLoaded) {
      _cachedBooks = discoveryState.books;
      _cachedMusic = discoveryState.music;
      _cachedStories = discoveryState.stories;
    } else {
      cubit.loadCategories();
    }
    _catalogLoad = _preloadCatalog();
    if (widget.query.trim().isNotEmpty) {
      _runSearch(widget.query.trim());
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _preloadCatalog() async {
    Future<List<Map<String, dynamic>>> safeList(
      Future<List<Map<String, dynamic>>> Function() fn,
    ) async {
      try {
        return await fn();
      } catch (_) {
        return const [];
      }
    }

    final results = await Future.wait<List<Map<String, dynamic>>>([
      safeList(() => getIt<MusicRepository>().getMusic()),
      safeList(() => getIt<StorytellingRepository>().getStories()),
      safeList(() => getIt<MyCaptainRepository>().getAchievements()),
      safeList(() => getIt<MyDoctorRepository>().getHealthTips()),
      safeList(() => getIt<MyDoctorRepository>().getDoctors()),
    ]);
    if (!mounted) return;
    _cachedMusic = results[0];
    _cachedStories = results[1];
    _cachedCaptain = results[2];
    _cachedDoctor = <Map<String, dynamic>>[...results[3], ...results[4]];
  }

  void _onQueryChanged(String value) {
    setState(() {});
    _debounce?.cancel();
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      _searchSeq++;
      setState(() {
        _isLoading = false;
        _hasSearched = false;
        _error = null;
        _books = const [];
        _music = const [];
        _stories = const [];
        _captain = const [];
        _doctor = const [];
      });
      return;
    }
    // Instant local match on the very first letter while debouncing backend.
    _applyLocalMatches(trimmed);
    _debounce = Timer(const Duration(milliseconds: 220), () {
      _runSearch(trimmed);
    });
  }

  void _applyLocalMatches(String query) {
    final needle = query.toLowerCase();
    final localBooks = _rankBooks(_filterBooks(_cachedBooks, needle), needle);
    final localMusic = _filterAndRank(
      _cachedMusic,
      needle,
      const ['title', 'artist', 'genre', 'description'],
    );
    final localStories = _filterAndRank(
      _cachedStories,
      needle,
      const ['title', 'description', 'category', 'author'],
    );
    final localCaptain = _filterAndRank(
      _cachedCaptain,
      needle,
      const ['title', 'name', 'badgeName', 'description'],
    );
    final localDoctor = _filterAndRank(
      _cachedDoctor,
      needle,
      const ['title', 'name', 'specialty', 'content', 'bio', 'description'],
    );

    setState(() {
      _hasSearched = true;
      _error = null;
      _books = localBooks;
      _music = localMusic;
      _stories = localStories;
      _captain = localCaptain;
      _doctor = localDoctor;
    });
  }

  Future<void> _runSearch(String rawQuery) async {
    final query = rawQuery.trim();
    if (query.isEmpty) return;
    final seq = ++_searchSeq;

    final hasLocalResults = _totalCount > 0;
    setState(() {
      _isLoading = !hasLocalResults;
      _hasSearched = true;
      _error = null;
    });

    final needle = query.toLowerCase();
    var bookFailed = false;
    String? firstError;

    final booksFuture = () async {
      try {
        return await getIt<DiscoveryRepository>().searchBooks(
          query: query,
          categoryId: _selectedCategoryId,
          language: _selectedLanguage,
        );
      } catch (e) {
        bookFailed = true;
        firstError = mapApiError(e).message;
        return _filterBooks(_cachedBooks, needle);
      }
    }();

    await Future.wait<void>([
      _catalogLoad ?? Future<void>.value(),
      booksFuture.then((remoteBooks) {
        if (!mounted || seq != _searchSeq) return;
        final mergedBooks = <String, BookModel>{
          for (final b in remoteBooks) b.id: b,
          for (final b in _filterBooks(_cachedBooks, needle)) b.id: b,
        }.values.toList();
        _books = _rankBooks(mergedBooks, needle);
      }),
    ]);

    if (!mounted || seq != _searchSeq) return;

    final music = _filterAndRank(
      _cachedMusic,
      needle,
      const ['title', 'artist', 'genre', 'description'],
    );
    final stories = _filterAndRank(
      _cachedStories,
      needle,
      const ['title', 'description', 'category', 'author'],
    );
    final captain = _filterAndRank(
      _cachedCaptain,
      needle,
      const ['title', 'name', 'badgeName', 'description'],
    );
    final doctor = _filterAndRank(
      _cachedDoctor,
      needle,
      const ['title', 'name', 'specialty', 'content', 'bio', 'description'],
    );

    final allEmpty = _books.isEmpty &&
        music.isEmpty &&
        stories.isEmpty &&
        captain.isEmpty &&
        doctor.isEmpty;

    setState(() {
      _isLoading = false;
      _music = music;
      _stories = stories;
      _captain = captain;
      _doctor = doctor;
      _error = (bookFailed && allEmpty) ? firstError : null;
    });
  }

  List<BookModel> _filterBooks(List<BookModel> books, String needle) {
    return books.where((b) {
      if (_selectedCategoryId != null &&
          !b.categories.any((c) => c.id == _selectedCategoryId)) {
        return false;
      }
      if (_selectedLanguage != null &&
          _selectedLanguage!.isNotEmpty &&
          b.language.toLowerCase() != _selectedLanguage!.toLowerCase()) {
        return false;
      }
      if (b.title.toLowerCase().contains(needle)) return true;
      if (b.authors.any((a) => a.name.toLowerCase().contains(needle))) {
        return true;
      }
      return false;
    }).toList();
  }

  List<BookModel> _rankBooks(List<BookModel> books, String needle) {
    final sorted = List<BookModel>.from(books);
    sorted.sort((a, b) {
      final sa = _matchScore(a.title, needle);
      final sb = _matchScore(b.title, needle);
      if (sa != sb) return sa.compareTo(sb);
      return a.title.toLowerCase().compareTo(b.title.toLowerCase());
    });
    return sorted;
  }

  List<Map<String, dynamic>> _filterAndRank(
    List<Map<String, dynamic>> items,
    String needle,
    List<String> keys,
  ) {
    final scored = <(int, String, Map<String, dynamic>)>[];
    for (final item in items) {
      if (_selectedLanguage != null && _selectedLanguage!.isNotEmpty) {
        final lang = item['language']?.toString().toLowerCase();
        if (lang != null &&
            lang.isNotEmpty &&
            lang != _selectedLanguage!.toLowerCase()) {
          continue;
        }
      }
      var bestScore = 99;
      for (var i = 0; i < keys.length; i++) {
        final v = item[keys[i]];
        if (v is String && v.toLowerCase().contains(needle)) {
          final score = _matchScore(v, needle) + (i == 0 ? 0 : 3);
          if (score < bestScore) bestScore = score;
        }
      }
      if (bestScore < 99) {
        final primary = (item[keys.first] ?? '').toString().toLowerCase();
        scored.add((bestScore, primary, item));
      }
    }
    scored.sort((a, b) {
      final c = a.$1.compareTo(b.$1);
      return c != 0 ? c : a.$2.compareTo(b.$2);
    });
    return [for (final s in scored) s.$3];
  }

  int _matchScore(String text, String needle) {
    final lower = text.toLowerCase();
    if (lower.startsWith(needle)) return 0;
    if (lower.contains(' $needle')) return 1;
    return 2;
  }

  int get _totalCount =>
      _books.length +
      _music.length +
      _stories.length +
      _captain.length +
      _doctor.length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: KidsIconButton(
            tooltip: 'Back',
            onTap: () => context.pop(),
            child: const KidIcon(KidIcons.arrow_back_rounded, color: CalmTokens.ink),
          ),
        ),
        title: Container(
          decoration: BoxDecoration(
            color: CalmTokens.surfaceCard,
            borderRadius: BorderRadius.circular(KidsDesignTokens.radiusInput),
            border: Border.all(color: CalmTokens.line),
          ),
          child: TextField(
            controller: _searchController,
            autofocus: true,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Search books, music, stories...',
              hintStyle: AppStyles.nunito(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppTheme.silver,
              ),
              prefixIcon: const Padding(
                padding: EdgeInsets.all(14),
                child: KidIcon(KidIcons.search_rounded,
                    size: 20, color: CalmTokens.inkMuted),
              ),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      tooltip: 'Clear',
                      icon: const KidIcon(
                        KidIcons.close_rounded,
                        size: 18,
                        color: CalmTokens.inkMuted,
                      ),
                      onPressed: () {
                        _searchController.clear();
                        _onQueryChanged('');
                      },
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onChanged: _onQueryChanged,
            onSubmitted: (v) {
              _debounce?.cancel();
              _runSearch(v);
            },
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: KidsIconButton(
              tooltip: 'Filters',
              onTap: () => _showFilters(context),
              child: const Center(
                child: Text('⚙️', style: TextStyle(fontSize: 18)),
              ),
            ),
          ),
        ],
      ),
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_isLoading) {
      return const LoadingMascot(message: 'Searching...');
    }
    if (_error != null) {
      return FunErrorState(
        message: _error!,
        onRetry: () => _runSearch(_searchController.text),
      );
    }
    if (!_hasSearched) {
      return const FunEmptyState(
        emoji: '🔍',
        title: 'Search all content',
        subtitle: 'Type any letter to search Books, Anasheed, Stories, Captain & Doctor',
      );
    }
    if (_totalCount == 0) {
      return const FunEmptyState(
        emoji: '😕',
        title: 'No results',
        subtitle: 'Try different keywords',
      );
    }

    final showBooks =
        _books.isNotEmpty &&
        (_selectedKind == _SearchKind.all || _selectedKind == _SearchKind.book);
    final showMusic =
        _music.isNotEmpty &&
        (_selectedKind == _SearchKind.all || _selectedKind == _SearchKind.music);
    final showStories =
        _stories.isNotEmpty &&
        (_selectedKind == _SearchKind.all || _selectedKind == _SearchKind.story);
    final showCaptain =
        _captain.isNotEmpty &&
        (_selectedKind == _SearchKind.all ||
            _selectedKind == _SearchKind.captain);
    final showDoctor =
        _doctor.isNotEmpty &&
        (_selectedKind == _SearchKind.all ||
            _selectedKind == _SearchKind.doctor);

    final filteredEmpty =
        !showBooks && !showMusic && !showStories && !showCaptain && !showDoctor;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$_totalCount found',
            style: AppStyles.nunito(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.darkNavy,
            ),
          ),
          const SizedBox(height: 10),
          _buildKindChips(),
          const SizedBox(height: 12),
          Expanded(
            child: filteredEmpty
                ? const FunEmptyState(
                    emoji: '😕',
                    title: 'No results in this section',
                    subtitle: 'Try selecting All',
                  )
                : ListView(
                    padding: const EdgeInsets.only(bottom: 36),
                    children: [
                      if (showBooks) ...[
                        _SectionHeader(
                          title: 'Books (${_books.length})',
                          emoji: '📚',
                        ),
                        const SizedBox(height: 10),
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            childAspectRatio: 0.5,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                          ),
                          itemCount: _books.length,
                          itemBuilder: (context, index) {
                            final book = _books[index];
                            final isDownloaded = context
                                .watch<OfflineCubit>()
                                .isBookDownloaded(book.id);
                            return KidsBookCard(
                              title: book.title,
                              coverUrl: book.coverUrl,
                              authorName: book.authors.isNotEmpty
                                  ? book.authors.first.name
                                  : null,
                              rating: book.avgRating,
                              isAudio: book.audioFile?.fileUrl != null &&
                                  book.audioFile!.fileUrl.isNotEmpty,
                              isDownloaded: isDownloaded,
                              onTap: () => context.push(
                                AppRoutes.bookDetail.replaceFirst(':id', book.id),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 20),
                      ],
                      if (showMusic) ...[
                        _SectionHeader(
                          title: 'Anasheed (${_music.length})',
                          emoji: '🎵',
                        ),
                        const SizedBox(height: 8),
                        for (var i = 0; i < _music.length; i++)
                          _SearchListTile(
                            title: _music[i]['title']?.toString() ?? 'Untitled',
                            subtitle: _music[i]['artist']?.toString() ??
                                _music[i]['genre']?.toString() ??
                                'Anasheed',
                            emoji: '🎵',
                            accent: CalmTokens.sky,
                            onTap: () => context.push(
                              AppRoutes.musicPlayer,
                              extra: {
                                ..._music[i],
                                'playlist': _music,
                                'index': i,
                              },
                            ),
                          ),
                        const SizedBox(height: 16),
                      ],
                      if (showStories) ...[
                        _SectionHeader(
                          title: 'Storytelling (${_stories.length})',
                          emoji: '📖',
                        ),
                        const SizedBox(height: 8),
                        for (final story in _stories)
                          _SearchListTile(
                            title: story['title']?.toString() ?? 'Story',
                            subtitle: story['description']?.toString() ??
                                story['category']?.toString() ??
                                'Storytelling',
                            emoji: '📖',
                            accent: CalmTokens.sunshine,
                            onTap: () {
                              final id = story['id']?.toString() ?? '';
                              if (id.isNotEmpty) {
                                context.push(
                                  AppRoutes.storyDetail.replaceFirst(':id', id),
                                );
                              } else {
                                context.push(AppRoutes.storytelling);
                              }
                            },
                          ),
                        const SizedBox(height: 16),
                      ],
                      if (showCaptain) ...[
                        _SectionHeader(
                          title: 'My Captain (${_captain.length})',
                          emoji: '🧭',
                        ),
                        const SizedBox(height: 8),
                        for (final item in _captain)
                          _SearchListTile(
                            title: item['title']?.toString() ??
                                item['name']?.toString() ??
                                item['badgeName']?.toString() ??
                                'Achievement',
                            subtitle: item['description']?.toString() ??
                                'My Captain',
                            emoji: '🧭',
                            accent: CalmTokens.mint,
                            onTap: () => context.push(AppRoutes.myCaptain),
                          ),
                        const SizedBox(height: 16),
                      ],
                      if (showDoctor) ...[
                        _SectionHeader(
                          title: 'My Doctor (${_doctor.length})',
                          emoji: '🩺',
                        ),
                        const SizedBox(height: 8),
                        for (final item in _doctor)
                          _SearchListTile(
                            title: item['title']?.toString() ??
                                item['name']?.toString() ??
                                'Health Tip',
                            subtitle: item['specialty']?.toString() ??
                                item['category']?.toString() ??
                                item['content']?.toString() ??
                                item['description']?.toString() ??
                                'My Doctor',
                            emoji: '🩺',
                            accent: CalmTokens.coral,
                            onTap: () => context.push(AppRoutes.myDoctor),
                          ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildKindChips() {
    final chips = <(_SearchKind, String)>[
      (_SearchKind.all, 'All ($_totalCount)'),
      if (_books.isNotEmpty) (_SearchKind.book, 'Books (${_books.length})'),
      if (_music.isNotEmpty) (_SearchKind.music, 'Anasheed (${_music.length})'),
      if (_stories.isNotEmpty)
        (_SearchKind.story, 'Stories (${_stories.length})'),
      if (_captain.isNotEmpty)
        (_SearchKind.captain, 'My Captain (${_captain.length})'),
      if (_doctor.isNotEmpty)
        (_SearchKind.doctor, 'My Doctor (${_doctor.length})'),
    ];
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: chips.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final (kind, label) = chips[index];
          final selected = _selectedKind == kind;
          return ChoiceChip(
            label: Text(
              label,
              style: AppStyles.nunito(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: selected ? CalmTokens.ink : CalmTokens.inkMuted,
              ),
            ),
            selected: selected,
            selectedColor: CalmTokens.sunshine,
            backgroundColor: CalmTokens.surfaceCard,
            side: BorderSide(
              color: selected ? CalmTokens.sunshine : CalmTokens.line,
            ),
            onSelected: (_) => setState(() => _selectedKind = kind),
          );
        },
      ),
    );
  }

  void _showFilters(BuildContext context) {
    final discovery = context.read<DiscoveryCubit>().state;
    final categories = discovery is CategoriesLoaded
        ? discovery.categories
        : <CategoryModel>[];

    showBariisaaSheet(
      context: context,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: CalmTokens.surfaceCard,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(CalmTokens.radiusSheet),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: CalmTokens.lineStrong,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Filter search',
                  style: AppStyles.baloo2(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: CalmTokens.ink,
                  ),
                ),
                const SizedBox(height: 16),
                _FilterField(
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedCategoryId,
                      isExpanded: true,
                      hint: Text(
                        'All categories',
                        style: AppStyles.nunito(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: CalmTokens.inkMuted,
                        ),
                      ),
                      items: [
                        const DropdownMenuItem(
                            value: null, child: Text('All categories')),
                        for (final c in categories)
                          DropdownMenuItem(value: c.id, child: Text(c.name)),
                      ],
                      onChanged: (v) => _selectedCategoryId = v,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _FilterField(
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedLanguage,
                      isExpanded: true,
                      hint: Text(
                        'Any language',
                        style: AppStyles.nunito(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: CalmTokens.inkMuted,
                        ),
                      ),
                      items: const [
                        DropdownMenuItem(value: null, child: Text('Any language')),
                        DropdownMenuItem(value: 'en', child: Text('English')),
                        DropdownMenuItem(value: 'om', child: Text('Afaan Oromoo')),
                        DropdownMenuItem(value: 'am', child: Text('አማርኛ')),
                        DropdownMenuItem(value: 'ar', child: Text('العربية')),
                      ],
                      onChanged: (v) => _selectedLanguage = v,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                AnimatedPrimaryButton(
                  label: 'Apply filters',
                  icon: KidIcons.search_rounded,
                  height: 52,
                  backgroundColor: CalmTokens.sunshine,
                  textColor: CalmTokens.ink,
                  onPressed: () {
                    Navigator.pop(ctx);
                    if (_searchController.text.trim().isNotEmpty) {
                      _runSearch(_searchController.text);
                    }
                  },
                ),
                const SizedBox(height: 4),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _selectedCategoryId = null;
                      _selectedLanguage = null;
                    });
                    Navigator.pop(ctx);
                    if (_searchController.text.trim().isNotEmpty) {
                      _runSearch(_searchController.text);
                    }
                  },
                  child: Text(
                    'Clear filters',
                    style: AppStyles.nunito(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: CalmTokens.sky,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String emoji;
  const _SectionHeader({required this.title, required this.emoji});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 18)),
        const SizedBox(width: 8),
        Text(
          title,
          style: AppStyles.baloo2(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppTheme.darkNavy,
          ),
        ),
      ],
    );
  }
}

class _SearchListTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final String emoji;
  final Color accent;
  final VoidCallback onTap;

  const _SearchListTile({
    required this.title,
    required this.subtitle,
    required this.emoji,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: CalmTokens.surfaceCard,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: CalmTokens.line),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(emoji, style: const TextStyle(fontSize: 20)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppStyles.nunito(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: CalmTokens.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppStyles.nunito(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: CalmTokens.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const KidIcon(
                  KidIcons.chevron_right_rounded,
                  size: 20,
                  color: CalmTokens.inkMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterField extends StatelessWidget {
  final Widget child;
  const _FilterField({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      decoration: BoxDecoration(
        color: CalmTokens.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: CalmTokens.line),
      ),
      child: child,
    );
  }
}
