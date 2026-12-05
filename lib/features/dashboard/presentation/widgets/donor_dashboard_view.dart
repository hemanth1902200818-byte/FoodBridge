import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/depth_card.dart';
import '../../../auth/data/models/app_user_model.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../listings/data/models/food_listing_model.dart';
import '../../../listings/presentation/controllers/listings_controller.dart';
import 'shareable_impact_card.dart';

class DonorDashboardView extends ConsumerStatefulWidget {
  final AppUserModel user;

  const DonorDashboardView({
    super.key,
    required this.user,
  });

  @override
  ConsumerState<DonorDashboardView> createState() => _DonorDashboardViewState();
}

class _DonorDashboardViewState extends ConsumerState<DonorDashboardView> {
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
                Icons.restaurant_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'FoodBridge Donor',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 17,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  'Surplus Food Contribution Portal',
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
            tooltip: 'Sign Out',
            icon: const Icon(Icons.logout_rounded, size: 20),
            onPressed: () => ref.read(authActionProvider.notifier).signOut(),
          ),
        ],
      ),
      body: listingsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error loading donations: $e')),
        data: (all) {
          final myDonations =
              all.where((e) => e.donorUid == widget.user.uid).toList();
          final activeCount = myDonations
              .where((e) =>
                  e.status != RescueStatus.completed &&
                  e.status != RescueStatus.cancelled)
              .length;
          final completedMeals = myDonations
              .where((e) => e.status == RescueStatus.completed)
              .fold<int>(
                  0,
                  (sum, e) =>
                      sum +
                      (e.quantityDistributed > 0
                          ? e.quantityDistributed
                          : e.quantityListed));

          if (_tabIndex == 0) {
            return _DonorDonateHomeTab(
              user: widget.user,
              totalDonations: myDonations.length,
              activeCount: activeCount,
              completedMeals: completedMeals,
              recentDonations: myDonations.take(3).toList(),
              onViewAllTap: () => setState(() => _tabIndex = 1),
            );
          }

          if (_tabIndex == 1) {
            return _DonorMyDonationsTab(myDonations: myDonations);
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ShareableImpactSection(user: widget.user),
              const SizedBox(height: 14),
              DepthCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Donor Contribution Summary',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                    ),
                    const Divider(height: 22),
                    Row(
                      children: [
                        _StatTile('Total Posts', '${myDonations.length}'),
                        _StatTile('Meals Served', '$completedMeals'),
                        _StatTile(
                          'CO2 Prevented',
                          '${widget.user.stats.co2KgPrevented.toStringAsFixed(1)} kg',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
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
            icon: Icon(Icons.volunteer_activism_outlined),
            selectedIcon: Icon(Icons.volunteer_activism_rounded,
                color: AppColors.primaryGreen),
            label: 'Donate',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon:
                Icon(Icons.receipt_long_rounded, color: AppColors.primaryGreen),
            label: 'My Donations',
          ),
          NavigationDestination(
            icon: Icon(Icons.verified_outlined),
            selectedIcon:
                Icon(Icons.verified_rounded, color: AppColors.primaryGreen),
            label: 'My Impact',
          ),
        ],
      ),
    );
  }
}

class _DonorDonateHomeTab extends StatelessWidget {
  final AppUserModel user;
  final int totalDonations;
  final int activeCount;
  final int completedMeals;
  final List<FoodListingModel> recentDonations;
  final VoidCallback onViewAllTap;

  const _DonorDonateHomeTab({
    required this.user,
    required this.totalDonations,
    required this.activeCount,
    required this.completedMeals,
    required this.recentDonations,
    required this.onViewAllTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.forestDark, AppColors.primaryGreen],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Welcome, ${user.displayName}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Hotels, party halls & households: list surplus food in 30 seconds.',
                style: TextStyle(color: Color(0xFFD1FAE5), fontSize: 12.5),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  _HeroMetric('Active Pickups', '$activeCount'),
                  _HeroMetric('Total Donated', '$totalDonations'),
                  _HeroMetric('Meals Fed', '$completedMeals'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        DepthCard(
          color: AppColors.softMint,
          borderColor: AppColors.primaryGreen,
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.add_circle_rounded,
                      color: AppColors.primaryGreen, size: 26),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Donate Surplus Food Now',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                '• Fresh Cooked Meals → Automatically dispatched to nearby Volunteer Riders for immediate delivery to homeless communities.\n• Storable / Dry Rations → Automatically routed to verified NGO Storage warehouses.',
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.45,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: () => context.push('/add-food'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.volunteer_activism_rounded),
                  label: const Text(
                    'Create Food Donation',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        Row(
          children: [
            const Text(
              'Recent Donations',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const Spacer(),
            TextButton(
              onPressed: onViewAllTap,
              child: const Text('See All'),
            ),
          ],
        ),
        if (recentDonations.isEmpty)
          const DepthCard(
            child: Text(
              'You have not posted any food donations yet. Tap "Create Food Donation" above to start.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
          )
        else
          ...recentDonations.map((item) => _DonorDonationCard(item: item)),
      ],
    );
  }
}

class _DonorMyDonationsTab extends StatelessWidget {
  final List<FoodListingModel> myDonations;
  const _DonorMyDonationsTab({required this.myDonations});

  @override
  Widget build(BuildContext context) {
    if (myDonations.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: DepthCard(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.restaurant_menu_rounded,
                    size: 44, color: AppColors.primaryGreen),
                const SizedBox(height: 10),
                const Text(
                  'No Donations Yet',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 6),
                const Text(
                  'All surplus meals and storable rations you donate will appear here with live rider tracking and OTP codes.',
                  textAlign: TextAlign.center,
                  style:
                      TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: () => context.push('/add-food'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Post First Donation'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: myDonations.length,
      itemBuilder: (context, i) => _DonorDonationCard(item: myDonations[i]),
    );
  }
}

class _DonorDonationCard extends StatelessWidget {
  final FoodListingModel item;
  const _DonorDonationCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final isFresh = item.category == FoodCategory.freshCooked;
    return DepthCard(
      margin: const EdgeInsets.only(bottom: 12),
      onTap: () => context.push('/listing/${item.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.softMint,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  isFresh ? 'Volunteer Direct' : 'NGO Storage',
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryGreen,
                  ),
                ),
              ),
              const Spacer(),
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
          const SizedBox(height: 8),
          Text(
            item.title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 4),
          Text(
            '${item.quantityListed} ${item.quantityUnit} · ${item.dietaryType.label}',
            style:
                const TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          if (item.volunteerName != null && item.volunteerName!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Assigned Rider: ${item.volunteerName}',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryGreen,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.backgroundLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(Icons.qr_code_2_rounded,
                    size: 16, color: AppColors.primaryGreen),
                const SizedBox(width: 6),
                Text(
                  'Code: ${item.trackingCode}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textPrimary,
                  ),
                ),
                const Spacer(),
                Text(
                  'Safe by ${DateFormat('hh:mm a').format(item.safeUntil)}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.urgentAmber,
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

class _HeroMetric extends StatelessWidget {
  final String label;
  final String value;
  const _HeroMetric(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                color: Color(0xFFD1FAE5),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  const _StatTile(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w900,
              color: AppColors.primaryGreen,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style:
                const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}