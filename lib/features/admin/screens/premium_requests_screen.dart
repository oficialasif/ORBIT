import 'package:flutter/material.dart';
import 'package:orbit/features/admin/repositories/admin_repository.dart';
import 'package:orbit/features/management/models/transaction_model.dart';
import 'package:intl/intl.dart';

class PremiumRequestsScreen extends StatefulWidget {
  const PremiumRequestsScreen({super.key});

  @override
  State<PremiumRequestsScreen> createState() => _PremiumRequestsScreenState();
}

class _PremiumRequestsScreenState extends State<PremiumRequestsScreen> {
  final AdminRepository _repository = AdminRepository();
  List<TransactionModel> _transactions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTransactions();
  }

  Future<void> _loadTransactions() async {
    setState(() => _isLoading = true);
    try {
      final transactions = await _repository.getVerifiedPremiumTransactions();
      setState(() {
        _transactions = transactions;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading requests: $e')),
        );
      }
    }
  }

  Future<void> _processPremium(TransactionModel transaction) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Grant Premium Status'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Are you sure you want to upgrade this user to Premium/Verified?'),
            if (transaction.metadata?['planName'] != null) ...[
              const SizedBox(height: 12),
              Text('Plan: ${transaction.metadata!['planName']}', style: const TextStyle(fontWeight: FontWeight.bold)),
              if (transaction.metadata?['postLimit'] != null)
                Text('Post Limit: ${transaction.metadata!['postLimit']}'),
            ],
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Upgrade User'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        final planName = transaction.metadata?['planName'] ?? 'Premium Upgrade';
        await _repository.fulfillPremiumTransaction(transaction.id, transaction.userId, planName);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('User upgraded successfully')),
          );
          _loadTransactions();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    return Column(
      children: [
        Row(
           mainAxisAlignment: MainAxisAlignment.end,
           children: [
             TextButton.icon(onPressed: _loadTransactions, icon: const Icon(Icons.refresh, size: 18), label: const Text('Refresh')),
           ],
        ),
        Expanded(
          child: _transactions.isEmpty
              ? const Center(child: Text('No verified upgrade requests pending'))
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 16),
                  itemCount: _transactions.length,
                  itemBuilder: (context, index) {
                    final transaction = _transactions[index];
                    return Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(color: Colors.purple.shade50, shape: BoxShape.circle),
                          child: const Icon(Icons.workspace_premium, color: Colors.purple),
                        ),
                        title: Text('User ID: ${transaction.userId}', style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            Text('TRX: ${transaction.trxId}'),
                            Text('Amount Paid: ৳${transaction.amount}', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                            if (transaction.metadata != null && transaction.metadata!['planName'] != null) ...[
                                const SizedBox(height: 4),
                                Text('Plan: ${transaction.metadata!['planName']}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.purple)),
                            ],
                          ],
                        ),
                        isThreeLine: true,
                        trailing: ElevatedButton(
                          onPressed: () => _processPremium(transaction),
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.purple, foregroundColor: Colors.white),
                          child: const Text('Upgrade'),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
