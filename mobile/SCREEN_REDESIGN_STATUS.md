# Bariisaa TV — Screen Redesign Status Tracker

**Legend:**
* `NOT STARTED`: Awaiting implementation.
* `IN PROGRESS`: Under active refactoring.
* `COMPLETED`: Redesign implemented.
* `TESTED`: Verified with static analysis & layout verification.
* `BLOCKED`: Dependency or architectural blocker.

---

## Group 1: Authentication & Onboarding
| Screen | Route | Status | Notes |
|---|---|---|---|
| `SplashScreen` | `/` | COMPLETED | Splash brand experience & session check |
| `LoginScreen` | `/login` | COMPLETED | Kids-first auth form & guest entry |
| `SignupScreen` | `/signup` | COMPLETED | Parent onboarding & registration |

## Group 2: Discovery & Content Catalog
| Screen | Route | Status | Notes |
|---|---|---|---|
| `DiscoveryScreen` | `/discovery` | COMPLETED | Hero carousel, modular shelves & docked mini-player |
| `SearchResultsScreen` | `/search` | COMPLETED | Instant search with live offline check & audio badges |
| `CategoryBrowseScreen` | `/category/:id` | COMPLETED | Themed category grid |
| `BookDetailScreen` | `/book/:id` | COMPLETED | Hero art, offline badges on related books |
| `AuthorProfileScreen` | `/author/:id` | COMPLETED | Author bio & published items with offline badges |

## Group 3: Media Players & Readers
| Screen | Route | Status | Notes |
|---|---|---|---|
| `AudioPlayerScreen` | `/audio-player` | COMPLETED | Big playback controls, scrub bar & background audio |
| `EbookReaderScreen` | `/ebook-reader` | COMPLETED | Distraction-free reading & font size |
| `VideoPlayerScreen` | `/video/:id` | COMPLETED | Fullscreen gesture & auto-hiding controls |
| `MusicPlayerScreen` | `/music-player` | COMPLETED | Song player & embedded PDF lyrics/sheets |

## Group 4: Specialized Kids Sections
| Screen | Route | Status | Notes |
|---|---|---|---|
| `BooksScreen` | `/books` | COMPLETED | Filterable library grid with persistent mini-player |
| `StorytellingScreen` | `/storytelling` | COMPLETED | Curated bedtime stories & offline badges |
| `StoryDetailScreen` | `/storytelling/:id` | COMPLETED | Chapter selection & narrator info |
| `MusicScreen` | `/music` | COMPLETED | Audio catalog & song bubbles |
| `MyDoctorScreen` | `/my-doctor` | COMPLETED | Health role-play & mascot header |
| `MyCaptainScreen` | `/my-captain` | COMPLETED | Adventure learning & safety topics |
| `HabitsScreen` | `/habits` | COMPLETED | Habit checklists & achievement sparkles |

## Group 5: Messaging & Reviews
| Screen | Route | Status | Notes |
|---|---|---|---|
| `ConversationsListScreen` | `/conversations` | COMPLETED | Standardized BariisaaAppBar, chat threads & unread counters |
| `ChatRoomScreen` | `/chat/:conversationId` | COMPLETED | Safe kid-friendly messaging interface |
| `ReviewsScreen` | `/reviews/:bookId` | COMPLETED | Ratings distribution & reader thoughts |
| `WriteReviewScreen` | `/write-review/:bookId` | COMPLETED | Star selector & input form |

## Group 6: Subscription, Billing & Account
| Screen | Route | Status | Notes |
|---|---|---|---|
| `PaywallScreen` | `/paywall` | COMPLETED | Standardized BariisaaAppBar & ParentalGate protection |
| `PlansScreen` | `/plans` | COMPLETED | Plan comparison with ParentalGate on checkout |
| `PaymentScreen` | `/payment` | COMPLETED | BariisaaAppBar & adult math verification on pay |
| `PaymentSuccessScreen` | `/payment-success` | COMPLETED | Standardized BariisaaAppBar & success state |
| `PaymentFailureScreen` | `/payment-failure` | COMPLETED | Standardized BariisaaAppBar & retry options |
| `PaymentHistoryScreen` | `/payment-history` | COMPLETED | Transaction logs with kid tokens |
| `ProfileScreen` | `/profile` | COMPLETED | Progress ring & account actions |
| `EditProfileScreen` | `/edit-profile` | COMPLETED | User details & avatar picker |
| `DevicesScreen` | `/devices` | COMPLETED | Active devices (ParentalGate protected) |
| `FavoritesScreen` | `/favorites` | COMPLETED | Saved books with offline badges & audio badges |
| `HistoryScreen` | `/history` | COMPLETED | Reading & listening logs |
| `DownloadManagerScreen` | `/downloads` | COMPLETED | Offline storage meters & download queues |
| `NotificationsScreen` | `/notifications` | COMPLETED | Activity alerts & new content drops |
| `MenuAllScreen` | `/menu-all` | COMPLETED | Central categorized navigation hub |

