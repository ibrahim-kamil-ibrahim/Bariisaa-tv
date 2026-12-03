import 'package:naik_mobile/shared/icons/kid_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../core/navigation/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/animations/animated_widgets.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../presentation/favorites_cubit.dart';
import '../domain/favorites_state.dart';
import '../../screen_theme/themed_screen_scaffold.dart';
import '../../offline/presentation/offline_cubit.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  @override
  void initState() {
    super.initState();
    context.read<FavoritesCubit>().loadFavorites();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: BariisaaAppBar(calm: true,
        title: 'Favorites',
      ),
      body: ThemedScreenScaffold(
        screenKey: 'favorites',
        child: BlocBuilder<FavoritesCubit, FavoritesState>(
          builder: (context, state) {
            if (state is FavoritesLoading) {
              return GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 0.5,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemCount: 4,
                itemBuilder: (_, _) => const ShimmerBookCard(),
              );
            }
            if (state is FavoritesError) {
              return FunErrorState(
                message: state.message,
                onRetry: () => context.read<FavoritesCubit>().loadFavorites(),
              );
            }
            if (state is FavoritesLoaded) {
              if (state.books.isEmpty) {
                return FunEmptyState(
                  icon: KidIcons.favorite_border_rounded,
                  title: 'No favorites yet',
                  subtitle: 'Tap the heart on any book to save it here.',
                  action: AnimatedPrimaryButton(
                    label: 'Explore books',
                    icon: KidIcons.explore_rounded,
                    onPressed: () => context.push(AppRoutes.discovery),
                  ),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: () async {
                        context.read<FavoritesCubit>().loadFavorites();
                      },
                      child: GridView.builder(
                        padding: const EdgeInsets.all(16),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              childAspectRatio: 0.5,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                            ),
                        itemCount: state.books.length,
                        itemBuilder: (context, index) {
                          final book = state.books[index];
                          final isDownloaded = context
                              .watch<OfflineCubit>()
                              .isBookDownloaded(book.id);
                          return Stack(
                            children: [
                              KidsBookCard(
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
                                  AppRoutes.bookDetail.replaceFirst(
                                    ':id',
                                    book.id,
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 4,
                                right: 4,
                                child: GestureDetector(
                                  onTap: () => context
                                      .read<FavoritesCubit>()
                                      .removeFavorite(book.id),
                                  child: Container(
                                    width: 40,
                                    height: 40,
                                    decoration: AppTheme.funButtonDecoration(
                                      AppTheme.playfulRed,
                                    ),
                                    child: const Center(
                                      child: Text(
                                        '⭐',
                                        style: TextStyle(fontSize: 20),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ],
              );
            }
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }
}
