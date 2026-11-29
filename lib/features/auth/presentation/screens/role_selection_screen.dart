import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/depth_card.dart';
import '../../data/models/app_user_model.dart';
import '../controllers/auth_controller.dart';

class RoleSelectionScreen extends ConsumerStatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  ConsumerState<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends ConsumerState<RoleSelectionScreen> {
  UserRole? _selectedRole = UserRole.donor;

  @override
  Widget build(BuildContext context) {
    final userAsync = ref.watch(currentAppUserProvider);
    final actionState = ref.watch(authActionProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Select Workspace Role',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          TextButton.icon(
            onPressed: () => ref.read(authActionProvider.notifier).signOut(),
            icon: const Icon(Icons.logout_rounded, size: 18),
            label: const Text('Sign Out'),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.forestDark, AppColors.primaryGreen],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'One Platform · Four Accountable Roles',
                          style: TextStyle(
                            color: Color(0xFFA7F3D0),
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.9,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Choose how you want to contribute today',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'You can also switch workspaces anytime from your dashboard header.',
                          style: TextStyle(
                            color: Color(0xFFD1FAE5),
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _RoleCard(
                    role: UserRole.donor,
                    title: 'Food Donor',
                    badge: '30-SEC LISTING',
                    subtitle:
                        'Restaurants, hotels, wedding halls, supermarkets & households listing fresh meals or dry rations.',
                    highlights: const [
                      'Live GPS & camera verification',
                      'Safe consumption countdown timer',
                      'Instant Verified Impact Card',
                    ],
                    icon: Icons.restaurant_rounded,
                    selected: _selectedRole == UserRole.donor,
                    onTap: () => setState(() => _selectedRole = UserRole.donor),
                  ),
                  const SizedBox(height: 10),
                  _RoleCard(
                    role: UserRole.volunteer,
                    title: 'Volunteer Rider',
                    badge: 'HOURS & BADGES',
                    subtitle:
                        'Verified community helpers & riders picking up surplus food and delivering via 2-step OTP.',
                    highlights: const [
                      'Single-rider pickup lock (zero duplicates)',
                      '4-digit Donor & Partner OTP handoffs',
                      'Earn verified service hours & badges',
                    ],
                    icon: Icons.delivery_dining_rounded,
                    selected: _selectedRole == UserRole.volunteer,
                    onTap: () =>
                        setState(() => _selectedRole = UserRole.volunteer),
                  ),
                  const SizedBox(height: 10),
                  _RoleCard(
                    role: UserRole.ngo,
                    title: 'NGO / Community Distribution Partner',
                    badge: 'URBAN & VILLAGE',
                    subtitle:
                        'Registered NGOs, shelters, SHGs & community kitchens coordinating same-day relief & reserve stock.',
                    highlights: const [
                      'Accept nearby rescues & dispatch riders',
                      'Publish Local Community Need Points',
                      'Manage Emergency Food Reserve (FEFO)',
                    ],
                    icon: Icons.volunteer_activism_rounded,
                    selected: _selectedRole == UserRole.ngo,
                    onTap: () => setState(() => _selectedRole = UserRole.ngo),
                  ),
                  const SizedBox(height: 10),
                  _RoleCard(
                    role: UserRole.admin,
                    title: 'Super Admin / Operations',
                    badge: 'AUDIT & VERIFY',
                    subtitle:
                        'Verify NGO & partner credentials, audit quantity discrepancies & monitor live rescues.',
                    highlights: const [
                      '1-tap NGO & partner verification',
                      'Auto-flagged discrepancy review',
                      'Full platform custody audit trail',
                    ],
                    icon: Icons.admin_panel_settings_rounded,
                    selected: _selectedRole == UserRole.admin,
                    onTap: () => setState(() => _selectedRole = UserRole.admin),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
              decoration: BoxDecoration(
                color: AppColors.surfaceWhite,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton.icon(
                  onPressed: (_selectedRole == null || actionState.isLoading)
                      ? null
                      : () async {
                          final uid = userAsync.value?.uid;
                          if (uid == null) return;
                          await ref
                              .read(authActionProvider.notifier)
                              .selectRole(uid, _selectedRole!);
                          if (context.mounted) {
                            context.go('/onboarding');
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: Text(
                    'Continue as ${_selectedRole?.label ?? 'Selected Role'}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15.5,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final UserRole role;
  final String title;
  final String badge;
  final String subtitle;
  final List<String> highlights;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _RoleCard({
    required this.role,
    required this.title,
    required this.badge,
    required this.subtitle,
    required this.highlights,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return DepthCard(
      onTap: onTap,
      color: selected ? AppColors.softMint : AppColors.surfaceWhite,
      borderColor: selected ? AppColors.primaryGreen : AppColors.borderSoft,
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: selected ? AppColors.primaryGreen : AppColors.softMint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: selected ? Colors.white : AppColors.primaryGreen,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.primaryGreen.withValues(alpha: 0.14)
                            : AppColors.backgroundLight,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        badge,
                        style: const TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryGreen,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: selected ? AppColors.primaryGreen : AppColors.borderSoft,
                size: 24,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.4,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          ...highlights.map(
            (h) => Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_rounded,
                    size: 14,
                    color: AppColors.primaryGreen,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      h,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}