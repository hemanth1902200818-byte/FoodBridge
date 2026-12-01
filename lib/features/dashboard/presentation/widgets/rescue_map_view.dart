import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/device_helper_service.dart';
import '../../../../core/widgets/depth_card.dart';
import '../../../listings/data/models/food_listing_model.dart';

class RescueMapView extends StatefulWidget {
  final List<FoodListingModel> listings;

  const RescueMapView({
    super.key,
    required this.listings,
  });

  @override
  State<RescueMapView> createState() => _RescueMapViewState();
}

class _RescueMapViewState extends State<RescueMapView> {
  final MapController _mapController = MapController();
  bool _satelliteMode = false;
  bool _locatingUser = false;
  LatLng? _currentUserLocation;

  // Default fallback center: Bengaluru
  static const LatLng _defaultCenter = LatLng(12.9716, 77.5946);

  LatLng _computeCenter(List<FoodListingModel> validItems) {
    if (_currentUserLocation != null) return _currentUserLocation!;
    if (validItems.isEmpty) return _defaultCenter;
    double latSum = 0;
    double lngSum = 0;
    for (final item in validItems) {
      latSum += item.pickupLat;
      lngSum += item.pickupLng;
    }
    return LatLng(latSum / validItems.length, lngSum / validItems.length);
  }

  Future<void> _goToMyExactLocation() async {
    if (_locatingUser) return;
    setState(() => _locatingUser = true);
    try {
      final loc = await DeviceHelperService.getCurrentLocationWithAddress();
      final exactPoint = LatLng(loc.lat, loc.lng);
      if (!mounted) return;
      setState(() {
        _currentUserLocation = exactPoint;
      });
      _mapController.move(exactPoint, 16.0);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Located: ${loc.address}'),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.dangerRed,
          content: Text(
            'Could not fetch exact GPS: ${e.toString().replaceFirst('Exception: ', '')}',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _locatingUser = false);
    }
  }

  void _openListingSheet(BuildContext context, FoodListingModel item) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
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
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: item.isUrgent
                        ? AppColors.dangerRed.withValues(alpha: 0.12)
                        : AppColors.softMint,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    item.isUrgent ? 'URGENT PICKUP' : item.trackingCode,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: item.isUrgent
                          ? AppColors.dangerRed
                          : AppColors.primaryGreen,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  item.status.label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryGreen,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              item.title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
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
                    size: 16, color: AppColors.primaryGreen),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    item.pickupAddress,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Safe until ${DateFormat('hh:mm a, dd MMM').format(item.safeUntil)}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.urgentAmber,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  context.push('/listing/${item.id}');
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.open_in_new_rounded, size: 18),
                label: const Text(
                  'Open Rescue & OTP Workflow',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showNeedSheet(BuildContext context, Map<String, dynamic> data) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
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
              'Local Community Need Point',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Area: ${data['area'] ?? 'Community Point'}',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              'Estimated Demand: ${data['mealsNeeded'] ?? 0} meals · Partner: ${data['partnerName'] ?? 'Verified Partner'}',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Close'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeWithCoords = widget.listings
        .where((e) =>
            e.status != RescueStatus.completed &&
            e.status != RescueStatus.cancelled &&
            e.pickupLat != 0.0 &&
            e.pickupLng != 0.0)
        .toList();

    final center = _computeCenter(activeWithCoords);

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('local_need_points')
          .snapshots(),
      builder: (context, needSnap) {
        final needDocs = needSnap.data?.docs ?? [];

        final markers = <Marker>[
          if (_currentUserLocation != null)
            Marker(
              point: _currentUserLocation!,
              width: 72,
              height: 72,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade700,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'You',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: Colors.blue.shade600,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.blue.withValues(alpha: 0.35),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ...activeWithCoords.map((item) {
            final color =
                item.isUrgent ? AppColors.dangerRed : AppColors.primaryGreen;

            return Marker(
              point: LatLng(item.pickupLat, item.pickupLng),
              width: 124,
              height: 70,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => _openListingSheet(context, item),
                  borderRadius: BorderRadius.circular(12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.25),
                              blurRadius: 6,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Text(
                          '${item.quantityListed} ${item.quantityUnit}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.location_on_rounded,
                        color: color,
                        size: 32,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
          ...needDocs.where((d) {
            final data = d.data() as Map<String, dynamic>;
            return data['pickupLat'] != null && data['pickupLng'] != null;
          }).map((d) {
            final data = d.data() as Map<String, dynamic>;
            final lat = (data['pickupLat'] as num).toDouble();
            final lng = (data['pickupLng'] as num).toDouble();
            final meals = (data['mealsNeeded'] as num?)?.toInt() ?? 0;

            return Marker(
              point: LatLng(lat, lng),
              width: 120,
              height: 68,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => _showNeedSheet(context, data),
                  borderRadius: BorderRadius.circular(12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.urgentAmber,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Need: $meals meals',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.people_alt_rounded,
                        color: AppColors.urgentAmber,
                        size: 28,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ];

        final tileUrl = _satelliteMode
            ? 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}'
            : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: DepthCard(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    const _LegendItem(
                      color: AppColors.dangerRed,
                      label: 'Urgent (<2h)',
                    ),
                    _LegendItem(
                      color: AppColors.primaryGreen,
                      label: 'Food (${activeWithCoords.length})',
                    ),
                    _LegendItem(
                      color: AppColors.urgentAmber,
                      label: 'Need Points (${needDocs.length})',
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(
              height: 500,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Stack(
                  children: [
                    FlutterMap(
                      mapController: _mapController,
                      options: MapOptions(
                        initialCenter: center,
                        initialZoom: activeWithCoords.isEmpty ? 12.5 : 14.0,
                        minZoom: 3.0,
                        maxZoom: 18.5,
                        interactionOptions: const InteractionOptions(
                          flags: InteractiveFlag.all,
                        ),
                      ),
                      children: [
                        TileLayer(
                          urlTemplate: tileUrl,
                          userAgentPackageName: 'com.foodbridge.app',
                        ),
                        MarkerLayer(markers: markers),
                      ],
                    ),
                    // Top-Left Map Layer Switcher: Default (Street) vs Satellite
                    Positioned(
                      top: 12,
                      left: 12,
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceWhite,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.16),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _LayerChip(
                              label: 'Default',
                              icon: Icons.map_outlined,
                              active: !_satelliteMode,
                              onTap: () =>
                                  setState(() => _satelliteMode = false),
                            ),
                            _LayerChip(
                              label: 'Satellite',
                              icon: Icons.satellite_alt_rounded,
                              active: _satelliteMode,
                              onTap: () =>
                                  setState(() => _satelliteMode = true),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Bottom-Right Zoom & Exact My Location Controls
                    Positioned(
                      right: 12,
                      bottom: 12,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FloatingActionButton.small(
                            heroTag: 'zoom_in_map',
                            backgroundColor: AppColors.surfaceWhite,
                            foregroundColor: AppColors.textPrimary,
                            onPressed: () {
                              final zoom = _mapController.camera.zoom + 1;
                              _mapController.move(
                                _mapController.camera.center,
                                zoom.clamp(3.0, 18.5),
                              );
                            },
                            child: const Icon(Icons.add_rounded),
                          ),
                          const SizedBox(height: 6),
                          FloatingActionButton.small(
                            heroTag: 'zoom_out_map',
                            backgroundColor: AppColors.surfaceWhite,
                            foregroundColor: AppColors.textPrimary,
                            onPressed: () {
                              final zoom = _mapController.camera.zoom - 1;
                              _mapController.move(
                                _mapController.camera.center,
                                zoom.clamp(3.0, 18.5),
                              );
                            },
                            child: const Icon(Icons.remove_rounded),
                          ),
                          const SizedBox(height: 8),
                          FloatingActionButton.small(
                            heroTag: 'recenter_rescue_map',
                            backgroundColor: AppColors.surfaceWhite,
                            foregroundColor: AppColors.primaryGreen,
                            onPressed: _goToMyExactLocation,
                            child: _locatingUser
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.primaryGreen,
                                    ),
                                  )
                                : const Icon(Icons.my_location_rounded),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _LayerChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  const _LayerChip({
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active ? AppColors.primaryGreen : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: active ? Colors.white : AppColors.textSecondary,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: active ? Colors.white : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendItem({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}