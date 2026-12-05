import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../features/auth/presentation/controllers/auth_controller.dart';
import '../features/auth/presentation/screens/login_screen.dart';
import '../features/auth/presentation/screens/profile_onboarding_screen.dart';
import '../features/auth/presentation/screens/role_selection_screen.dart';
import '../features/dashboard/presentation/screens/main_shell_screen.dart';
import '../features/listings/presentation/screens/add_food_screen.dart';
import '../features/listings/presentation/screens/listing_detail_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);
  final appUserState = ref.watch(currentAppUserProvider);

  return GoRouter(
    initialLocation: '/login',
    redirect: (BuildContext context, GoRouterState state) {
      if (authState.isLoading) return null;

      final firebaseUser = authState.value;
      final loc = state.matchedLocation;

      if (firebaseUser == null) {
        return loc == '/login' ? null : '/login';
      }

      if (appUserState.isLoading) return null;
      final appUser = appUserState.value;

      // Step 1: Permanent Role Selection (only if role is not yet locked)
      if (appUser == null || appUser.role == null) {
        return loc == '/select-role' ? null : '/select-role';
      }

      // Step 2: Role is permanently locked -> always route directly to /home
      if (loc == '/login' || loc == '/select-role' || loc == '/onboarding') {
        return '/home';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/select-role',
        builder: (context, state) => const RoleSelectionScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const ProfileOnboardingScreen(),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const MainShellScreen(),
      ),
      GoRoute(
        path: '/add-food',
        builder: (context, state) => const AddFoodScreen(),
      ),
      GoRoute(
        path: '/listing/:id',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return ListingDetailScreen(listingId: id);
        },
      ),
    ],
  );
});