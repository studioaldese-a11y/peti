import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'ad_navigation_observer.dart';
import '../features/home/presentation/dashboard_screen.dart';
import '../features/pet_store/presentation/product_list_screen.dart';
import '../features/pet_store/presentation/product_detail_screen.dart';
import '../features/pet_store/presentation/cart_screen.dart';
import '../features/community/presentation/community_main_screen.dart';
import '../features/community/presentation/channel_feed_screen.dart';
import '../features/community/presentation/create_post_screen.dart';
import '../features/community/presentation/post_detail_screen.dart';
import '../features/community/presentation/user_profile_screen.dart';
import '../features/community/domain/forum_models.dart';
import '../features/pet_taxi/presentation/pet_taxi_screen.dart';
import '../features/pet_taxi/presentation/book_taxi_screen.dart';
import '../features/ai_assistant/presentation/chat_screen.dart';
import '../features/health_tracker/presentation/health_dashboard_screen.dart';
import '../features/health_tracker/presentation/add_health_event_screen.dart';
import '../features/health_tracker/presentation/health_event_detail_screen.dart';
import '../features/virtual_pet/presentation/virtual_pet_screen.dart';
import '../features/virtual_pet/presentation/add_pet_screen.dart';
import '../features/virtual_pet/presentation/pet_details_screen.dart';
import '../features/virtual_pet/presentation/virtual_pet_dashboard.dart';
import '../features/virtual_pet/presentation/pet_game_screen.dart';
import '../features/virtual_pet/presentation/interactive_pet_screen.dart';
import '../features/virtual_pet/presentation/cosmetics_shop_screen.dart';
import '../features/mimik_kedi/presentation/mimik_kedi_screen.dart';
import '../features/mimik_kopek/presentation/mimik_kopek_screen.dart';
import '../features/milo_room/presentation/milo_room_screen.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/auth/data/user_repository.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/sign_up_screen.dart';
import '../features/auth/presentation/profile_screen.dart';
import '../features/auth/presentation/email_verification_screen.dart';
import '../features/auth/presentation/forgot_password_screen.dart';
import '../features/calendar/presentation/calendar_screen.dart';
import '../features/admin/presentation/admin_dashboard.dart';
import '../features/admin/presentation/report_list_screen.dart';
import '../features/admin/presentation/user_management_screen.dart';
import '../features/auth/presentation/profile_settings_screen.dart';

final goRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    debugLogDiagnostics: true,
    observers: [AdNavigationObserver()],
    redirect: (context, state) {
      final user = ref.read(firebaseAuthProvider).currentUser;
      final isLoggedIn = user != null;
      final isLoggingIn = state.uri.path == '/login';
      final isSigningUp = state.uri.path == '/signup';
      final isVerifying = state.uri.path == '/verify-email';
      final isForgotPassword = state.uri.path == '/forgot-password';

      // Giriş yapmamış → login'e yönlendir (signup, verify-email ve forgot-password hariç)
      if (!isLoggedIn && !isLoggingIn && !isSigningUp && !isVerifying && !isForgotPassword) {
        return '/login';
      }

      // Giriş yapmış ama email doğrulanmamışsa → verify-email'e yönlendir
      if (isLoggedIn) {
        final userProfile = ref.read(currentUserProfileProvider).asData?.value;
        
        // Profil henüz yüklenmediyse
        if (userProfile == null) {
          // Kullanıcı hâlâ login/signup sayfasındaysa → ana sayfaya yönlendir
          // (profil yüklendiğinde refreshListenable tekrar redirect tetikler)
          if (isLoggingIn || isSigningUp) {
            return '/';
          }
          return null;
        }
        
        // Profil yüklendi ve auth sayfalarındaysa → ana sayfaya yönlendir
        // Artık doğrulanmamış kullanıcıları her ekrandan verify-email'e yollamıyoruz.
        // Sadece kayıt olduktan sonra o ekrana yönlendiriliyorlar.

        // Giriş yapmış bir kullanıcı login veya signup sayfasına gitmeye çalışırsa ana sayfaya yönlendir.
        // (E-posta doğrulama ekranı hariç, çünkü kayıt sonrası oraya yönlendiriliyorlar)
        if (isLoggingIn || isSigningUp) {
          return '/';
        }

        // Eğer kullanıcı emailini doğrulamışsa ve verify-email sayfasındaysa ana sayfaya yönlendir
        if (userProfile.isEmailVerified && isVerifying) {
          return '/';
        }

        // Admin panel erişim kontrolü
        if (state.uri.path.startsWith('/admin') && !userProfile.isAdmin) {
          return '/';
        }
      }

      return null;
    },
    // Auth değişikliklerini ve profil değişikliklerini (isEmailVerified) birlikte dinle
    refreshListenable: GoRouterRefreshStream(
      ref.read(authRepositoryProvider).authStateChanges().asyncExpand((user) {
        if (user == null) return Stream.value(null);
        return ref.read(userRepositoryProvider).watchUser(user.uid);
      }),
    ),
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const DashboardScreen(),
      ),

      GoRoute(
        path: '/market',
        builder: (context, state) => const ProductListScreen(),
        routes: [
          GoRoute(
            path: ':id',
            builder: (context, state) {
              final id = state.pathParameters['id']!;
              return ProductDetailScreen(productId: id);
            },
          ),
        ],
      ),
      GoRoute(
        path: '/cart',
        builder: (context, state) => const CartScreen(),
      ),
      GoRoute(
        path: '/community',
        builder: (context, state) => const CommunityMainScreen(),
        routes: [
          GoRoute(
            path: 'create',
            builder: (context, state) => const CreatePostScreen(),
          ),
          GoRoute(
            path: 'channel/:id',
            builder: (context, state) {
              final id = state.pathParameters['id']!;
              final name = state.uri.queryParameters['name'] ?? 'Channel';
              return ChannelFeedScreen(channelId: id, channelName: name);
            },
            routes: [
              GoRoute(
                path: 'create',
                builder: (context, state) => const CreatePostScreen(),
              ),
              GoRoute(
                path: 'post',
                builder: (context, state) {
                  final post = state.extra as ForumPost;
                  return PostDetailScreen(post: post);
                },
              ),
            ],
          ),
          GoRoute(
            path: 'user/:userId',
            builder: (context, state) {
              final userId = state.pathParameters['userId']!;
              return UserProfileScreen(userId: userId);
            },
          ),

        ],
      ),
      GoRoute(
        path: '/pet-taxi',
        builder: (context, state) => const PetTaxiScreen(),
        routes: [
           GoRoute(
             path: 'book',
             builder: (context, state) => const BookTaxiScreen(),
           ),
        ],
      ),
      GoRoute(
        path: '/ai-chat',
        builder: (context, state) => const ChatScreen(),
      ),
      GoRoute(
        path: '/health',
        builder: (context, state) => const HealthDashboardScreen(),
        routes: [
           GoRoute(
             path: 'add',
             builder: (context, state) => const AddHealthEventScreen(),
           ),
           GoRoute(
             path: 'detail/:eventId',
             builder: (context, state) {
               final eventId = state.pathParameters['eventId']!;
               return HealthEventDetailScreen(eventId: eventId);
             },
           ),
        ],
      ),
      GoRoute(
        path: '/virtual-pet',
        builder: (context, state) => const VirtualPetScreen(),
        routes: [
          GoRoute(
            path: 'add',
            builder: (context, state) => const AddPetScreen(),
          ),
          GoRoute(
            path: 'dashboard/:petId',
            builder: (context, state) {
              final petId = state.pathParameters['petId']!;
              // Now using the new interactive screen with Talking Tom features
              return InteractivePetScreen(petId: petId);
            },
          ),
          GoRoute(
            path: 'details/:petId',
            builder: (context, state) {
              final petId = state.pathParameters['petId']!;
              return PetDetailsScreen(petId: petId);
            },
          ),
          GoRoute(
            path: 'game',
            builder: (context, state) => const PetGameScreen(),
          ),
          GoRoute(
            path: 'interactive/:petId',
            builder: (context, state) {
              final petId = state.pathParameters['petId']!;
              return InteractivePetScreen(petId: petId);
            },
          ),
          GoRoute(
            path: 'shop',
            builder: (context, state) => const CosmeticsShopScreen(),
          ),
          GoRoute(
            path: 'mimik-kedi',
            builder: (context, state) => const MimikKediScreen(),
          ),
          GoRoute(
            path: 'mimik-kopek',
            builder: (context, state) => const MimikKopekScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/pet-oyun',
        builder: (context, state) => const MiloRoomScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/signup',
        builder: (context, state) => const SignUpScreen(),
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/profile-settings',
        builder: (context, state) => const ProfileSettingsScreen(),
      ),
      GoRoute(
        path: '/verify-email',
        builder: (context, state) => EmailVerificationScreen(
          verificationCode: state.extra as String?,
        ),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/calendar',
        builder: (context, state) => const CalendarScreen(),
      ),
      // Admin Panel Routes
      GoRoute(
        path: '/admin',
        builder: (context, state) => const AdminDashboard(),
        routes: [
          GoRoute(
            path: 'reports',
            builder: (context, state) => const ReportListScreen(),
          ),
          GoRoute(
            path: 'users',
            builder: (context, state) => const UserManagementScreen(),
          ),
        ],
      ),
    ],
  );
});

// Helper for GoRouter to listen to Streams
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    notifyListeners();
    _subscription = stream.asBroadcastStream().listen(
      (dynamic _) => notifyListeners(),
    );
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
