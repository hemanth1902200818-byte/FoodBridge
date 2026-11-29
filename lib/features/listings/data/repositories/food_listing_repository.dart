import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/food_listing_model.dart';

class FoodListingRepository {
  final FirebaseFirestore _firestore;

  FoodListingRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  String _generateOtp() {
    final rng = Random.secure();
    return (1000 + rng.nextInt(9000)).toString();
  }

  String _generateTrackingCode() {
    final rng = Random.secure();
    return 'FB-${DateTime.now().year}-${1000 + rng.nextInt(9000)}';
  }

  /// Live stream of all food listings ordered newest first.
  Stream<List<FoodListingModel>> watchAllListings() {
    return _firestore
        .collection('food_listings')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(FoodListingModel.fromDoc).toList());
  }

  /// Live stream of listings posted by a specific donor.
  Stream<List<FoodListingModel>> watchDonorListings(String donorUid) {
    return _firestore
        .collection('food_listings')
        .where('donorUid', isEqualTo: donorUid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(FoodListingModel.fromDoc).toList());
  }

  /// Publish a new surplus food donation (Fresh Cooked or Packaged Reserve).
  Future<void> createListing({
    required String donorUid,
    required String donorName,
    required String donorPhone,
    required String title,
    required FoodCategory category,
    required DietaryType dietaryType,
    required String storageCondition,
    String? allergens,
    String? photoBase64,
    required int quantityListed,
    required String quantityUnit,
    required DateTime preparedAt,
    required DateTime safeUntil,
    required String pickupAddress,
    required double pickupLat,
    required double pickupLng,
  }) async {
    final docRef = _firestore.collection('food_listings').doc();
    await docRef.set({
      'id': docRef.id,
      'trackingCode': _generateTrackingCode(),
      'donorUid': donorUid,
      'donorName': donorName,
      'donorPhone': donorPhone,
      'title': title.trim(),
      'category': category.name,
      'dietaryType': dietaryType.name,
      'storageCondition': storageCondition.trim(),
      'allergens': allergens?.trim(),
      'photoBase64': photoBase64,
      'quantityListed': quantityListed,
      'quantityUnit': quantityUnit,
      'quantityCollected': 0,
      'quantityReceived': 0,
      'quantityDistributed': 0,
      'quantityRemaining': 0,
      'remainingNote': null,
      'preparedAt': Timestamp.fromDate(preparedAt),
      'safeUntil': Timestamp.fromDate(safeUntil),
      'createdAt': FieldValue.serverTimestamp(),
      'pickupAddress': pickupAddress.trim(),
      'pickupLat': pickupLat,
      'pickupLng': pickupLng,
      'status': RescueStatus.available.name,
      'partnerUid': null,
      'partnerName': null,
      'partnerType': null,
      'volunteerUid': null,
      'volunteerName': null,
      'volunteerPhone': null,
      'pickupOtp': _generateOtp(),
      'deliveryOtp': _generateOtp(),
    });
  }

  /// Step 2: NGO or Approved Community Partner accepts the donation (atomic transaction).
  Future<void> acceptByPartner({
    required String listingId,
    required String partnerUid,
    required String partnerName,
    required String partnerType,
  }) async {
    final ref = _firestore.collection('food_listings').doc(listingId);
    await _firestore.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) throw Exception('Listing no longer exists.');
      final currentStatus = snap.data()?['status'] as String?;
      if (currentStatus != RescueStatus.available.name) {
        throw Exception('This donation was already accepted by another partner.');
      }
      tx.update(ref, {
        'status': RescueStatus.acceptedByPartner.name,
        'partnerUid': partnerUid,
        'partnerName': partnerName,
        'partnerType': partnerType,
        'acceptedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  /// Step 3: Verified Volunteer claims the pickup mission (atomic single-assignment lock).
  Future<void> claimPickupByVolunteer({
    required String listingId,
    required String volunteerUid,
    required String volunteerName,
    required String volunteerPhone,
  }) async {
    final ref = _firestore.collection('food_listings').doc(listingId);
    await _firestore.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) throw Exception('Listing not found.');
      final data = snap.data()!;
      if (data['volunteerUid'] != null) {
        throw Exception('Another volunteer already claimed this pickup.');
      }
      if (data['status'] != RescueStatus.acceptedByPartner.name) {
        throw Exception('This listing is not open for volunteer assignment.');
      }
      tx.update(ref, {
        'status': RescueStatus.volunteerAssigned.name,
        'volunteerUid': volunteerUid,
        'volunteerName': volunteerName,
        'volunteerPhone': volunteerPhone,
        'assignedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  /// Step 4: Volunteer verifies Donor's 4-digit Pickup OTP and records exact collected quantity.
  Future<void> confirmPickupWithOtp({
    required String listingId,
    required String enteredOtp,
    required int quantityCollected,
  }) async {
    final ref = _firestore.collection('food_listings').doc(listingId);
    final snap = await ref.get();
    if (!snap.exists) throw Exception('Listing not found.');
    final actualOtp = snap.data()?['pickupOtp'] as String?;
    if (actualOtp != enteredOtp.trim()) {
      throw Exception('Invalid Donor Pickup OTP. Please ask the donor for the 4-digit code.');
    }
    await ref.update({
      'status': RescueStatus.collected.name,
      'quantityCollected': quantityCollected,
      'collectedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Step 5: Partner/NGO verifies Volunteer's 4-digit Delivery OTP and confirms received quantity.
  Future<void> confirmDeliveryWithOtp({
    required String listingId,
    required String enteredOtp,
    required int quantityReceived,
  }) async {
    final ref = _firestore.collection('food_listings').doc(listingId);
    final snap = await ref.get();
    if (!snap.exists) throw Exception('Listing not found.');
    final actualOtp = snap.data()?['deliveryOtp'] as String?;
    if (actualOtp != enteredOtp.trim()) {
      throw Exception('Invalid Delivery OTP. Check the 4-digit code on the volunteer screen.');
    }
    await ref.update({
      'status': RescueStatus.delivered.name,
      'quantityReceived': quantityReceived,
      'deliveredAt': FieldValue.serverTimestamp(),
    });
  }

  /// Step 6 & 7: Reconcile distributed vs. remaining food, flag unexplained discrepancies,
  /// and credit verified impact stats to Donor, Volunteer, and Partner.
  Future<void> completeAndReconcileDistribution({
    required FoodListingModel listing,
    required int quantityDistributed,
    required int quantityRemaining,
    String? remainingNote,
  }) async {
    final accountedTotal = quantityDistributed + quantityRemaining;
    final hasUnexplainedLoss = accountedTotal < listing.quantityReceived &&
        (remainingNote == null || remainingNote.trim().isEmpty);

    final finalStatus = hasUnexplainedLoss
        ? RescueStatus.flaggedDiscrepancy
        : RescueStatus.completed;

    final batch = _firestore.batch();
    final listingRef = _firestore.collection('food_listings').doc(listing.id);

    batch.update(listingRef, {
      'status': finalStatus.name,
      'quantityDistributed': quantityDistributed,
      'quantityRemaining': quantityRemaining,
      'remainingNote': remainingNote?.trim(),
      'closedAt': FieldValue.serverTimestamp(),
    });

    final co2Saved = quantityDistributed * 0.8;

    if (listing.donorUid.isNotEmpty) {
      batch.set(
        _firestore.collection('users').doc(listing.donorUid),
        {
          'stats': {
            'mealsSaved': FieldValue.increment(quantityDistributed),
            'rescuesCompleted': FieldValue.increment(1),
            'co2KgPrevented': FieldValue.increment(co2Saved),
          }
        },
        SetOptions(merge: true),
      );
    }

    if (listing.volunteerUid != null && listing.volunteerUid!.isNotEmpty) {
      batch.set(
        _firestore.collection('users').doc(listing.volunteerUid!),
        {
          'stats': {
            'mealsSaved': FieldValue.increment(quantityDistributed),
            'rescuesCompleted': FieldValue.increment(1),
            'kmCovered': FieldValue.increment(3.2),
            'co2KgPrevented': FieldValue.increment(co2Saved),
          }
        },
        SetOptions(merge: true),
      );
    }

    if (listing.partnerUid != null && listing.partnerUid!.isNotEmpty) {
      batch.set(
        _firestore.collection('users').doc(listing.partnerUid!),
        {
          'stats': {
            'mealsSaved': FieldValue.increment(quantityDistributed),
            'rescuesCompleted': FieldValue.increment(1),
            'co2KgPrevented': FieldValue.increment(co2Saved),
          }
        },
        SetOptions(merge: true),
      );
    }

    await batch.commit();
  }
}