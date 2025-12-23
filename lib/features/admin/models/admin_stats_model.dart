import 'package:cloud_firestore/cloud_firestore.dart';

class AdminStats {
  final int pendingTransactions;
  final int pendingBoosts;
  final int pendingUpgrades;
  final int totalUsers;
  final double totalRevenue;
  final List<double> monthlyRevenue; // Last 6 months revenue
  final List<int> weeklyNewUsers;    // Last 4 weeks joins
  final List<int> weeklyNewPosts;    // Last 4 weeks posts

  AdminStats({
    this.pendingTransactions = 0,
    this.pendingBoosts = 0,
    this.pendingUpgrades = 0,
    this.totalUsers = 0,
    this.totalRevenue = 0.0,

    this.monthlyRevenue = const [],
    this.weeklyNewUsers = const [],
    this.weeklyNewPosts = const [],
  });

  factory AdminStats.fromMap(Map<String, dynamic> map) {
    return AdminStats(
      pendingTransactions: map['pendingTransactions'] ?? 0,
      pendingBoosts: map['pendingBoosts'] ?? 0,
      pendingUpgrades: map['pendingUpgrades'] ?? 0,
      totalUsers: map['totalUsers'] ?? 0,
      totalRevenue: (map['totalRevenue'] ?? 0).toDouble(),
      monthlyRevenue: List<double>.from(map['monthlyRevenue'] ?? []),
      weeklyNewUsers: List<int>.from(map['weeklyNewUsers'] ?? []),
      weeklyNewPosts: List<int>.from(map['weeklyNewPosts'] ?? []),
    );
  }
}
