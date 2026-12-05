import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/depth_card.dart';
import '../../data/models/app_user_model.dart';
import '../controllers/auth_controller.dart';

class RoleSelectionScreen extends ConsumerStatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  ConsumerState<RoleSelectionScreen> createState() =>
      _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends ConsumerState<RoleSelectionScreen> {
  UserRole? _selectedPublicRole;

  static const String _ngoInviteCode = 'NGO-FB-2026';
  static const String _adminInviteCode = 'ADMIN-FB-2026';

  Future<void> _confirmAndLockRole(String uid, UserRole role) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Confirm ${role.label} Role?',
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        content: Text(
          'Your account will be permanently assigned to the ${role.label} workspace every time you log in to FoodBridge.',
          style: const TextStyle(fontSize: 13.5, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryGreen,
              foregroundColor: Colors.white,
            ),
            child: const Text(
              'Lock & Continue',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(authActionProvider.notifier).selectRole(uid, role);
    }
  }

  void _openAuthorizedAccessDialog(BuildContext context, String uid) {
    final codeController = TextEditingController();
    UserRole targetRole = UserRole.ngo;
    String? errorMsg;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(Icons.verified_user_rounded, color: AppColors.primaryGreen),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Authorized NGO / Admin Access',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Restricted to verified NGO warehouse coordinators and platform administrators.',
                style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              SegmentedButton<UserRole>(
                segments: const [
                  ButtonSegment(
                    value: UserRole.ngo,
                    label: Text('NGO Staff'),
                    icon: Icon(Icons.volunteer_activism_rounded, size: 16),
                  ),
                  ButtonSegment(
                    value: UserRole.admin,
                    label: Text('Super Admin'),
                    icon: Icon(Icons.admin_panel_settings_rounded, size: 16),
                  ),
                ],
                selected: {targetRole},
                onSelectionChanged: (sel) {
                  setDialogState(() {
                    targetRole = sel.first;
                    errorMsg = null;
                  });
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: codeController,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  labelText: 'Organization Access Code',
                  hintText: targetRole == UserRole.ngo
                      ? 'Enter NGO invite code'
                      : 'Enter Admin security code',
                  errorText: errorMsg,
                  prefixIcon: const Icon(Icons.key_rounded),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final entered = codeController.text.trim().toUpperCase();
                final valid = targetRole == UserRole.ngo
                    ? entered == _ngoInviteCode
                    : entered == _adminInviteCode;

                if (!valid) {
                  setDialogState(() {
                    errorMsg = 'Invalid organization access code';
                  });
                  return;
                }

                Navigator.pop(ctx);
                await ref
                    .read(authActionProvider.notifier)
                    .selectRole(uid, targetRole);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryGreen,
                foregroundColor: Colors.white,
              ),
              child: const Text(
                'Verify & Unlock',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentAppUserProvider).value;
    final actionState = ref.watch(authActionProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Select Your Role',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            tooltip: 'Sign Out',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => ref.read(authActionProvider.notifier).signOut(),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Choose How You Participate',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Select your permanent workspace role. Every future sign-in will open directly into your chosen dashboard.',
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.4,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 18),

              // Public Role 1: Food Donor
              _RoleOptionCard(
                icon: Icons.restaurant_rounded,
                title: 'Food Donor',
                subtitle:
                    'Hotels, party halls, restaurants & households donating fresh surplus meals or storable rations.',
                badge: 'OPEN ACCESS',
                selected: _selectedPublicRole == UserRole.donor,
                onTap: () =>
                    setState(() => _selectedPublicRole = UserRole.donor),
              ),
              const SizedBox(height: 12),

              // Public Role 2: Volunteer Rider
              _RoleOptionCard(
                icon: Icons.delivery_dining_rounded,
                title: 'Volunteer Rider',
                subtitle:
                    'Receive nearby fresh-food alerts, navigate via live GPS, distribute to homeless communities & climb the leaderboard.',
                badge: 'OPEN ACCESS',
                selected: _selectedPublicRole == UserRole.volunteer,
                onTap: () =>
                    setState(() => _selectedPublicRole = UserRole.volunteer),
              ),

              const Spacer(),

              // Restricted NGO / Admin Access Link
              DepthCard(
                onTap: user == null
                    ? null
                    : () => _openAuthorizedAccessDialog(context, user.uid),
                color: AppColors.backgroundLight,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: const Row(
                  children: [
                    Icon(Icons.shield_outlined,
                        color: AppColors.primaryGreen, size: 22),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Authorized NGO or Super Admin?',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            'Tap here to unlock NGO Storage or Admin Command Center with your organization code.',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded,
                        color: AppColors.textSecondary),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: (_selectedPublicRole == null ||
                          user == null ||
                          actionState.isLoading)
                      ? null
                      : () => _confirmAndLockRole(
                            user.uid,
                            _selectedPublicRole!,
                          ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: actionState.isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(
                          _selectedPublicRole == null
                              ? 'Select a Role Above'
                              : 'Continue as ${_selectedPublicRole!.label}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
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

class _RoleOptionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String badge;
  final bool selected;
  final VoidCallback onTap;

  const _RoleOptionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return DepthCard(
      onTap: onTap,
      color: selected ? AppColors.softMint : AppColors.surfaceWhite,
      borderColor: selected ? AppColors.primaryGreen : AppColors.borderSoft,
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: selected
                  ? AppColors.primaryGreen
                  : AppColors.primaryGreen.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              icon,
              size: 26,
              color: selected ? Colors.white : AppColors.primaryGreen,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.primaryGreen.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        badge,
                        style: const TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryGreen,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}