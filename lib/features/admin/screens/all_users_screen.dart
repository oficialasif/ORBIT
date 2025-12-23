import 'package:flutter/material.dart';
import 'package:orbit/core/models/user_model.dart';
import 'package:orbit/features/admin/repositories/admin_repository.dart';
import 'package:intl/intl.dart';

class AllUsersScreen extends StatefulWidget {
  const AllUsersScreen({super.key});

  @override
  State<AllUsersScreen> createState() => _AllUsersScreenState();
}

class _AllUsersScreenState extends State<AllUsersScreen> with SingleTickerProviderStateMixin {
  final AdminRepository _repository = AdminRepository();
  List<UserModel> _allUsers = [];
  List<UserModel> _filteredUsers = [];
  bool _isLoading = true;
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(_filterUsers);
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    setState(() => _isLoading = true);
    try {
      final users = await _repository.getAllUsers();
      setState(() {
        _allUsers = users;
        _filterUsers();
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  void _filterUsers() {
    List<UserModel> temp = _allUsers;
    
    // 1. Text Search
    if (_searchController.text.isNotEmpty) {
      final query = _searchController.text.toLowerCase();
      temp = temp.where((u) => 
        (u.displayName?.toLowerCase() ?? '').contains(query) ||
        (u.email?.toLowerCase() ?? '').contains(query)
      ).toList();
    }

    // 2. Tab Filter
    switch (_tabController.index) {
      case 0: // All
        break;
      case 1: // Premium/Verified
        temp = temp.where((u) => u.isVerified).toList();
        break;
      case 2: // Sellers (Pro?)
        temp = temp.where((u) => u.isSeller).toList();
        break;
      case 3: // Free/Standard
        temp = temp.where((u) => !u.isVerified && !u.isSeller).toList();
        break;
    }

    setState(() {
      _filteredUsers = temp;
    });
  }

  Future<void> _toggleVerification(UserModel user) async {
    final newValue = !user.isVerified;
    await _repository.updateUserVerification(user.uid, newValue);
    // Optimistic update or reload
    _loadUsers();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(newValue ? 'Blue badge added' : 'Blue badge removed')),
      );
    }
  }

  Future<void> _deleteUser(UserModel user) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete User'),
        content: Text('Are you sure you want to delete ${user.displayName}? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _repository.deleteUser(user.uid);
      _loadUsers();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Top Bar
        Container(
          padding: const EdgeInsets.all(16),
          color: Colors.white,
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onChanged: (_) => _filterUsers(),
                      decoration: InputDecoration(
                        hintText: 'Search by name or email...',
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  IconButton(onPressed: _loadUsers, icon: const Icon(Icons.refresh)),
                ],
              ),
              const SizedBox(height: 16),
              TabBar(
                controller: _tabController,
                labelColor: Colors.blue,
                unselectedLabelColor: Colors.grey,
                indicatorColor: Colors.blue,
                tabs: const [
                  Tab(text: 'All Users'),
                  Tab(text: 'Verified / Premium'),
                  Tab(text: 'Sellers / Pro'),
                  Tab(text: 'Free / Standard'),
                ],
              ),
            ],
          ),
        ),
        
        // List
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _filteredUsers.isEmpty
                  ? const Center(child: Text('No users found'))
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _filteredUsers.length,
                      itemBuilder: (context, index) {
                        final user = _filteredUsers[index];
                        return _UserCard(
                          user: user,
                          onVerify: () => _toggleVerification(user),
                          onDelete: () => _deleteUser(user),
                        );
                      },
                    ),
        ),
      ],
    );
  }
}

class _UserCard extends StatelessWidget {
  final UserModel user;
  final VoidCallback onVerify;
  final VoidCallback onDelete;

  const _UserCard({
    required this.user, 
    required this.onVerify, 
    required this.onDelete
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Stack(
          children: [
            CircleAvatar(
              backgroundImage: NetworkImage(user.photoUrl ?? 'https://i.pravatar.cc/150'),
              backgroundColor: Colors.grey.shade200,
            ),
            if (user.isVerified)
              Positioned(
                right: 0, bottom: 0,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(color: Colors.blue, shape: BoxShape.circle),
                  child: const Icon(Icons.check, size: 10, color: Colors.white),
                ),
              ),
          ],
        ),
        title: Row(
          children: [
            Text(user.displayName ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.bold)),
            if (user.isVerified) ...[
              const SizedBox(width: 4),
              const Icon(Icons.verified, size: 16, color: Colors.blue),
            ]
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(user.email ?? user.phoneNumber ?? 'No contact info'),
            const SizedBox(height: 4),
            Row(
              children: [
                _Badge(label: user.isSeller ? 'Seller' : 'Buyer', color: user.isSeller ? Colors.orange : Colors.grey),
                const SizedBox(width: 8),
                Text('Posts: ${user.stats.posts} • Sold: ${user.stats.sold}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
          ],
        ),
        isThreeLine: true,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: user.isVerified ? 'Remove Blue Badge' : 'Give Blue Badge',
              icon: Icon(Icons.verified_outlined, color: user.isVerified ? Colors.blue : Colors.grey),
              onPressed: onVerify,
            ),
            IconButton(
              tooltip: 'Delete User',
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: onDelete,
            ),
            // TODO: Add "View Posts" button if strict requirement, strictly requested "remove post", 
            // usually implies removing a specific post, but maybe "Manage Posts" is better.
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color color;
  const _Badge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color)),
    );
  }
}
