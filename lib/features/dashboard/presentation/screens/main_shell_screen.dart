import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/device_helper_service.dart';
import '../../../../core/widgets/depth_card.dart';
import '../../../auth/data/models/app_user_model.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../listings/data/models/food_listing_model.dart';
import '../../../listings/presentation/controllers/listings_controller.dart';
import '../widgets/rescue_map_view.dart';
import '../widgets/shareable_impact_card.dart';

class MainShellScreen extends ConsumerStatefulWidget {
  const MainShellScreen({super.key});

  @override
  ConsumerState<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends ConsumerState<MainShellScreen> {
  int _tabIndex = 0;

  void _openRoleSwitcher(BuildContext context, AppUserModel user) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Switch Active Workspace Role',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Switch roles instantly to coordinate or test the full Donor → NGO → Volunteer → Admin rescue chain.',
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 14),
              ...UserRole.values.map((r) {
                final isCurrent = user.role == r;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: DepthCard(
                    onTap: () async {
                      Navigator.pop(ctx);
                      if (isCurrent) return;
                      await ref
                          .read(authActionProvider.notifier)
                          .selectRole(user.uid, r);
                      if (mounted) {
                        setState(() => _tabIndex = 0);
                      }
                    },
                    color:
                        isCurrent ? AppColors.softMint : AppColors.surfaceWhite,
                    borderColor: isCurrent
                        ? AppColors.primaryGreen
                        : AppColors.borderSoft,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    child: Row(
                      children: [
                        Icon(
                          _iconForRole(r),
                          color: AppColors.primaryGreen,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            r.label,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        if (isCurrent)
                          const Icon(
                            Icons.check_circle_rounded,
                            color: AppColors.primaryGreen,
                          ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  IconData _iconForRole(UserRole role) {
    switch (role) {
      case UserRole.donor:
        return Icons.restaurant_rounded;
      case UserRole.volunteer:
        return Icons.delivery_dining_rounded;
      case UserRole.ngo:
        return Icons.volunteer_activism_rounded;
      case UserRole.admin:
        return Icons.admin_panel_settings_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentAppUserProvider).value;
    final listingsAsync = ref.watch(allListingsProvider);

    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final role = user.role ?? UserRole.donor;

    final pages = [
      _OverviewTab(user: user, listingsAsync: listingsAsync),
      _OperationsTab(user: user, listingsAsync: listingsAsync),
      _ImpactProfileTab(user: user),
    ];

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
                Icons.eco_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'FoodBridge',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 18,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        actions: [
          InkWell(
            onTap: () => _openRoleSwitcher(context, user),
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.softMint,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppColors.primaryGreen.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _iconForRole(role),
                    size: 15,
                    color: AppColors.primaryGreen,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    role.label,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryGreen,
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 16,
                    color: AppColors.primaryGreen,
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: 'Sign Out',
            icon: const Icon(Icons.logout_rounded, size: 20),
            onPressed: () => ref.read(authActionProvider.notifier).signOut(),
          ),
        ],
      ),
      body: pages[_tabIndex],
      floatingActionButton: role == UserRole.donor
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/add-food'),
              backgroundColor: AppColors.primaryGreen,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'Donate Food',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        height: 66,
        backgroundColor: AppColors.surfaceWhite,
        indicatorColor: AppColors.softMint,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon:
                Icon(Icons.dashboard_rounded, color: AppColors.primaryGreen),
            label: 'Rescue Feed',
          ),
          NavigationDestination(
            icon: Icon(role == UserRole.ngo
                ? Icons.inventory_2_outlined
                : Icons.assignment_turned_in_outlined),
            selectedIcon: Icon(
              role == UserRole.ngo
                  ? Icons.inventory_2_rounded
                  : Icons.assignment_turned_in_rounded,
              color: AppColors.primaryGreen,
            ),
            label: role == UserRole.ngo
                ? 'Reserve & Needs'
                : role == UserRole.admin
                    ? 'Audits & Verify'
                    : 'My Tasks',
          ),
          const NavigationDestination(
            icon: Icon(Icons.verified_outlined),
            selectedIcon:
                Icon(Icons.verified_rounded, color: AppColors.primaryGreen),
            label: 'Impact & Badges',
          ),
        ],
      ),
    );
  }
}

class _OverviewTab extends StatefulWidget {
  final AppUserModel user;
  final AsyncValue<List<FoodListingModel>> listingsAsync;

  const _OverviewTab({
    required this.user,
    required this.listingsAsync,
  });

  @override
  State<_OverviewTab> createState() => _OverviewTabState();
}

class _OverviewTabState extends State<_OverviewTab> {
  String _filter = 'all';
  bool _showMap = false;

  @override
  Widget build(BuildContext context) {
    return widget.listingsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error loading feed: $e')),
      data: (all) {
        final activeRescues = all
            .where((e) =>
                e.status != RescueStatus.completed &&
                e.status != RescueStatus.cancelled)
            .toList();
        final completedMeals = all
            .where((e) => e.status == RescueStatus.completed)
            .fold<int>(0, (total, e) => total + e.quantityDistributed);

        final filtered = all.where((item) {
          if (_filter == 'urgent') return item.isUrgent;
          if (_filter == 'fresh') {
            return item.category == FoodCategory.freshCooked;
          }
          if (_filter == 'reserve') {
            return item.category == FoodCategory.packagedReserve;
          }
          return true;
        }).toList();

        return ListView(
          physics: _showMap
              ? const NeverScrollableScrollPhysics()
              : const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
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
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryGreen.withValues(alpha: 0.25),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hello, ${widget.user.displayName}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.user.role == UserRole.ngo && !widget.user.isVerified
                        ? 'NGO Verification Pending · You can accept & coordinate rescues below'
                        : 'Live hyper-local food rescue & accountable distribution network',
                    style: const TextStyle(
                      color: Color(0xFFD1FAE5),
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _HeroStat('Live Rescues', '${activeRescues.length}'),
                      _HeroStat('Distributed', '$completedMeals'),
                      _HeroStat('Your Meals', '${widget.user.stats.mealsSaved}'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Quick Filter Chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FilterPill(
                    label: 'All (${all.length})',
                    selected: _filter == 'all',
                    onTap: () => setState(() => _filter = 'all'),
                  ),
                  _FilterPill(
                    label: 'Urgent (<2h)',
                    selected: _filter == 'urgent',
                    onTap: () => setState(() => _filter = 'urgent'),
                  ),
                  _FilterPill(
                    label: 'Fresh Cooked',
                    selected: _filter == 'fresh',
                    onTap: () => setState(() => _filter = 'fresh'),
                  ),
                  _FilterPill(
                    label: 'Packaged Reserve',
                    selected: _filter == 'reserve',
                    onTap: () => setState(() => _filter = 'reserve'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Rescue Radar Header + List / Live Map Toggle
            Row(
              children: [
                const Text(
                  'Rescue Radar',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceWhite,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.borderSoft),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _ViewToggleChip(
                        icon: Icons.view_list_rounded,
                        label: 'List',
                        selected: !_showMap,
                        onTap: () => setState(() => _showMap = false),
                      ),
                      _ViewToggleChip(
                        icon: Icons.map_rounded,
                        label: 'Live Map',
                        selected: _showMap,
                        onTap: () => setState(() => _showMap = true),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            if (_showMap)
              RescueMapView(listings: filtered)
            else if (filtered.isEmpty)
              DepthCard(
                padding: const EdgeInsets.all(22),
                child: Column(
                  children: [
                    const Icon(Icons.volunteer_activism_rounded,
                        size: 40, color: AppColors.primaryGreen),
                    const SizedBox(height: 8),
                    const Text(
                      'No matching food rescues right now',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.user.role == UserRole.donor
                          ? 'Tap "Donate Food" below to post a real surplus meal rescue.'
                          : 'Switch filters or wait for live surplus alerts from nearby donors.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              )
            else
              ...filtered.map((item) => _ListingCard(item: item)),
          ],
        );
      },
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? AppColors.primaryGreen : AppColors.surfaceWhite,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? AppColors.primaryGreen : AppColors.borderSoft,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _ViewToggleChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ViewToggleChip({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryGreen : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: selected ? Colors.white : AppColors.textSecondary,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: selected ? Colors.white : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  final String label;
  final String value;
  const _HeroStat(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.13),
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
            const SizedBox(height: 2),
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

class _ListingCard extends StatelessWidget {
  final FoodListingModel item;
  const _ListingCard({required this.item});

  @override
  Widget build(BuildContext context) {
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
                  color: item.isUrgent
                      ? AppColors.dangerRed.withValues(alpha: 0.12)
                      : AppColors.softMint,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  item.isUrgent ? 'URGENT PICKUP' : item.trackingCode,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: item.isUrgent
                        ? AppColors.dangerRed
                        : AppColors.primaryGreen,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                item.category == FoodCategory.freshCooked
                    ? 'Fresh Cooked'
                    : 'Packaged Reserve',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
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
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${item.quantityListed} ${item.quantityUnit} · ${item.dietaryType.label} · ${item.donorName}',
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.location_on_outlined,
                  size: 15, color: AppColors.primaryGreen),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  item.pickupAddress,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'By ${DateFormat('hh:mm a').format(item.safeUntil)}',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.urgentAmber,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OperationsTab extends StatelessWidget {
  final AppUserModel user;
  final AsyncValue<List<FoodListingModel>> listingsAsync;

  const _OperationsTab({
    required this.user,
    required this.listingsAsync,
  });

  @override
  Widget build(BuildContext context) {
    if (user.role == UserRole.ngo) {
      return _NgoReserveAndNeedsView(user: user);
    }

    if (user.role == UserRole.admin) {
      return _AdminAuditView(listingsAsync: listingsAsync);
    }

    return listingsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (all) {
        final mine = all.where((e) {
          if (user.role == UserRole.donor) return e.donorUid == user.uid;
          return e.volunteerUid == user.uid ||
              e.status == RescueStatus.acceptedByPartner;
        }).toList();

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              user.role == UserRole.donor
                  ? 'Your Posted Donations (${mine.length})'
                  : 'Available & Assigned Pickups (${mine.length})',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            if (mine.isEmpty)
              const DepthCard(
                child: Text(
                  'No active tasks assigned to your account right now.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              )
            else
              ...mine.map((item) => _ListingCard(item: item)),
          ],
        );
      },
    );
  }
}

class _NgoReserveAndNeedsView extends StatefulWidget {
  final AppUserModel user;
  const _NgoReserveAndNeedsView({required this.user});

  @override
  State<_NgoReserveAndNeedsView> createState() =>
      _NgoReserveAndNeedsViewState();
}

class _NgoReserveAndNeedsViewState extends State<_NgoReserveAndNeedsView> {
  final _itemController = TextEditingController();
  final _qtyController = TextEditingController();
  final _needAreaController = TextEditingController();
  final _needMealsController = TextEditingController();

  double _needLat = 12.9716;
  double _needLng = 77.5946;
  bool _fetchingNeedGps = false;

  @override
  void initState() {
    super.initState();
    _detectNeedPointGps();
  }

  Future<void> _detectNeedPointGps() async {
    setState(() => _fetchingNeedGps = true);
    try {
      final loc = await DeviceHelperService.getCurrentLocationWithAddress();
      if (!mounted) return;
      setState(() {
        _needLat = loc.lat;
        _needLng = loc.lng;
        if (_needAreaController.text.trim().isEmpty) {
          _needAreaController.text = loc.address;
        }
      });
    } catch (_) {
      // Fallback coordinates remain active if location permission isn't granted yet
    } finally {
      if (mounted) setState(() => _fetchingNeedGps = false);
    }
  }

  @override
  void dispose() {
    _itemController.dispose();
    _qtyController.dispose();
    _needAreaController.dispose();
    _needMealsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final db = FirebaseFirestore.instance;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        DepthCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Local Community Need Point',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
              const SizedBox(height: 4),
              const Text(
                'Publish estimated meal demand with GPS pin so nearby donors and riders see your amber marker on the Rescue Map.',
                style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _needAreaController,
                      decoration: InputDecoration(
                        labelText: 'Area / Community Point',
                        suffixIcon: IconButton(
                          tooltip: 'Detect Current GPS',
                          onPressed:
                              _fetchingNeedGps ? null : _detectNeedPointGps,
                          icon: _fetchingNeedGps
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2),
                                )
                              : const Icon(Icons.my_location_rounded,
                                  size: 18, color: AppColors.primaryGreen),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _needMealsController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Meals'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Map Pin: ${_needLat.toStringAsFixed(4)}, ${_needLng.toStringAsFixed(4)}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryGreen,
                ),
              ),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                onPressed: () async {
                  if (_needAreaController.text.trim().isEmpty) return;
                  await db.collection('local_need_points').add({
                    'partnerUid': widget.user.uid,
                    'partnerName': widget.user.displayName,
                    'area': _needAreaController.text.trim(),
                    'mealsNeeded':
                        int.tryParse(_needMealsController.text.trim()) ?? 40,
                    'pickupLat': _needLat,
                    'pickupLng': _needLng,
                    'updatedAt': FieldValue.serverTimestamp(),
                  });
                  _needAreaController.clear();
                  _needMealsController.clear();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                            'Community Need Point pinned to the Rescue Map!'),
                      ),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.add_location_alt_rounded, size: 18),
                label: const Text('Pin Local Meal Need on Map'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        DepthCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Emergency Food Reserve (FEFO Stock)',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
              const SizedBox(height: 4),
              const Text(
                'Log shelf-stable rice, pulses & sealed packs for disaster/flood readiness.',
                style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _itemController,
                      decoration: const InputDecoration(
                        labelText: 'Item (e.g., Rice 25kg Bag)',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _qtyController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Qty'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ElevatedButton(
                onPressed: () async {
                  if (_itemController.text.trim().isEmpty) return;
                  await db.collection('reserve_inventory').add({
                    'partnerUid': widget.user.uid,
                    'partnerName': widget.user.displayName,
                    'itemName': _itemController.text.trim(),
                    'quantity': int.tryParse(_qtyController.text.trim()) ?? 1,
                    'createdAt': FieldValue.serverTimestamp(),
                  });
                  _itemController.clear();
                  _qtyController.clear();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Add to Reserve Stock'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        StreamBuilder<QuerySnapshot>(
          stream: db
              .collection('reserve_inventory')
              .where('partnerUid', isEqualTo: widget.user.uid)
              .snapshots(),
          builder: (context, snap) {
            final docs = snap.data?.docs ?? [];
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Stored Reserve Items (${docs.length})',
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 15),
                ),
                const SizedBox(height: 8),
                ...docs.map((d) {
                  final data = d.data() as Map<String, dynamic>;
                  return DepthCard(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          data['itemName']?.toString() ?? '',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          '${data['quantity']} units',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryGreen,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _AdminAuditView extends StatelessWidget {
  final AsyncValue<List<FoodListingModel>> listingsAsync;
  const _AdminAuditView({required this.listingsAsync});

  @override
  Widget build(BuildContext context) {
    final db = FirebaseFirestore.instance;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Pending NGO & Partner Verifications',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        StreamBuilder<QuerySnapshot>(
          stream: db
              .collection('users')
              .where('role', isEqualTo: 'ngo')
              .where('isVerified', isEqualTo: false)
              .snapshots(),
          builder: (context, snap) {
            final pending = snap.data?.docs ?? [];
            if (pending.isEmpty) {
              return const DepthCard(
                child: Text('All registered NGOs are verified.'),
              );
            }
            return Column(
              children: pending.map((doc) {
                final data = doc.data() as Map<String, dynamic>;
                return DepthCard(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              data['displayName']?.toString() ?? 'NGO',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800),
                            ),
                            Text(
                              data['email']?.toString() ?? '',
                              style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      ElevatedButton(
                        onPressed: () =>
                            doc.reference.update({'isVerified': true}),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryGreen,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Approve'),
                      ),
                    ],
                  ),
                );
              }).toList(),
            );
          },
        ),
        const SizedBox(height: 16),
        const Text(
          'Flagged Quantity Discrepancies',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        listingsAsync.when(
          loading: () => const CircularProgressIndicator(),
          error: (e, _) => Text('$e'),
          data: (all) {
            final flagged = all
                .where((e) => e.status == RescueStatus.flaggedDiscrepancy)
                .toList();
            if (flagged.isEmpty) {
              return const DepthCard(
                child: Text('Zero unexplained quantity discrepancies.'),
              );
            }
            return Column(
              children: flagged.map((f) => _ListingCard(item: f)).toList(),
            );
          },
        ),
      ],
    );
  }
}

class _ImpactProfileTab extends StatelessWidget {
  final AppUserModel user;
  const _ImpactProfileTab({required this.user});

  @override
  Widget build(BuildContext context) {
    final serviceHours = (user.stats.rescuesCompleted * 0.75).toStringAsFixed(1);
    final reliabilityPoints = user.stats.rescuesCompleted * 25;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ShareableImpactSection(user: user),
        const SizedBox(height: 14),
        DepthCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: AppColors.softMint,
                    child: Text(
                      user.displayName.isNotEmpty
                          ? user.displayName[0].toUpperCase()
                          : 'F',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: AppColors.primaryGreen,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.displayName,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${user.role?.label ?? ''} · ${user.email ?? ''}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              Row(
                children: [
                  _MetricCell('Meals Saved', '${user.stats.mealsSaved}'),
                  _MetricCell(
                      'Verified Rescues', '${user.stats.rescuesCompleted}'),
                  _MetricCell('CO2 Saved',
                      '${user.stats.co2KgPrevented.toStringAsFixed(1)} kg'),
                ],
              ),
              if (user.role == UserRole.volunteer) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    _MetricCell('Service Hours', '$serviceHours hrs'),
                    _MetricCell('Reliability Pts', '$reliabilityPoints pts'),
                    _MetricCell('Distance',
                        '${user.stats.kmCovered.toStringAsFixed(1)} km'),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        DepthCard(
          color: AppColors.softMint,
          borderColor: AppColors.primaryGreen,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.workspace_premium_rounded,
                      color: AppColors.primaryGreen),
                  SizedBox(width: 8),
                  Text(
                    'Verified Community Recognition',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                user.stats.rescuesCompleted >= 5
                    ? 'Badge Unlocked: Food Rescue Hero (5+ verified handoffs)'
                    : 'Complete ${5 - user.stats.rescuesCompleted} more verified rescues to unlock the Food Rescue Hero certificate.',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MetricCell extends StatelessWidget {
  final String label;
  final String value;
  const _MetricCell(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: AppColors.primaryGreen,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}