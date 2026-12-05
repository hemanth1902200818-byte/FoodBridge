import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/device_helper_service.dart';
import '../../../../core/widgets/depth_card.dart';
import '../../../auth/data/models/app_user_model.dart';
import '../../../listings/data/models/food_listing_model.dart';
import '../../../listings/presentation/controllers/listings_controller.dart';
import 'rescue_map_view.dart';
import 'role_profile_view.dart';

class NgoDashboardView extends ConsumerStatefulWidget {
  final AppUserModel user;

  const NgoDashboardView({
    super.key,
    required this.user,
  });

  @override
  ConsumerState<NgoDashboardView> createState() => _NgoDashboardViewState();
}

class _NgoDashboardViewState extends ConsumerState<NgoDashboardView> {
  int _tabIndex = 0;

  final _itemController = TextEditingController();
  final _qtyController = TextEditingController();
  final _needAreaController = TextEditingController();
  final _needMealsController = TextEditingController();

  double _needLat = 12.9716;
  double _needLng = 77.5946;
  bool _fetchingGps = false;

  @override
  void initState() {
    super.initState();
    _detectLocation();
  }

  Future<void> _detectLocation() async {
    setState(() => _fetchingGps = true);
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
    } finally {
      if (mounted) setState(() => _fetchingGps = false);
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

  Future<void> _bookStorableDonation(FoodListingModel item) async {
    try {
      await FirebaseFirestore.instance
          .collection('food_listings')
          .doc(item.id)
          .update({
        'status': RescueStatus.acceptedByPartner.name,
        'partnerUid': widget.user.uid,
        'partnerName': widget.user.displayName,
        'acceptedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Booked "${item.title}" for NGO collection & storage.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.dangerRed,
          content: Text('Could not book item: $e'),
        ),
      );
    }
  }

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
                Icons.warehouse_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'NGO Storage & Relief',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 17,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  'Storable Rations, FEFO Inventory & Needs',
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
                final storableBookings = all
                    .where((e) =>
                        e.category == FoodCategory.packagedReserve &&
                        e.status != RescueStatus.cancelled)
                    .toList();

                if (_tabIndex == 0) {
                  return _buildStorableBookingsTab(storableBookings);
                }
                if (_tabIndex == 1) {
                  return _buildStorageInventoryTab();
                }
                return _buildCommunityNeedsTab(all);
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
            icon: Icon(Icons.inventory_outlined),
            selectedIcon:
                Icon(Icons.inventory_rounded, color: AppColors.primaryGreen),
            label: 'Bookings',
          ),
          NavigationDestination(
            icon: Icon(Icons.shelves),
            selectedIcon: Icon(Icons.shelves, color: AppColors.primaryGreen),
            label: 'Storage',
          ),
          NavigationDestination(
            icon: Icon(Icons.location_city_outlined),
            selectedIcon: Icon(Icons.location_city_rounded,
                color: AppColors.primaryGreen),
            label: 'Need Points',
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

  Widget _buildStorableBookingsTab(List<FoodListingModel> storableBookings) {
    final openCount =
        storableBookings.where((e) => e.status == RescueStatus.available).length;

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
                widget.user.displayName,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Collect storable rations & packaged surplus for NGO warehouse storage and relief drives.',
                style: TextStyle(color: Color(0xFFD1FAE5), fontSize: 12),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _NgoStat('Open Bookings', '$openCount'),
                  _NgoStat('Total Storable', '${storableBookings.length}'),
                  _NgoStat('Meals Logged', '${widget.user.stats.mealsSaved}'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Storable & Packaged Food Bookings',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        if (storableBookings.isEmpty)
          const DepthCard(
            padding: EdgeInsets.all(20),
            child: Text(
              'No storable or packaged food donations available right now. When donors post storable items, they appear here for NGO booking.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
          )
        else
          ...storableBookings.map((item) {
            final isAvailable = item.status == RescueStatus.available;
            return DepthCard(
              margin: const EdgeInsets.only(bottom: 12),
              onTap: () => context.push('/listing/${item.id}'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.softMint,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          item.trackingCode,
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
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${item.quantityListed} ${item.quantityUnit} · Donor: ${item.donorName}',
                    style: const TextStyle(
                        fontSize: 12.5, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Pickup: ${item.pickupAddress} · Best before ${DateFormat('dd MMM').format(item.safeUntil)}',
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textSecondary),
                  ),
                  if (isAvailable) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 44,
                      child: ElevatedButton.icon(
                        onPressed: () => _bookStorableDonation(item),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryGreen,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.bookmark_added_rounded, size: 18),
                        label: const Text(
                          'Book for NGO Storage Collection',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildStorageInventoryTab() {
    final db = FirebaseFirestore.instance;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        DepthCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Add Storable Stock to NGO Warehouse (FEFO)',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 4),
              const Text(
                'Record dry rations, grains, oil tins, and sealed packs stored by your NGO for first-expired-first-out distribution.',
                style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _itemController,
                      decoration: const InputDecoration(
                        labelText: 'Stored Item (e.g., Rice 25kg Sack)',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _qtyController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Units'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    if (_itemController.text.trim().isEmpty) return;
                    final qty = int.tryParse(_qtyController.text.trim()) ?? 1;
                    await db.collection('reserve_inventory').add({
                      'partnerUid': widget.user.uid,
                      'partnerName': widget.user.displayName,
                      'itemName': _itemController.text.trim(),
                      'quantity': qty,
                      'createdAt': FieldValue.serverTimestamp(),
                    });
                    _itemController.clear();
                    _qtyController.clear();
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Stock added to NGO Storage Inventory.'),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.add_box_rounded, size: 18),
                  label: const Text(
                    'Store in NGO Inventory',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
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
                  'NGO Stored Reserve Items (${docs.length})',
                  style: const TextStyle(
                      fontSize: 15.5, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                if (docs.isEmpty)
                  const DepthCard(
                    child: Text(
                      'No stored items logged yet.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  )
                else
                  ...docs.map((d) {
                    final data = d.data() as Map<String, dynamic>;
                    final currentQty = (data['quantity'] as num?)?.toInt() ?? 0;
                    return DepthCard(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              data['itemName']?.toString() ?? 'Reserve Item',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                          Text(
                            '$currentQty units',
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              color: AppColors.primaryGreen,
                            ),
                          ),
                          if (currentQty > 0) ...[
                            const SizedBox(width: 8),
                            IconButton(
                              tooltip: 'Dispatch 1 Unit',
                              icon: const Icon(Icons.remove_circle_outline,
                                  color: AppColors.urgentAmber),
                              onPressed: () => d.reference.update({
                                'quantity': currentQty - 1,
                              }),
                            ),
                          ],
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

  Widget _buildCommunityNeedsTab(List<FoodListingModel> allListings) {
    final db = FirebaseFirestore.instance;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        DepthCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pin Local Community Need Point',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 4),
              const Text(
                'Mark high-demand zones with GPS so community relief routes stay targeted.',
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
                        labelText: 'Area / Shelter Name',
                        suffixIcon: IconButton(
                          tooltip: 'Detect GPS',
                          onPressed: _fetchingGps ? null : _detectLocation,
                          icon: _fetchingGps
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
                'GPS: ${_needLat.toStringAsFixed(4)}, ${_needLng.toStringAsFixed(4)}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryGreen,
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    if (_needAreaController.text.trim().isEmpty) return;
                    await db.collection('local_need_points').add({
                      'partnerUid': widget.user.uid,
                      'partnerName': widget.user.displayName,
                      'area': _needAreaController.text.trim(),
                      'mealsNeeded':
                          int.tryParse(_needMealsController.text.trim()) ?? 50,
                      'pickupLat': _needLat,
                      'pickupLng': _needLng,
                      'updatedAt': FieldValue.serverTimestamp(),
                    });
                    _needAreaController.clear();
                    _needMealsController.clear();
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Need Point pinned on the Rescue Map.'),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.add_location_alt_rounded, size: 18),
                  label: const Text(
                    'Publish Need Point on Map',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        RescueMapView(listings: allListings),
      ],
    );
  }
}

class _NgoStat extends StatelessWidget {
  final String label;
  final String value;
  const _NgoStat(this.label, this.value);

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
                fontSize: 17,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                color: Color(0xFFD1FAE5),
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}