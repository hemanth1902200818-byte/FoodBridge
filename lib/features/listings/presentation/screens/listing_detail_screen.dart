import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/depth_card.dart';
import '../../../auth/data/models/app_user_model.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/models/food_listing_model.dart';
import '../controllers/listings_controller.dart';

class ListingDetailScreen extends ConsumerStatefulWidget {
  final String listingId;
  const ListingDetailScreen({super.key, required this.listingId});

  @override
  ConsumerState<ListingDetailScreen> createState() =>
      _ListingDetailScreenState();
}

class _ListingDetailScreenState extends ConsumerState<ListingDetailScreen> {
  final _otpController = TextEditingController();
  final _qtyController = TextEditingController();
  final _remainingController = TextEditingController(text: '0');
  final _noteController = TextEditingController();

  @override
  void dispose() {
    _otpController.dispose();
    _qtyController.dispose();
    _remainingController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentAppUserProvider).value;
    final listingsAsync = ref.watch(allListingsProvider);
    final actionState = ref.watch(listingActionProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Rescue Chain & Handoff',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: listingsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (items) {
          final match = items.where((e) => e.id == widget.listingId).toList();
          if (match.isEmpty) {
            return const Center(child: Text('Rescue record not found.'));
          }
          final item = match.first;
          if (_qtyController.text.isEmpty) {
            _qtyController.text =
                (item.quantityReceived > 0 ? item.quantityReceived : item.quantityListed)
                    .toString();
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Summary Card
                DepthCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.softMint,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              item.trackingCode,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                                color: AppColors.primaryGreen,
                              ),
                            ),
                          ),
                          _StatusPill(status: item.status),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        item.title,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${item.quantityListed} ${item.quantityUnit} · ${item.dietaryType.label} · ${item.category.label}',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      if (item.photoBase64 != null) ...[
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.memory(
                            base64Decode(item.photoBase64!),
                            height: 165,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ],
                      const Divider(height: 22),
                      _InfoRow(
                        icon: Icons.storefront_rounded,
                        label: 'Donor',
                        value: '${item.donorName} (${item.donorPhone})',
                      ),
                      const SizedBox(height: 8),
                      _InfoRow(
                        icon: Icons.location_on_rounded,
                        label: 'Pickup',
                        value: item.pickupAddress,
                      ),
                      const SizedBox(height: 8),
                      _InfoRow(
                        icon: Icons.timer_rounded,
                        label: 'Safe Until',
                        value: DateFormat('dd MMM, hh:mm a').format(item.safeUntil),
                      ),
                      if (item.partnerName != null) ...[
                        const SizedBox(height: 8),
                        _InfoRow(
                          icon: Icons.volunteer_activism_rounded,
                          label: 'Partner',
                          value: item.partnerName!,
                        ),
                      ],
                      if (item.volunteerName != null) ...[
                        const SizedBox(height: 8),
                        _InfoRow(
                          icon: Icons.delivery_dining_rounded,
                          label: 'Volunteer',
                          value:
                              '${item.volunteerName} (${item.volunteerPhone ?? ''})',
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Quantity Reconciliation Table Card
                DepthCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Accountability & Quantity Reconciliation',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _QtyBox('Listed', item.quantityListed),
                          _QtyBox('Collected', item.quantityCollected),
                          _QtyBox('Received', item.quantityReceived),
                          _QtyBox('Distributed', item.quantityDistributed),
                        ],
                      ),
                      if (item.quantityRemaining > 0 ||
                          (item.remainingNote != null &&
                              item.remainingNote!.isNotEmpty)) ...[
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.urgentAmber.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Remaining: ${item.quantityRemaining} ${item.quantityUnit} · Note: ${item.remainingNote ?? 'No reason logged'}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Role-Specific 2-Step OTP & Action Controls
                if (user != null)
                  _buildRoleActionPanel(context, user, item, actionState),

                // Viral Shareable Impact Card once Completed
                if (item.status == RescueStatus.completed) ...[
                  const SizedBox(height: 14),
                  _ShareableImpactCard(item: item),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildRoleActionPanel(
    BuildContext context,
    AppUserModel user,
    FoodListingModel item,
    AsyncValue<void> actionState,
  ) {
    final repo = ref.read(foodListingRepositoryProvider);

    // 1. Donor sees secret 4-digit Pickup OTP while volunteer is en route
    if (user.uid == item.donorUid &&
        (item.status == RescueStatus.acceptedByPartner ||
            item.status == RescueStatus.volunteerAssigned)) {
      return DepthCard(
        color: AppColors.softMint,
        borderColor: AppColors.primaryGreen,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Donor Pickup Verification Code',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
            const SizedBox(height: 4),
            const Text(
              'Share this 4-digit OTP with the volunteer ONLY when handing over the food:',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 10),
            Center(
              child: Text(
                item.pickupOtp,
                style: const TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 8,
                  color: AppColors.primaryGreen,
                ),
              ),
            ),
          ],
        ),
      );
    }

    // 2. NGO / Community Partner accepts an Available listing
    if (user.role == UserRole.ngo && item.status == RescueStatus.available) {
      return DepthCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Accept Surplus Food Rescue',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
            const SizedBox(height: 6),
            const Text(
              'Claiming locks this donation for your NGO / Community Distribution Point and opens volunteer dispatch.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: actionState.isLoading
                  ? null
                  : () => _execute(
                        () => repo.acceptByPartner(
                          listingId: item.id,
                          partnerUid: user.uid,
                          partnerName: user.displayName,
                          partnerType: 'ngo',
                        ),
                      ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryGreen,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: const Text('Accept & Request Volunteer Pickup'),
            ),
          ],
        ),
      );
    }

    // 3. Volunteer claims an accepted mission
    if (user.role == UserRole.volunteer &&
        item.status == RescueStatus.acceptedByPartner) {
      return DepthCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Open Pickup Mission',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
            const SizedBox(height: 6),
            Text(
              'Deliver to ${item.partnerName ?? 'Partner'} before ${DateFormat('hh:mm a').format(item.safeUntil)}.',
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: actionState.isLoading
                  ? null
                  : () => _execute(
                        () => repo.claimPickupByVolunteer(
                          listingId: item.id,
                          volunteerUid: user.uid,
                          volunteerName: user.displayName,
                          volunteerPhone: user.phoneNumber ?? '',
                        ),
                      ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryGreen,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: const Text('Accept Pickup Mission'),
            ),
          ],
        ),
      );
    }

    // 4. Volunteer enters Donor OTP to confirm Pickup
    if (user.uid == item.volunteerUid &&
        item.status == RescueStatus.volunteerAssigned) {
      return DepthCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Step 1 Handoff: Verify Donor Pickup',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _otpController,
              keyboardType: TextInputType.number,
              maxLength: 4,
              decoration: const InputDecoration(
                labelText: 'Enter 4-Digit Donor Pickup OTP',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _qtyController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Actual Quantity Collected (${item.quantityUnit})',
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: actionState.isLoading
                  ? null
                  : () => _execute(
                        () => repo.confirmPickupWithOtp(
                          listingId: item.id,
                          enteredOtp: _otpController.text,
                          quantityCollected:
                              int.tryParse(_qtyController.text) ??
                                  item.quantityListed,
                        ),
                      ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryGreen,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: const Text('Confirm Pickup & Start Delivery'),
            ),
          ],
        ),
      );
    }

    // 5. Volunteer shows Delivery OTP to Partner once Collected
    if (user.uid == item.volunteerUid &&
        item.status == RescueStatus.collected) {
      return DepthCard(
        color: AppColors.softMint,
        borderColor: AppColors.primaryGreen,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Partner Drop-Off Verification Code',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
            const SizedBox(height: 4),
            Text(
              'Show this 4-digit OTP to ${item.partnerName ?? 'the NGO coordinator'} upon arrival:',
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 10),
            Center(
              child: Text(
                item.deliveryOtp,
                style: const TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 8,
                  color: AppColors.primaryGreen,
                ),
              ),
            ),
          ],
        ),
      );
    }

    // 6. Partner/NGO enters Volunteer Delivery OTP to confirm Receipt
    if (user.uid == item.partnerUid && item.status == RescueStatus.collected) {
      return DepthCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Step 2 Handoff: Confirm Partner Receipt',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _otpController,
              keyboardType: TextInputType.number,
              maxLength: 4,
              decoration: const InputDecoration(
                labelText: 'Enter Volunteer 4-Digit Delivery OTP',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _qtyController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Actual Quantity Received (${item.quantityUnit})',
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: actionState.isLoading
                  ? null
                  : () => _execute(
                        () => repo.confirmDeliveryWithOtp(
                          listingId: item.id,
                          enteredOtp: _otpController.text,
                          quantityReceived:
                              int.tryParse(_qtyController.text) ??
                                  item.quantityCollected,
                        ),
                      ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryGreen,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: const Text('Confirm Food Received'),
            ),
          ],
        ),
      );
    }

    // 7. Partner/NGO logs Final Distribution & Remaining Reconciliation
    if (user.uid == item.partnerUid && item.status == RescueStatus.delivered) {
      return DepthCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Final Stage: Record Distribution & Close',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _qtyController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Quantity Distributed (${item.quantityUnit})',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _remainingController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Quantity Remaining (${item.quantityUnit})',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _noteController,
              decoration: const InputDecoration(
                labelText: 'Explanation for Remaining / Discrepancy',
                hintText: 'e.g., 2 packs stored in cold reserve / spoiled',
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: actionState.isLoading
                  ? null
                  : () => _execute(
                        () => repo.completeAndReconcileDistribution(
                          listing: item,
                          quantityDistributed:
                              int.tryParse(_qtyController.text) ??
                                  item.quantityReceived,
                          quantityRemaining:
                              int.tryParse(_remainingController.text) ?? 0,
                          remainingNote: _noteController.text,
                        ),
                      ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryGreen,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: const Text('Submit Verified Distribution Report'),
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }

  Future<void> _execute(Future<void> Function() task) async {
    final ok = await ref.read(listingActionProvider.notifier).runAction(task);
    if (!mounted) return;
    final state = ref.read(listingActionProvider);
    if (!ok && state.hasError) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.dangerRed,
          content: Text(state.error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } else {
      _otpController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Rescue status updated & verified!')),
      );
    }
  }
}

class _StatusPill extends StatelessWidget {
  final RescueStatus status;
  const _StatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final isFlagged = status == RescueStatus.flaggedDiscrepancy;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isFlagged
            ? AppColors.dangerRed.withValues(alpha: 0.12)
            : AppColors.primaryGreen.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          color: isFlagged ? AppColors.dangerRed : AppColors.primaryGreen,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: AppColors.primaryGreen),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13,
            color: AppColors.textPrimary,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

class _QtyBox extends StatelessWidget {
  final String label;
  final int value;
  const _QtyBox(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.backgroundLight,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.borderSoft),
        ),
        child: Column(
          children: [
            Text(
              '$value',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: AppColors.primaryGreen,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShareableImpactCard extends StatelessWidget {
  final FoodListingModel item;
  const _ShareableImpactCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final co2 = (item.quantityDistributed * 0.8).toStringAsFixed(1);
    return Container(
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
            color: AppColors.primaryGreen.withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'FOODBRIDGE VERIFIED IMPACT',
                style: TextStyle(
                  color: Color(0xFFA7F3D0),
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                ),
              ),
              Icon(Icons.verified_rounded, color: Color(0xFFA7F3D0), size: 20),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '${item.quantityDistributed} ${item.quantityUnit} Rescued!',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Prevented ~$co2 kg of CO2 emissions · Distributed via ${item.partnerName ?? 'Verified Partner'}',
            style: const TextStyle(
              color: Color(0xFFD1FAE5),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}