import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/depth_card.dart';
import '../../../auth/data/models/app_user_model.dart';
import '../../../listings/data/models/food_listing_model.dart';
import '../../../listings/presentation/controllers/listings_controller.dart';
import 'role_profile_view.dart';

class AdminDashboardView extends ConsumerStatefulWidget {
  final AppUserModel user;

  const AdminDashboardView({
    super.key,
    required this.user,
  });

  @override
  ConsumerState<AdminDashboardView> createState() => _AdminDashboardViewState();
}

class _AdminDashboardViewState extends ConsumerState<AdminDashboardView> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final listingsAsync = ref.watch(allListingsProvider);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.forestDark, AppColors.primaryGreen],
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.admin_panel_settings_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Super Admin Command',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 17,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  'NGO Control, Rider Audits & Operations',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryGreen,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'My Profile',
            icon: const Icon(Icons.account_circle_outlined,
                size: 24, color: AppColors.primaryGreen),
            onPressed: () => setState(() => _tabIndex = 3),
          ),
        ],
      ),
      body: _tabIndex == 3
          ? RoleProfileView(user: widget.user)
          : listingsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (all) {
                if (_tabIndex == 0) {
                  return _buildOverviewTab(all);
                }
                if (_tabIndex == 1) {
                  return _buildMembersTab();
                }
                return _buildAuditsTab(all);
              },
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        height: 66,
        backgroundColor: AppColors.surfaceWhite,
        indicatorColor: AppColors.softMint,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.analytics_outlined),
            selectedIcon:
                Icon(Icons.analytics_rounded, color: AppColors.primaryGreen),
            label: 'Overview',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon:
                Icon(Icons.groups_rounded, color: AppColors.primaryGreen),
            label: 'Members',
          ),
          NavigationDestination(
            icon: Icon(Icons.fact_check_outlined),
            selectedIcon:
                Icon(Icons.fact_check_rounded, color: AppColors.primaryGreen),
            label: 'Audits',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon:
                Icon(Icons.person_rounded, color: AppColors.primaryGreen),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewTab(List<FoodListingModel> all) {
    final freshActive = all
        .where((e) =>
            e.category == FoodCategory.freshCooked &&
            e.status != RescueStatus.completed &&
            e.status != RescueStatus.cancelled)
        .length;
    final storableCount =
        all.where((e) => e.category == FoodCategory.packagedReserve).length;
    final completedCount =
        all.where((e) => e.status == RescueStatus.completed).length;
    final flaggedCount =
        all.where((e) => e.status == RescueStatus.flaggedDiscrepancy).length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.forestDark, AppColors.primaryGreen],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Admin: ${widget.user.displayName}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Full oversight across Donors, Volunteer Riders, NGO Storage, and Audit Logs.',
                style: TextStyle(color: Color(0xFFD1FAE5), fontSize: 12),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _AdminBox('Fresh Active', '$freshActive'),
                  _AdminBox('Storable Items', '$storableCount'),
                  _AdminBox('Completed', '$completedCount'),
                  _AdminBox('Flagged', '$flaggedCount'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'All Live & Recent Rescues',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        ...all.map(
          (item) => DepthCard(
            margin: const EdgeInsets.only(bottom: 10),
            onTap: () => context.push('/listing/${item.id}'),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 15),
                      ),
                      Text(
                        '${item.quantityListed} ${item.quantityUnit} · Donor: ${item.donorName}',
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                Text(
                  item.status.label,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryGreen,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMembersTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('users').snapshots(),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? [];
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Registered Platform Accounts (${docs.length})',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 10),
            ...docs.map((d) {
              final data = d.data() as Map<String, dynamic>;
              final name = data['displayName']?.toString() ?? 'User';
              final role = data['role']?.toString() ?? 'unassigned';
              final isVerified = data['isVerified'] == true;
              final stats = (data['stats'] as Map<String, dynamic>?) ?? {};
              final meals = (stats['mealsSaved'] as num?)?.toInt() ?? 0;

              return DepthCard(
                margin: const EdgeInsets.only(bottom: 8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 14.5),
                          ),
                          Text(
                            'Role: ${role.toUpperCase()} · Meals: $meals',
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    if (role == 'ngo' && !isVerified)
                      ElevatedButton(
                        onPressed: () =>
                            d.reference.update({'isVerified': true}),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryGreen,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Verify NGO'),
                      )
                    else
                      Chip(
                        label: Text(
                          isVerified ? 'Verified' : role.toUpperCase(),
                          style: const TextStyle(
                              fontSize: 11, fontWeight: FontWeight.w700),
                        ),
                      ),
                  ],
                ),
              );
            }),
          ],
        );
      },
    );
  }

  Widget _buildAuditsTab(List<FoodListingModel> all) {
    final flagged = all
        .where((e) => e.status == RescueStatus.flaggedDiscrepancy)
        .toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Quantity Discrepancy Audits',
          style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 8),
        if (flagged.isEmpty)
          const DepthCard(
            child: Text(
              'No flagged quantity discrepancies right now.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          )
        else
          ...flagged.map(
            (item) => DepthCard(
              margin: const EdgeInsets.only(bottom: 10),
              onTap: () => context.push('/listing/${item.id}'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Received: ${item.quantityReceived} · Distributed: ${item.quantityDistributed} · Remaining: ${item.quantityRemaining}',
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.dangerRed),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _AdminBox extends StatelessWidget {
  final String label;
  final String value;
  const _AdminBox(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.only(right: 6),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFFD1FAE5),
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}