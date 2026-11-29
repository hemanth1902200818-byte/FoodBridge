import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole {
  donor,
  volunteer,
  ngo,
  admin;

  String get value => name;

  String get label {
    switch (this) {
      case UserRole.donor:
        return 'Food Donor';
      case UserRole.volunteer:
        return 'Volunteer Rider';
      case UserRole.ngo:
        return 'NGO / Shelter';
      case UserRole.admin:
        return 'Super Admin';
    }
  }

  static UserRole? fromString(String? raw) {
    if (raw == null) return null;
    for (final role in UserRole.values) {
      if (role.name == raw) return role;
    }
    return null;
  }
}

class UserStats {
  final int mealsSaved;
  final int rescuesCompleted;
  final double kmCovered;
  final double co2KgPrevented;

  const UserStats({
    this.mealsSaved = 0,
    this.rescuesCompleted = 0,
    this.kmCovered = 0.0,
    this.co2KgPrevented = 0.0,
  });

  factory UserStats.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const UserStats();
    return UserStats(
      mealsSaved: (map['mealsSaved'] as num?)?.toInt() ?? 0,
      rescuesCompleted: (map['rescuesCompleted'] as num?)?.toInt() ?? 0,
      kmCovered: (map['kmCovered'] as num?)?.toDouble() ?? 0.0,
      co2KgPrevented: (map['co2KgPrevented'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toMap() => {
        'mealsSaved': mealsSaved,
        'rescuesCompleted': rescuesCompleted,
        'kmCovered': kmCovered,
        'co2KgPrevented': co2KgPrevented,
      };
}

class AppUserModel {
  final String uid;
  final String? email;
  final String? phoneNumber;
  final String displayName;
  final String? photoUrl;
  final UserRole? role;
  final bool onboardingCompleted;
  final bool isVerified;
  final String? ngoId;
  final UserStats stats;

  const AppUserModel({
    required this.uid,
    this.email,
    this.phoneNumber,
    required this.displayName,
    this.photoUrl,
    this.role,
    this.onboardingCompleted = false,
    this.isVerified = false,
    this.ngoId,
    this.stats = const UserStats(),
  });

  factory AppUserModel.fromDoc(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return AppUserModel(
      uid: doc.id,
      email: data['email'] as String?,
      phoneNumber: data['phoneNumber'] as String?,
      displayName: (data['displayName'] as String?) ?? 'FoodBridge Member',
      photoUrl: data['photoUrl'] as String?,
      role: UserRole.fromString(data['role'] as String?),
      onboardingCompleted: (data['onboardingCompleted'] as bool?) ?? false,
      isVerified: (data['isVerified'] as bool?) ?? false,
      ngoId: data['ngoId'] as String?,
      stats: UserStats.fromMap(data['stats'] as Map<String, dynamic>?),
    );
  }
}
