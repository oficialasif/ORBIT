import 'package:flutter/material.dart';
import 'package:orbit/features/admin/repositories/admin_repository.dart';
import 'package:orbit/features/management/models/transaction_model.dart';
import 'package:intl/intl.dart';

class BoostRequestsScreen extends StatefulWidget {
  const BoostRequestsScreen({super.key});

  @override
  State<BoostRequestsScreen> createState() => _BoostRequestsScreenState();
}

class _BoostRequestsScreenState extends State<BoostRequestsScreen> {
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
      final transactions = await _repository.getVerifiedBoostTransactions();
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

  Future<void> _processBoost(TransactionModel transaction) async {
    // Default to metadata credits, or calculate, or ask admin.
    // For now, let's show a dialog to confirm the amount.
    // Check for 'credits' or fallback to 'creditsToAdd'
    int creditsToGive = transaction.metadata?['credits'] ?? transaction.metadata?['creditsToAdd'] ?? 0;
    
    // Auto-detect based on amount if metadata fails
    if (creditsToGive == 0) {
        if (transaction.amount == 69) creditsToGive = 10;
        else if (transaction.amount == 99) creditsToGive = 12;
        else creditsToGive = 10; // Default fallback
    }

    final controller = TextEditingController(text: creditsToGive.toString());

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Fulfill Boost Request'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Enter amount of Boost Tokens to grant:'),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Tokens'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Grant & Complete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final amount = int.tryParse(controller.text) ?? 0;
      try {
        await _repository.fulfillBoostTransaction(transaction.id, transaction.userId, amount);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Granted $amount tokens to user')),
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
              ? const Center(child: Text('No verified boost requests pending'))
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
                          decoration: BoxDecoration(color: Colors.orange.shade50, shape: BoxShape.circle),
                          child: const Icon(Icons.rocket_launch, color: Colors.orange),
                        ),
                        title: Text('User ID: ${transaction.userId}', style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            Text('TRX: ${transaction.trxId}'),
                            Text('Amount Paid: ৳${transaction.amount}', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                          ],
                        ),
                        isThreeLine: true,
                        trailing: ElevatedButton(
                          onPressed: () => _processBoost(transaction),
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, foregroundColor: Colors.white),
                          child: const Text('Fulfill'),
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
