import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../management/models/transaction_model.dart';
import '../repositories/admin_repository.dart';

class AdminTransactionHistoryScreen extends StatefulWidget {
  const AdminTransactionHistoryScreen({super.key});

  @override
  State<AdminTransactionHistoryScreen> createState() => _AdminTransactionHistoryScreenState();
}

class _AdminTransactionHistoryScreenState extends State<AdminTransactionHistoryScreen> {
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
      final transactions = await _repository.getAllTransactions();
      setState(() {
        _transactions = transactions;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading history: $e')),
        );
      }
    }
  }

  Color _getStatusColor(TransactionStatus status) {
    switch (status) {
      case TransactionStatus.pending:
      case TransactionStatus.payment_verified:
        return Colors.orange;
      case TransactionStatus.completed:
        return Colors.green;
      case TransactionStatus.cancelled:
        return Colors.red;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('All Transactions History'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadTransactions),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _transactions.isEmpty
              ? const Center(child: Text('No transactions found'))
              : ListView.builder(
                  itemCount: _transactions.length,
                  itemBuilder: (context, index) {
                    final trx = _transactions[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: _getStatusColor(trx.status).withOpacity(0.1),
                          child: Icon(
                            trx.isBoost ? Icons.rocket_launch : Icons.star,
                            color: _getStatusColor(trx.status),
                            size: 20,
                          ),
                        ),
                        title: Text(trx.description.isNotEmpty ? trx.description : 'Transaction'),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(DateFormat('MMM d, y • h:mm a').format(trx.createdAt)),
                            Text('User: ${trx.userId}', style: const TextStyle(fontSize: 10, color: Colors.grey)),
                            Text('TrxID: ${trx.trxId}', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                          ],
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '৳${trx.amount}',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            Text(
                              trx.status.name.split('.').last.toUpperCase(),
                              style: TextStyle(
                                fontSize: 10,
                                color: _getStatusColor(trx.status),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
