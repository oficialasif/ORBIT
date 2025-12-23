import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../repositories/report_repository.dart';
import '../models/report_model.dart';

// ... imports
import '../../auth/repositories/auth_repository.dart';
import '../../selling_studio/repositories/product_repository.dart';
import '../../selling_studio/screens/product_detail_screen.dart';
import '../../feed/models/product_post.dart';
import 'package:cached_network_image/cached_network_image.dart';

class ReportedContentScreen extends ConsumerStatefulWidget {
  const ReportedContentScreen({super.key});

  @override
  ConsumerState<ReportedContentScreen> createState() => _ReportedContentScreenState();
}

class _ReportedContentScreenState extends ConsumerState<ReportedContentScreen> {
  @override
  Widget build(BuildContext context) {
    final reportRepo = ref.watch(reportRepositoryProvider);

    return Scaffold(
      backgroundColor: Colors.grey[50], // Lighter background
      body: StreamBuilder<List<ReportModel>>(
        stream: reportRepo.getPendingReports(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
             return Center(child: Text('Error: ${snapshot.error}'));
          }
          final reports = snapshot.data ?? [];
          if (reports.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle_outline, size: 64, color: Colors.green),
                  SizedBox(height: 16),
                  Text('No pending reports!', style: TextStyle(fontSize: 18, color: Colors.grey)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: reports.length,
            itemBuilder: (context, index) {
              return _ReportCard(report: reports[index]);
            },
          );
        },
      ),
    );
  }
}

class _ReportCard extends ConsumerWidget {
  final ReportModel report;
  const _ReportCard({required this.report});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    
    // Futures
    final reporterFuture = ref.watch(authRepositoryProvider).getUserData(report.reporterId);
    final reportedUserFuture = ref.watch(authRepositoryProvider).getUserData(report.reportedUserId);
    final productFuture = ref.watch(productByIdProvider(report.productId));

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: Reason + Time
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.red.shade200)),
                  child: Row(
                    children: [
                      Icon(Icons.flag, size: 14, color: Colors.red[800]),
                      const SizedBox(width: 4),
                      Text(report.reason, style: TextStyle(color: Colors.red[900], fontWeight: FontWeight.bold, fontSize: 12)),
                    ],
                  ),
                ),
                Text(timeago.format(report.timestamp), style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
            const Divider(height: 24),
            
            // Details: Reporter -> Reported
            Row(
              children: [
                const Icon(Icons.info_outline, size: 16, color: Colors.grey),
                const SizedBox(width: 8),
                Expanded(
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text('Report by: ', style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                      productFuture.when( // Using any provider here just to wait, effectively building inline
                         data: (_) => FutureBuilder(
                           future: reporterFuture,
                           builder: (context, s) => Text(s.data?.displayName ?? report.reporterId, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                         ),
                         loading: () => const SizedBox(width: 10, height: 10, child: CircularProgressIndicator(strokeWidth: 1)), 
                         error: (_,__) => const Text('Unknown'),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_forward, size: 12, color: Colors.grey),
                      const SizedBox(width: 8),
                      Text('Reported: ', style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                      productFuture.when(
                         data: (_) => FutureBuilder(
                           future: reportedUserFuture,
                           builder: (context, s) => Text(s.data?.displayName ?? report.reportedUserId, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red, fontSize: 13)),
                         ),
                         loading: () => const SizedBox(width: 10, height: 10, child: CircularProgressIndicator(strokeWidth: 1)),
                         error: (_,__) => const Text('Unknown'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // PRODUCT CARD PREVIEW
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade200),
                borderRadius: BorderRadius.circular(8),
                color: Colors.grey[50],
              ),
              child: productFuture.when(
                data: (product) {
                  if (product == null) {
                    return const Padding(padding: EdgeInsets.all(16), child: Text('Post has been deleted or not found.', style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic)));
                  }
                  return InkWell(
                    onTap: () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => ProductDetailScreen(product: product)));
                    },
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (product.images.isNotEmpty)
                          ClipRRect(
                            borderRadius: const BorderRadius.only(topLeft: Radius.circular(8), bottomLeft: Radius.circular(8)),
                            child: CachedNetworkImage(
                              imageUrl: product.images.first,
                              width: 100,
                              height: 100,
                              fit: BoxFit.cover,
                            ),
                          )
                        else
                           Container(width: 100, height: 100, color: Colors.grey[200], child: const Icon(Icons.image_not_supported)),
                        
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(product.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14), maxLines: 1, overflow: TextOverflow.ellipsis),
                                const SizedBox(height: 4),
                                Text(product.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                                const SizedBox(height: 8),
                                Text('Tap to view full post', style: TextStyle(fontSize: 10, color: Colors.blue[700], fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
                loading: () => const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
                error: (e, s) => Padding(padding: const EdgeInsets.all(16), child: Text('Error loading post: $e')),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // ACTIONS
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () async {
                    await ref.read(reportRepositoryProvider).dismissReport(report.id);
                  }, 
                  child: const Text('Dismiss')
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: () => _showActionDialog(context, report, ref, productFuture.value),
                  icon: const Icon(Icons.gavel, size: 16),
                  label: const Text('Resolve'),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showActionDialog(BuildContext context, ReportModel report, WidgetRef ref, ProductPost? product) {
    // ... Action Dialog Logic (SAME AS BEFORE but passing context/ref)
    final repo = ref.read(reportRepositoryProvider);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Take Action'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
               leading: const Icon(Icons.delete, color: Colors.orange),
               title: const Text('Remove Post'),
               subtitle: const Text('Delete content, keep user.'),
               onTap: () async {
                 Navigator.pop(context);
                 await repo.deletePost(report.productId, report.reportedUserId);
                 await repo.resolveReport(report.id);
               },
            ),
            ListTile(
              leading: const Icon(Icons.warning, color: Colors.amber),
              title: const Text('Warn User'),
              subtitle: const Text('Increment warning count.'),
              onTap: () async {
                 Navigator.pop(context);
                 await repo.warnUser(report.reportedUserId);
                 await repo.resolveReport(report.id);
              },
            ),
            ListTile(
              leading: const Icon(Icons.block, color: Colors.red),
              title: const Text('Ban User'),
              subtitle: const Text('Block access & delete content.'),
              onTap: () async {
                 Navigator.pop(context);
                 await repo.banUser(report.reportedUserId);
                 await repo.deletePost(report.productId, report.reportedUserId);
                 await repo.resolveReport(report.id);
              },
            ),
          ],
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel'))],
      ),
    );
  }
}
