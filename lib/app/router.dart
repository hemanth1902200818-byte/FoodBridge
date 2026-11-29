import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../features/auth/presentation/controllers/auth_controller.dart';
import '../features/auth/presentation/screens/login_screen.dart';
import '../features/auth/presentation/screens/profile_onboarding_screen.dart';
import '../features/auth/presentation/screens/role_selection_screen.dart';
import '../features/dashboard/presentation/screens/main_shell_screen.dart';
import '../features/listings/presentation/screens/add_food_screen.dart';
import '../features/listings/presentation/screens/listing_detail_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);
  final appUserAsync = ref.watch(currentAppUserProvider);

  return GoRouter(
    initialLocation: '/login',
    redirect: (context, state) {
      final isLoggedIn = authState.value != null;
      final loc = state.matchedLocation;

      if (!isLoggedIn) {
        return loc == '/login' ? null : '/login';
      }

      final appUser = appUserAsync.value;
      if (appUser == null) return null;

      if (appUser.role == null) {
        return loc == '/role' ? null : '/role';
      }

      if (!appUser.onboardingCompleted) {
        return loc == '/onboarding' ? null : '/onboarding';
      }

      if (loc == '/login' || loc == '/role' || loc == '/onboarding') {
        return '/home';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/role', builder: (_, __) => const RoleSelectionScreen()),
      GoRoute(
        path: '/onboarding',
        builder: (_, __) => const ProfileOnboardingScreen(),
      ),
      GoRoute(path: '/home', builder: (_, __) => const MainShellScreen()),
      GoRoute(path: '/add-food', builder: (_, __) => const AddFoodScreen()),
      GoRoute(
        path: '/listing/:id',
        builder: (_, state) => ListingDetailScreen(
          listingId: state.pathParameters['id'] ?? '',
        ),
      ),
    ],
  );
});