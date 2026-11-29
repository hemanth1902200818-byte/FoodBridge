import 'package:cloud_firestore/cloud_firestore.dart';

enum FoodCategory {
  freshCooked,
  packagedReserve;

  String get label {
    switch (this) {
      case FoodCategory.freshCooked:
        return 'Fresh Cooked Food';
      case FoodCategory.packagedReserve:
        return 'Packaged / Dry Rations';
    }
  }

  static FoodCategory fromString(String? raw) {
    return raw == 'packagedReserve'
        ? FoodCategory.packagedReserve
        : FoodCategory.freshCooked;
  }
}

enum DietaryType {
  veg,
  nonVeg,
  vegan;

  String get label {
    switch (this) {
      case DietaryType.veg:
        return 'Pure Veg';
      case DietaryType.nonVeg:
        return 'Non-Veg';
      case DietaryType.vegan:
        return 'Vegan';
    }
  }

  static DietaryType fromString(String? raw) {
    for (final t in DietaryType.values) {
      if (t.name == raw) return t;
    }
    return DietaryType.veg;
  }
}

enum RescueStatus {
  available,
  acceptedByPartner,
  volunteerAssigned,
  collected,
  delivered,
  completed,
  flaggedDiscrepancy,
  expired,
  cancelled;

  String get label {
    switch (this) {
      case RescueStatus.available:
        return 'Available';
      case RescueStatus.acceptedByPartner:
        return 'Partner Accepted';
      case RescueStatus.volunteerAssigned:
        return 'Volunteer En Route';
      case RescueStatus.collected:
        return 'Collected';
      case RescueStatus.delivered:
        return 'Delivered to Partner';
      case RescueStatus.completed:
        return 'Distributed & Closed';
      case RescueStatus.flaggedDiscrepancy:
        return 'Audit Flagged';
      case RescueStatus.expired:
        return 'Expired';
      case RescueStatus.cancelled:
        return 'Cancelled';
    }
  }

  static RescueStatus fromString(String? raw) {
    for (final s in RescueStatus.values) {
      if (s.name == raw) return s;
    }
    return RescueStatus.available;
  }
}

class FoodListingModel {
  final String id;
  final String trackingCode;
  final String donorUid;
  final String donorName;
  final String donorPhone;
  final String title;
  final FoodCategory category;
  final DietaryType dietaryType;
  final String storageCondition;
  final String? allergens;
  final String? photoBase64;

  // Quantity Reconciliation Chain
  final int quantityListed;
  final String quantityUnit;
  final int quantityCollected;
  final int quantityReceived;
  final int quantityDistributed;
  final int quantityRemaining;
  final String? remainingNote;

  // Time & Safety Windows
  final DateTime preparedAt;
  final DateTime safeUntil;
  final DateTime createdAt;

  // Pickup Location
  final String pickupAddress;
  final double pickupLat;
  final double pickupLng;

  // Chain of Custody
  final RescueStatus status;
  final String? partnerUid;
  final String? partnerName;
  final String? partnerType; // 'ngo' or 'community_partner'
  final String? volunteerUid;
  final String? volunteerName;
  final String? volunteerPhone;

  // 2-Step Secure Handoff OTPs
  final String pickupOtp;
  final String deliveryOtp;

  const FoodListingModel({
    required this.id,
    required this.trackingCode,
    required this.donorUid,
    required this.donorName,
    required this.donorPhone,
    required this.title,
    required this.category,
    required this.dietaryType,
    required this.storageCondition,
    this.allergens,
    this.photoBase64,
    required this.quantityListed,
    required this.quantityUnit,
    this.quantityCollected = 0,
    this.quantityReceived = 0,
    this.quantityDistributed = 0,
    this.quantityRemaining = 0,
    this.remainingNote,
    required this.preparedAt,
    required this.safeUntil,
    required this.createdAt,
    required this.pickupAddress,
    required this.pickupLat,
    required this.pickupLng,
    this.status = RescueStatus.available,
    this.partnerUid,
    this.partnerName,
    this.partnerType,
    this.volunteerUid,
    this.volunteerName,
    this.volunteerPhone,
    required this.pickupOtp,
    required this.deliveryOtp,
  });

  bool get isUrgent =>
      status == RescueStatus.available &&
      safeUntil.difference(DateTime.now()).inMinutes <= 120 &&
      safeUntil.isAfter(DateTime.now());

  bool get isExpired =>
      status == RescueStatus.available && DateTime.now().isAfter(safeUntil);

  factory FoodListingModel.fromDoc(DocumentSnapshot doc) {
    final d = (doc.data() as Map<String, dynamic>?) ?? {};
    return FoodListingModel(
      id: doc.id,
      trackingCode: (d['trackingCode'] as String?) ?? 'FB-0000',
      donorUid: (d['donorUid'] as String?) ?? '',
      donorName: (d['donorName'] as String?) ?? 'Donor',
      donorPhone: (d['donorPhone'] as String?) ?? '',
      title: (d['title'] as String?) ?? 'Surplus Food',
      category: FoodCategory.fromString(d['category'] as String?),
      dietaryType: DietaryType.fromString(d['dietaryType'] as String?),
      storageCondition: (d['storageCondition'] as String?) ?? 'Hot / Room Temp',
      allergens: d['allergens'] as String?,
      photoBase64: d['photoBase64'] as String?,
      quantityListed: (d['quantityListed'] as num?)?.toInt() ?? 0,
      quantityUnit: (d['quantityUnit'] as String?) ?? 'meals',
      quantityCollected: (d['quantityCollected'] as num?)?.toInt() ?? 0,
      quantityReceived: (d['quantityReceived'] as num?)?.toInt() ?? 0,
      quantityDistributed: (d['quantityDistributed'] as num?)?.toInt() ?? 0,
      quantityRemaining: (d['quantityRemaining'] as num?)?.toInt() ?? 0,
      remainingNote: d['remainingNote'] as String?,
      preparedAt: (d['preparedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      safeUntil: (d['safeUntil'] as Timestamp?)?.toDate() ??
          DateTime.now().add(const Duration(hours: 3)),
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      pickupAddress: (d['pickupAddress'] as String?) ?? '',
      pickupLat: (d['pickupLat'] as num?)?.toDouble() ?? 0.0,
      pickupLng: (d['pickupLng'] as num?)?.toDouble() ?? 0.0,
      status: RescueStatus.fromString(d['status'] as String?),
      partnerUid: d['partnerUid'] as String?,
      partnerName: d['partnerName'] as String?,
      partnerType: d['partnerType'] as String?,
      volunteerUid: d['volunteerUid'] as String?,
      volunteerName: d['volunteerName'] as String?,
      volunteerPhone: d['volunteerPhone'] as String?,
      pickupOtp: (d['pickupOtp'] as String?) ?? '1234',
      deliveryOtp: (d['deliveryOtp'] as String?) ?? '5678',
    );
  }
}