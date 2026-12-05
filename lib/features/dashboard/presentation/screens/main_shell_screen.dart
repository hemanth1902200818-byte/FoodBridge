import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../auth/data/models/app_user_model.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../widgets/admin_dashboard_view.dart';
import '../widgets/donor_dashboard_view.dart';
import '../widgets/ngo_dashboard_view.dart';
import '../widgets/volunteer_dashboard_view.dart';

class MainShellScreen extends ConsumerWidget {
  const MainShellScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentAppUserProvider).value;

    if (user == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    switch (user.role) {
      case UserRole.donor:
        return DonorDashboardView(user: user);
      case UserRole.volunteer:
        return VolunteerDashboardView(user: user);
      case UserRole.ngo:
        return NgoDashboardView(user: user);
      case UserRole.admin:
        return AdminDashboardView(user: user);
      case null:
        return const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        );
    }
  }
}