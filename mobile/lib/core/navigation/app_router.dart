import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../features/splash/presentation/splash_screen.dart';
import '../di/injection.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/signup_screen.dart';
import '../../features/auth/presentation/auth_cubit.dart';
import '../../features/auth/domain/auth_state.dart';
import '../../features/discovery/presentation/discovery_screen.dart';
import '../../features/discovery/presentation/book_detail_screen.dart';
import '../../features/discovery/presentation/search_results_screen.dart';
import '../../features/discovery/presentation/category_browse_screen.dart';
import '../../features/favorites/presentation/favorites_screen.dart';
import '../../features/history/presentation/history_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/profile/presentation/edit_profile_screen.dart';
import '../../features/profile/presentation/devices_screen.dart';
import '../../features/avatar_admin/data/avatar_admin_repository.dart';
import '../../features/avatar_admin/presentation/avatar_admin_cubit.dart';
import '../../features/avatar_admin/presentation/avatar_admin_screen.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/subscription/presentation/paywall_screen.dart';
import '../../features/subscription/presentation/plans_screen.dart';
import '../../features/subscription/presentation/payment_screen.dart';
import '../../features/subscription/presentation/payment_success_screen.dart';
import '../../features/subscription/presentation/payment_failure_screen.dart';
import '../../features/subscription/presentation/payment_pending_screen.dart';
import '../../features/subscription/presentation/checkout_webview_screen.dart';
import '../../features/subscription/presentation/payment_history_screen.dart';
import '../../features/offline/presentation/download_manager_screen.dart';
import '../../features/reviews/presentation/reviews_screen.dart';
import '../../features/reviews/presentation/write_review_screen.dart';
import '../../features/author_profile/presentation/author_profile_screen.dart';
import '../../features/audio_player/presentation/audio_player_screen.dart';
import '../../features/ebook_reader/presentation/ebook_reader_screen.dart';
import '../../features/ebook_reader/presentation/ebook_reader_cubit.dart';
import '../../features/ebook_reader/data/ebook_reader_repository.dart';
import '../../features/storytelling/presentation/storytelling_screen.dart';
import '../../features/storytelling/presentation/story_detail_screen.dart';
import '../../features/music/presentation/music_screen.dart';
import '../../features/music/presentation/music_player_screen.dart';
import '../../features/my_doctor/presentation/my_doctor_screen.dart';
import '../../features/my_captain/presentation/my_captain_screen.dart';
import '../../features/leaderboard/data/leaderboard_repository.dart';
import '../../features/leaderboard/presentation/leaderboard_cubit.dart';
import '../../features/leaderboard/presentation/leaderboard_screen.dart';
import '../../features/habits/presentation/habits_screen.dart';
import '../../features/parent/presentation/parent_zone_screen.dart';
import '../../features/parent/presentation/parent_pin_screen.dart';
import '../../features/parent/presentation/parent_identity_screen.dart';
import '../../features/parent/presentation/national_id_consent_screen.dart';
import '../../features/parent/presentation/national_id_browser_screen.dart';
import '../../features/parent/domain/parent_identity_models.dart';
import '../../features/books/presentation/books_screen.dart';
import '../../features/messaging/presentation/conversations_list_screen.dart';
import '../../features/messaging/presentation/chat_room_screen.dart';
import '../../features/media/presentation/video_player_screen.dart';
import '../../shared/models/models.dart';
import '../../shared/widgets/menu_all_screen.dart';
import '../../shared/background/live_background.dart';
import '../../shared/icons/icon_gallery_screen.dart';

class AppRoutes {
  static const String splash = '/';
  static const String discovery = '/discovery';
  static const String login = '/login';
  static const String signup = '/signup';
  static const String favorites = '/favorites';
  static const String history = '/history';
  static const String profile = '/profile';
  static const String editProfile = '/edit-profile';
  static const String devices = '/devices';
  static const String avatarAdmin = '/avatar-studio';
  static const String notifications = '/notifications';
  static const String plans = '/plans';
  static const String paymentSuccess = '/payment-success';
  static const String paymentFailure = '/payment-failure';
  static const String paymentPending = '/payment-pending';
  static const String checkout = '/checkout';
  static const String paymentHistory = '/payment-history';
  static const String payment = '/payment';
  static const String paywall = '/paywall';
  static const String downloads = '/downloads';
  static const String bookDetail = '/book/:id';
  static const String searchResults = '/search';
  static const String categoryBrowse = '/category/:id';
  static const String authorProfile = '/author/:id';
  static const String reviews = '/reviews/:bookId';
  static const String writeReview = '/write-review/:bookId';
  static const String audioPlayer = '/audio-player';
  static const String ebookReader = '/ebook-reader';
  static const String books = '/books';
  static const String storytelling = '/storytelling';
  static const String storyDetail = '/storytelling/:id';
  static const String music = '/music';
  static const String musicPlayer = '/music-player';
  static const String myDoctor = '/my-doctor';
  static const String myCaptain = '/my-captain';
  static const String leaderboard = '/leaderboard';
  static const String habits = '/habits';
  static const String parentZone = '/parent-zone';
  static const String parentPin = '/parent-pin';
  static const String parentIdentity = '/verify-identity';
  static const String nationalIdConsent = '/national-id/consent';
  static const String nationalIdBrowser = '/national-id/browser';
  static const String menuAll = '/menu-all';
  static const String iconGallery = '/icon-gallery';
  static const String conversations = '/conversations';
  static const String chat = '/chat/:conversationId';
  static const String videoPlayer = '/video/:id';
}

final rootNavigatorKey = GlobalKey<NavigatorState>();

GoRouter? _cachedRouter;

GoRouter createRouter() {
  if (_cachedRouter != null) return _cachedRouter!;
  _cachedRouter = GoRouter(
    navigatorKey: rootNavigatorKey,
    observers: [LiveBackgroundRouteObserver()],
    initialLocation: AppRoutes.splash,
    redirect: (context, state) {
      final path = state.uri.path;
      const protectedPaths = [
        AppRoutes.editProfile,
        AppRoutes.devices,
        AppRoutes.avatarAdmin,
        AppRoutes.conversations,
        AppRoutes.chat,
        AppRoutes.paymentHistory,
        AppRoutes.bookDetail,
        AppRoutes.storyDetail,
        AppRoutes.musicPlayer,
        AppRoutes.audioPlayer,
        AppRoutes.ebookReader,
        AppRoutes.videoPlayer,
        AppRoutes.reviews,
        AppRoutes.writeReview,
      ];
      bool matchesPattern(String path, String pattern) {
        final pathSegs = path.split('/').where((s) => s.isNotEmpty).toList();
        final patSegs = pattern.split('/').where((s) => s.isNotEmpty).toList();
        if (pathSegs.length != patSegs.length) return false;
        for (var i = 0; i < patSegs.length; i++) {
          if (patSegs[i].startsWith(':')) continue;
          if (pathSegs[i] != patSegs[i]) return false;
        }
        return true;
      }

      final isProtected = protectedPaths.any((p) => matchesPattern(path, p));
      if (!isProtected) return null;
      final authState = getIt<AuthCubit>().state;
      if (authState is AuthGuest || authState is AuthSessionExpired) {
        return AppRoutes.login;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.books,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const BooksScreen(),
      ),
      GoRoute(
        path: AppRoutes.storytelling,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const StorytellingScreen(),
      ),
      GoRoute(
        path: AppRoutes.storyDetail,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final id = state.pathParameters['id'];
          if (id == null || id.isEmpty) {
            return const Scaffold(body: Center(child: Text('Story not found')));
          }
          return StoryDetailScreen(storyId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.music,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const MusicScreen(),
      ),
      GoRoute(
        path: AppRoutes.musicPlayer,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final extra = state.extra;
          if (extra is! Map<String, dynamic>) {
            return const Scaffold(
              body: Center(child: Text('No track provided')),
            );
          }
          final playlist =
              extra['playlist'] as List<Map<String, dynamic>>? ?? [];
          final index = extra['index'] as int? ?? 0;
          return MusicPlayerScreen(
            track: extra,
            playlist: playlist,
            index: index,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.myDoctor,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const MyDoctorScreen(),
      ),
      GoRoute(
        path: AppRoutes.myCaptain,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const MyCaptainScreen(),
      ),
      GoRoute(
        path: AppRoutes.leaderboard,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => BlocProvider(
          create: (_) => LeaderboardCubit(getIt<LeaderboardRepository>())
            ..load(),
          child: const LeaderboardScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.discovery,
        builder: (context, state) => const DiscoveryScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => BlocProvider.value(
          value: context.read<AuthCubit>(),
          child: const LoginScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.signup,
        builder: (context, state) => BlocProvider.value(
          value: context.read<AuthCubit>(),
          child: const SignupScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.menuAll,
        builder: (context, state) => const MenuAllScreen(),
      ),
      GoRoute(
        path: AppRoutes.iconGallery,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const IconGalleryScreen(),
      ),
      GoRoute(
        path: AppRoutes.habits,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const HabitsScreen(),
      ),
      GoRoute(
        path: AppRoutes.parentZone,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const ParentZoneScreen(),
      ),
      GoRoute(
        path: AppRoutes.parentPin,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const ParentPinScreen(),
      ),
      GoRoute(
        path: AppRoutes.parentIdentity,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const ParentIdentityScreen(),
      ),
      GoRoute(
        path: AppRoutes.nationalIdConsent,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const NationalIdConsentScreen(),
      ),
      GoRoute(
        path: AppRoutes.nationalIdBrowser,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final start = state.extra;
          if (start is! NationalIdStart) {
            return const Scaffold(
              body: Center(child: Text('Verification session expired.')),
            );
          }
          return NationalIdBrowserScreen(start: start);
        },
      ),
      GoRoute(
        path: AppRoutes.conversations,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const ConversationsListScreen(),
      ),
      GoRoute(
        path: AppRoutes.chat,
        builder: (context, state) {
          final conversationId = state.pathParameters['conversationId'];
          final otherUser = state.extra;
          if (conversationId == null || otherUser is! UserModel) {
            return const Scaffold(body: Center(child: Text('Invalid chat')));
          }
          return ChatRoomScreen(
            conversationId: conversationId,
            otherUser: otherUser,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.favorites,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const FavoritesScreen(),
      ),
      GoRoute(
        path: AppRoutes.profile,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.history,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) =>
            HistoryScreen(initialTab: state.uri.queryParameters['tab']),
      ),
      GoRoute(
        path: AppRoutes.notifications,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: AppRoutes.editProfile,
        builder: (context, state) => const EditProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.devices,
        builder: (context, state) => const DevicesScreen(),
      ),
      GoRoute(
        path: AppRoutes.avatarAdmin,
        builder: (context, state) => BlocProvider(
          create: (_) =>
              AvatarAdminCubit(getIt<AvatarAdminRepository>()),
          child: const AvatarAdminScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.plans,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const PlansScreen(),
      ),
      GoRoute(
        path: AppRoutes.paywall,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const PaywallScreen(),
      ),
      GoRoute(
        path: AppRoutes.payment,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final plan = state.extra;
          if (plan is! SubscriptionPlanModel) {
            return const Scaffold(body: Center(child: Text('Plan not found')));
          }
          return PaymentScreen(plan: plan);
        },
      ),
      GoRoute(
        path: AppRoutes.paymentPending,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final extra = state.extra;
          if (extra is! Map) {
            return const Scaffold(body: Center(child: Text('Payment not found')));
          }
          return PaymentPendingScreen(
            paymentId: extra['paymentId']?.toString() ?? '',
            txRef: extra['txRef']?.toString(),
            amount: (extra['amount'] as num?)?.toDouble() ?? 0,
            currency: extra['currency']?.toString() ?? 'ETB',
            expiresAt: extra['expiresAt'] is String
                ? DateTime.tryParse(extra['expiresAt'] as String)
                : null,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.checkout,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final url = state.extra;
          if (url is! String || url.isEmpty) {
            return const Scaffold(body: Center(child: Text('Checkout unavailable')));
          }
          return CheckoutWebViewScreen(url: url);
        },
      ),
      GoRoute(
        path: AppRoutes.paymentSuccess,
        builder: (context, state) => const PaymentSuccessScreen(),
      ),
      GoRoute(
        path: AppRoutes.paymentFailure,
        builder: (context, state) => PaymentFailureScreen(
          errorMessage: state.extra is String ? state.extra as String : null,
        ),
      ),
      GoRoute(
        path: AppRoutes.paymentHistory,
        builder: (context, state) => const PaymentHistoryScreen(),
      ),
      GoRoute(
        path: AppRoutes.downloads,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const DownloadManagerScreen(),
      ),
      GoRoute(
        path: AppRoutes.bookDetail,
        builder: (context, state) {
          final id = state.pathParameters['id'];
          if (id == null || id.isEmpty) {
            return const Scaffold(body: Center(child: Text('Book not found')));
          }
          return BookDetailScreen(bookId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.searchResults,
        builder: (context, state) =>
            SearchResultsScreen(query: state.uri.queryParameters['q'] ?? ''),
      ),
      GoRoute(
        path: AppRoutes.categoryBrowse,
        builder: (context, state) {
          final id = state.pathParameters['id'];
          if (id == null || id.isEmpty) {
            return const Scaffold(
              body: Center(child: Text('Category not found')),
            );
          }
          return CategoryBrowseScreen(categoryId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.authorProfile,
        builder: (context, state) {
          final id = state.pathParameters['id'];
          if (id == null || id.isEmpty) {
            return const Scaffold(
              body: Center(child: Text('Author not found')),
            );
          }
          return AuthorProfileScreen(authorId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.reviews,
        builder: (context, state) {
          final id = state.pathParameters['bookId'];
          if (id == null || id.isEmpty) {
            return const Scaffold(
              body: Center(child: Text('Reviews not found')),
            );
          }
          return ReviewsScreen(bookId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.writeReview,
        builder: (context, state) {
          final id = state.pathParameters['bookId'];
          if (id == null || id.isEmpty) {
            return const Scaffold(body: Center(child: Text('Book not found')));
          }
          return WriteReviewScreen(bookId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.audioPlayer,
        builder: (context, state) {
          final extra = state.extra;
          if (extra is! BookModel) {
            return const Scaffold(
              body: Center(child: Text('No book provided')),
            );
          }
          return AudioPlayerScreen(book: extra);
        },
      ),
      GoRoute(
        path: AppRoutes.ebookReader,
        builder: (context, state) {
          final extra = state.extra;
          if (extra is! BookModel) {
            return const Scaffold(
              body: Center(child: Text('No book provided')),
            );
          }
          return BlocProvider(
            create: (_) =>
                EbookReaderCubit(getIt<EbookReaderRepository>())
                  ..loadBook(extra),
            child: EbookReaderScreen(book: extra),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.videoPlayer,
        builder: (context, state) {
          final id = state.pathParameters['id'];
          final extra = state.extra;
          String title = 'Video';
          String? thumb;
          String? videoUrl;
          if (extra is Map) {
            title = extra['title']?.toString() ?? 'Video';
            thumb = extra['thumbnailUrl']?.toString();
            videoUrl = extra['videoUrl']?.toString();
          } else if (extra is String) {
            title = extra;
          }
          if (id == null || id.isEmpty) {
            return const Scaffold(body: Center(child: Text('Video not found')));
          }
          return VideoPlayerScreen(
            videoId: id,
            title: title,
            thumbnailUrl: thumb,
            directVideoUrl: videoUrl,
          );
        },
      ),
    ],
  );
  return _cachedRouter!;
}
