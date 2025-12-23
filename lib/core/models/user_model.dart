import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String? displayName;
  final String? phoneNumber;
  final String? email;
  final String? photoUrl;
  final DateTime joinedAt;
  final bool isSeller;
  final bool isVerified;
  final bool isAdmin;
  final UserStats stats;
  final int boostCredits;
  final String? subscriptionPlan;
  final DateTime? subscriptionExpiry;
  final List<String> hiddenPosts;
  final int warningCount;

  final bool isBanned;
  final bool hasRatedApp;

  UserModel({
    required this.uid,
    this.displayName,
    this.phoneNumber,
    this.email,
    this.photoUrl,
    required this.joinedAt,
    this.isSeller = false,
    this.isVerified = false,
    this.isAdmin = false,
    required this.stats,
    this.boostCredits = 0,
    this.subscriptionPlan,
    this.subscriptionExpiry,
    this.hiddenPosts = const [],
    this.warningCount = 0,

    this.isBanned = false,
    this.hasRatedApp = false,
  });

  factory UserModel.fromMap(Map<String, dynamic> map, String uid) {
    return UserModel(
      uid: uid,
      displayName: map['displayName'],
      phoneNumber: map['phoneNumber'],
      email: map['email'],
      photoUrl: map['photoUrl'],
      joinedAt: (map['joinedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isSeller: map['isSeller'] ?? false,
      isVerified: map['isVerified'] ?? false,
      isAdmin: map['isAdmin'] ?? false,
      stats: UserStats.fromMap(map['stats'] ?? {}),
      boostCredits: map['boostCredits'] ?? 0,
      subscriptionPlan: map['subscriptionPlan'],
      subscriptionExpiry: (map['subscriptionExpiry'] as Timestamp?)?.toDate(),
      hiddenPosts: List<String>.from(map['hiddenPosts'] ?? []),
      warningCount: map['warningCount'] ?? 0,

      isBanned: map['isBanned'] ?? false,
      hasRatedApp: map['hasRatedApp'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'displayName': displayName,
      'phoneNumber': phoneNumber,
      'email': email,
      'photoUrl': photoUrl,
      'joinedAt': Timestamp.fromDate(joinedAt),
      'isSeller': isSeller,
      'isVerified': isVerified,
      'isAdmin': isAdmin,
      'stats': stats.toMap(),
      'boostCredits': boostCredits,
      'subscriptionPlan': subscriptionPlan,
      'subscriptionExpiry': subscriptionExpiry != null ? Timestamp.fromDate(subscriptionExpiry!) : null,
      'hiddenPosts': hiddenPosts,
      'warningCount': warningCount,

      'isBanned': isBanned,
      'hasRatedApp': hasRatedApp,
    };
  }
}

class UserStats {
  final int posts;
  final int sold;
  final double rating;
  final int reviewCount;
  final int responseRate;
  final int responseTime; // in minutes

  UserStats({
    this.posts = 0, 
    this.sold = 0, 
    this.rating = 0.0,
    this.reviewCount = 0,
    this.responseRate = 0,
    this.responseTime = 0,
  });

  factory UserStats.fromMap(Map<String, dynamic> map) {
    return UserStats(
      posts: map['posts'] ?? 0,
      sold: map['sold'] ?? 0,
      rating: (map['rating'] ?? 0.0).toDouble(),
      reviewCount: map['reviewCount'] ?? 0,
      responseRate: map['responseRate'] ?? 0,
      responseTime: map['responseTime'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'posts': posts,
      'sold': sold,
      'rating': rating,
      'reviewCount': reviewCount,
      'responseRate': responseRate,
      'responseTime': responseTime,
    };
  }
}
