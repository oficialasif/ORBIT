import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/user_provider.dart';
import '../../auth/repositories/auth_repository.dart';
import '../repositories/admin_repository.dart';
import '../models/admin_stats_model.dart' as import_stats;

// Import the sub-screens
import 'payment_verification_screen.dart';
import 'boost_requests_screen.dart';
import 'premium_requests_screen.dart';
import 'all_users_screen.dart'; // Import
import 'admin_transaction_history_screen.dart'; // Import
import 'package:orbit/features/admin/widgets/dashboard_charts.dart';
import 'reported_content_screen.dart'; // Import

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  int _selectedIndex = 0;

  final List<Widget> _screens = [
    const _DashboardHome(), 
    const PaymentVerificationScreen(),
    const BoostRequestsScreen(),
    const PremiumRequestsScreen(),
    const AllUsersScreen(),
    const AdminTransactionHistoryScreen(), // New Screen
    const ReportedContentScreen(), // Reports Screen
  ];

  @override
  Widget build(BuildContext context) {
    final userAsync = ref.watch(userProvider);
    return userAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (_, __) => _buildUnauthorizedView(context),
      data: (user) {
        if (user == null || !user.isAdmin) {
          return _buildUnauthorizedView(context);
        }
        return _buildDashboardScaffold(context);
      },
    );
  }

  Widget _buildUnauthorizedView(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blueGrey.shade900,
      body: Center(
        child: Container(
          width: 380,
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.gpp_bad_outlined, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              const Text(
                'Access Denied',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Administrator privileges are required to view this dashboard.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => Navigator.pushReplacementNamed(context, '/asif/login'),
                child: const Text('Go to Admin Login'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDashboardScaffold(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5), // Light Grey background for content
      body: Row(
        children: [
          // SIDEBAR
          Container(
            width: 260,
            decoration: BoxDecoration(
              color: const Color(0xFF1E1E2D), // Dark Blue-Grey
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 10, offset: const Offset(4, 0)),
              ],
            ),
            child: Column(
              children: [
                // Logo Area
                Container(
                  height: 80,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: Colors.white10)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: const BoxDecoration(color: Colors.blueAccent, shape: BoxShape.circle),
                        child: const Icon(Icons.hub, color: Colors.white),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'ORBIT ADMIN',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18, letterSpacing: 1.2),
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 20),

                // Navigation Items
                _SidebarItem(
                  icon: Icons.dashboard,
                  label: 'Dashboard',
                  isSelected: _selectedIndex == 0,
                  onTap: () => setState(() => _selectedIndex = 0),
                ),
                _SidebarItem(
                  icon: Icons.verified_user, // Payments
                  label: 'Payments',
                  isSelected: _selectedIndex == 1,
                  onTap: () => setState(() => _selectedIndex = 1),
                ),
                _SidebarItem(
                  icon: Icons.rocket_launch,
                  label: 'Boosts',
                  isSelected: _selectedIndex == 2,
                  onTap: () => setState(() => _selectedIndex = 2),
                ),
                _SidebarItem(
                  icon: Icons.diamond,
                  label: 'Premium',
                  isSelected: _selectedIndex == 3,
                  onTap: () => setState(() => _selectedIndex = 3),
                ),
                _SidebarItem(
                  icon: Icons.people,
                  label: 'Manage Users',
                  isSelected: _selectedIndex == 4,
                  onTap: () => setState(() => _selectedIndex = 4),
                ),
                _SidebarItem(
                  icon: Icons.receipt_long,
                  label: 'Transactions',
                  isSelected: _selectedIndex == 5,
                  onTap: () => setState(() => _selectedIndex = 5),
                ),
                _SidebarItem(
                  icon: Icons.flag,
                  label: 'Reports',
                  isSelected: _selectedIndex == 6,
                  onTap: () => setState(() => _selectedIndex = 6),
                ),

                const Spacer(),
                
                // Logout Button
                Container(
                  margin: const EdgeInsets.all(16),
                  child: _SidebarItem(
                    icon: Icons.logout,
                    label: 'Logout',
                    isSelected: false,
                    isDestructive: true,
                    onTap: () async {
                      await ref.read(authRepositoryProvider).signOut();
                      if (mounted) {
                        Navigator.pushReplacementNamed(context, '/asif/login');
                      }
                    },
                  ),
                ),
              ],
            ),
          ),

          // MAIN CONTENT AREA
          Expanded(
            child: Column(
              children: [
                // Header (Optional, mostly for title or profile)
                Container(
                  height: 60,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                       BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4, offset: const Offset(0, 2)),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _getTitle(_selectedIndex),
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87),
                      ),
                      const CircleAvatar(
                        backgroundColor: Colors.blueAccent,
                         child: Icon(Icons.person, color: Colors.white),
                      ),
                    ],
                  ),
                ),
                
                // Content Body
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: _screens[_selectedIndex],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getTitle(int index) {
    switch (index) {
      case 0: return 'Dashboard Overview';
      case 1: return 'Payment Verification';
      case 2: return 'Boost Requests';
      case 3: return 'Premium Requests';
      case 4: return 'User Management';
      case 5: return 'Transaction History';
      case 6: return 'Reported Content';
      default: return 'Admin Panel';
    }
  }
}

class _SidebarItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final bool isDestructive;

  const _SidebarItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = isDestructive 
        ? Colors.redAccent 
        : (isSelected ? Colors.blueAccent : Colors.white70);
        
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: isSelected ? const Color(0xFF2A2A3C) : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(icon, color: color, size: 22),
                const SizedBox(width: 14),
                Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashboardHome extends StatefulWidget {
  const _DashboardHome();

  @override
  State<_DashboardHome> createState() => _DashboardHomeState();
}

class _DashboardHomeState extends State<_DashboardHome> {
  import_stats.AdminStats? _stats;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    // Ideally use a provider, but simple repo call is fine here
    final stats = await AdminRepository().getDashboardStats();
    if (mounted) {
      setState(() {
        _stats = stats;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final stats = _stats ?? import_stats.AdminStats();

    return Column(
      children: [
        Row(
           children: [
             Expanded(child: _InfoCard(title: 'Total Revenue', value: '৳ ${stats.totalRevenue.toStringAsFixed(0)}', color: Colors.green)),
             const SizedBox(width: 16),
             Expanded(child: _InfoCard(title: 'Pending Orders', value: '${stats.pendingTransactions}', color: Colors.orange)),
             const SizedBox(width: 16),
             Expanded(child: _InfoCard(title: 'Active Users', value: '${stats.totalUsers}', color: Colors.blue)),
             const SizedBox(width: 16),
             Expanded(child: _InfoCard(title: 'New Boosts', value: '${stats.pendingBoosts}', color: Colors.purple)),
           ],
        ),
        const SizedBox(height: 32),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
               Expanded(
                 child: RevenueChart(monthlyRevenue: stats.monthlyRevenue),
               ),
               const SizedBox(width: 24),
               Expanded(
                 child: UserActivityChart(
                   weeklyNewUsers: stats.weeklyNewUsers,
                   weeklyNewPosts: stats.weeklyNewPosts,
                 ),
               ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  final String title;
  final String value;
  final Color color;

  const _InfoCard({required this.title, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
        border: Border(left: BorderSide(color: color, width: 4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(color: Colors.grey[600], fontSize: 14)),
          const SizedBox(height: 8),
          Text(value, style: TextStyle(color: color, fontSize: 24, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
