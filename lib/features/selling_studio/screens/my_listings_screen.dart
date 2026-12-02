import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../auth/providers/user_provider.dart';
import '../../feed/models/product_post.dart';
import '../../feed/widgets/product_post_card.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

class MyListingsScreen extends ConsumerWidget {
  const MyListingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(userProvider);
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: Text(l10n.myPosts, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      ),
      body: userAsync.when(
        data: (user) {
          if (user == null) return const Center(child: Text("Please login to view posts"));

          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('products')
                .where('userId', isEqualTo: user.uid)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                 return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return AppErrorView(error: snapshot.error!);
              }
              
              final docs = snapshot.data?.docs ?? [];
              // Client-side sort to avoid composite index requirement
              docs.sort((a, b) {
                final aData = a.data() as Map<String, dynamic>;
                final bData = b.data() as Map<String, dynamic>;
                final aTime = (aData['createdAt'] as Timestamp?)?.toDate() ?? DateTime(0);
                final bTime = (bData['createdAt'] as Timestamp?)?.toDate() ?? DateTime(0);
                return bTime.compareTo(aTime); // Descending
              });

              if (docs.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                       const Icon(Icons.inventory_2_outlined, size: 64, color: Colors.grey),
                       const SizedBox(height: 16),
                       Text('No posts yet', style: TextStyle(color: Colors.grey[600], fontSize: 16)),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final product = ProductPost.fromMap(docs[index].data() as Map<String, dynamic>);
                  return ProductPostCard(post: product);
                },
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => AppErrorView(error: err),
      ),
    );
  }
}
