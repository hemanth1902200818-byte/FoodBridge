import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/depth_card.dart';
import '../../../auth/data/models/app_user_model.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/models/food_listing_model.dart';
import '../controllers/listings_controller.dart';

class ListingDetailScreen extends ConsumerWidget {
  final String listingId;

  const ListingDetailScreen({
    super.key,
    required this.listingId,
  });

  Future<void> _openMaps(BuildContext context, double lat, double lng) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=driving',
    );
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not launch map navigation')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listingsAsync = ref.watch(allListingsProvider);
    final currentUser = ref.watch(currentAppUserProvider).value;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Pickup Details & Tracking',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: listingsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (items) {
          FoodListingModel? listing;
          for (final item in items) {
            if (item.id == listingId) {
              listing = item;
              break;
            }
          }

          if (listing == null) {
            return const Center(child: Text('Listing not found.'));
          }

          final item = listing;
          final isAssignedToMe =
              currentUser != null && item.volunteerUid == currentUser.uid;
          final isAssignedToOther = item.volunteerUid != null &&
              item.volunteerUid!.isNotEmpty &&
              !isAssignedToMe;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              DepthCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.softMint,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            item.status.label.toUpperCase(),
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              color: AppColors.primaryGreen,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          item.trackingCode,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      item.title,
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${item.quantityListed} ${item.quantityUnit} · ${item.dietaryType.label}',
                      style: const TextStyle(
                          fontSize: 13.5, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Donor: ${item.donorName}',
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Pickup Address: ${item.pickupAddress}',
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Safe Until: ${DateFormat('dd MMM, hh:mm a').format(item.safeUntil)}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.urgentAmber,
                      ),
                    ),
                    if (item.volunteerName != null &&
                        item.volunteerName!.isNotEmpty) ...[
                      const Divider(height: 22),
                      Text(
                        isAssignedToMe
                            ? 'Assigned Rider: ${item.volunteerName} (You)'
                            : 'Assigned Rider: ${item.volunteerName}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryGreen,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: () =>
                      _openMaps(context, item.pickupLat, item.pickupLng),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.forestDark,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.navigation_rounded),
                  label: const Text(
                    'Navigate to Pickup Location',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              if (isAssignedToMe) ...[
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      await FirebaseFirestore.instance
                          .collection('food_listings')
                          .doc(item.id)
                          .update({
                        'status': RescueStatus.acceptedByPartner.name,
                        'pickedUpByVolunteer': true,
                        'pickedUpAt': FieldValue.serverTimestamp(),
                      });
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                              'Pickup confirmed! Return to Active Ride to upload distribution proof.'),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryGreen,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.check_circle_rounded),
                    label: const Text(
                      'Confirm Pickup with Donor',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ] else if (isAssignedToOther) ...[
                const DepthCard(
                  child: Text(
                    'This pickup is currently locked by another volunteer rider.',
                    style: TextStyle(
                      color: AppColors.dangerRed,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ] else if (currentUser != null &&
                  currentUser.role == UserRole.volunteer) ...[
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      await FirebaseFirestore.instance
                          .collection('food_listings')
                          .doc(item.id)
                          .update({
                        'status': RescueStatus.acceptedByPartner.name,
                        'volunteerUid': currentUser.uid,
                        'volunteerName': currentUser.displayName,
                        'pickedUpByVolunteer': false,
                        'claimedAt': FieldValue.serverTimestamp(),
                      });
                      if (!context.mounted) return;
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryGreen,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.two_wheeler_rounded),
                    label: const Text(
                      'Accept Pickup',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}