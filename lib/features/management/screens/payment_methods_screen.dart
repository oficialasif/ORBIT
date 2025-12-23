import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../auth/providers/user_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../repositories/payment_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class PaymentMethodsScreen extends ConsumerStatefulWidget {
  final double? amountToPay;
  final String? purchaseItem;

  const PaymentMethodsScreen({super.key, this.amountToPay, this.purchaseItem});

  @override
  ConsumerState<PaymentMethodsScreen> createState() => _PaymentMethodsScreenState();
}

class _PaymentMethodsScreenState extends ConsumerState<PaymentMethodsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _trxIdController = TextEditingController();
  final _cardNumberController = TextEditingController();
  final _expiryController = TextEditingController(); 
  final _cvvController = TextEditingController();
  bool _isProcessing = false;
  String? _selectedMobileBank = 'bKash'; 
  List<Map<String, String>> _savedCards = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadSavedCards();
  }

  Future<void> _loadSavedCards() async {
    final prefs = await SharedPreferences.getInstance();
    final String? cardsJson = prefs.getString('saved_cards');
    if (cardsJson != null) {
      final List<dynamic> decoded = jsonDecode(cardsJson);
      setState(() {
        _savedCards = decoded.map((e) => Map<String, String>.from(e)).toList();
      });
    }
  }

  Future<void> _saveCards() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('saved_cards', jsonEncode(_savedCards));
  }

  @override
  void dispose() {
    _tabController.dispose();
    _trxIdController.dispose();
    _cardNumberController.dispose();
    _expiryController.dispose();
    _cvvController.dispose();
    super.dispose();
  }

  Future<void> _processPayment(String method, {String? trxId}) async {
    if (trxId != null && trxId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter Transaction ID')));
      return;
    }

    setState(() => _isProcessing = true);
    await Future.delayed(const Duration(seconds: 2)); // Simulate network
    if (!mounted) return;

    final user = ref.read(userProvider).value;
    if (user != null) {
      try {
        final amount = widget.amountToPay ?? 0;
        final desc = widget.purchaseItem ?? 'Top-up';
        
        // Prepare metadata based on purchase type
        Map<String, dynamic> metadata = {};
        if (desc.contains('Credits') || desc.contains('Credit') || desc.contains('Boost')) {
           int creditsToAdd = 0;
           if (amount == 69) creditsToAdd = 10;
           else if (amount == 99) creditsToAdd = 12;
           else creditsToAdd = 50;
           metadata['type'] = 'boost'; // Changed from 'credits' to match Admin Repository
           metadata['credits'] = creditsToAdd; // Changed from 'creditsToAdd' to likely match backend/admin exp
           metadata['creditsToAdd'] = creditsToAdd; // Keep for backward compat if needed temporarily
        } else if (desc.contains('Premium') || desc.contains('Upgrade') || desc.contains('Business') || desc.contains('Pro')) {
           int postLimit = 30; 
           if (amount == 499) postLimit = 80;
           metadata['type'] = 'subscription';
           metadata['planName'] = desc;
           metadata['postLimit'] = postLimit;
        } else {
           metadata['type'] = 'boost';
           metadata['credits'] = 50;
           metadata['creditsToAdd'] = 50;
        }

        final repository = ref.read(paymentRepositoryProvider);
        final transaction = repository.createTransactionModel(
          userId: user.uid,
          amount: amount,
          method: method == 'Mobile' ? (_selectedMobileBank ?? 'Mobile') : method,
          trxId: trxId ?? 'CARD_${DateTime.now().millisecondsSinceEpoch}', // Mock TrxID for Cards
          description: desc,
          metadata: metadata,
        );

        await repository.submitTransactionRequest(transaction);

        if (!mounted) return;
        
        // Show Success Dialog for Manual Verification
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            title: const Text('Payment Submitted'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.check_circle, color: Colors.green, size: 64),
                const SizedBox(height: 16),
                const Text(
                  'Your payment is pending verification.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Admin will verify your transaction ID and approve your request shortly.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
            actions: [
              ElevatedButton(
                onPressed: () {
                   Navigator.pop(context); // Close Dialog
                   Navigator.pop(context, true); // Close Payment Screen
                },
                child: const Text('OK'),
              ),
            ],
          ),
        );
        
        _trxIdController.clear();
      } catch (e) {
         ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
    setState(() => _isProcessing = false);
  }

  void _removeCard(int index) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Card'),
        content: const Text('Are you sure you want to remove this card?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _savedCards.removeAt(index);
              });
              _saveCards();
              Navigator.pop(context); // Close dialog
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Card removed')));
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Remove', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  bool _validateCardNumber(String input) {
    String number = input.replaceAll(' ', '');
    if (number.length < 13 || number.length > 19) return false;
    
    // Simple Luhn Algorithm Check
    int sum = 0;
    bool alternate = false;
    for (int i = number.length - 1; i >= 0; i--) {
      int n = int.parse(number[i]);
      if (alternate) {
        n *= 2;
        if (n > 9) n -= 9;
      }
      sum += n;
      alternate = !alternate;
    }
    return sum % 10 == 0;
  }

  void _addCard() {
     final number = _cardNumberController.text.replaceAll(' ', '');
     final expiry = _expiryController.text;
     final cvv = _cvvController.text;

     if (number.isEmpty || expiry.isEmpty || cvv.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('All fields are required')));
        return;
     }

     if (!_validateCardNumber(number)) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invalid Card Number')));
        return;
     }
     
     if (cvv.length < 3) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invalid CVV')));
        return;
     }

     // Simple type detection
     String type = 'Card';
     if (number.startsWith('4')) type = 'Visa';
     else if (number.startsWith('5')) type = 'MasterCard';
     else if (number.startsWith('3')) type = 'Amex';

     setState(() {
       _savedCards.add({
         'number': '**** **** **** ${number.substring(number.length - 4)}',
         'type': type, 
       });
       _cardNumberController.clear(); _expiryController.clear(); _cvvController.clear();
     });
     _saveCards();
     ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Card added successfully')));
     Navigator.pop(context); 
  }

  void _showAddCardDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Credit/Debit Card'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _cardNumberController,
              decoration: const InputDecoration(labelText: 'Card Number', prefixIcon: Icon(Icons.credit_card)),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: TextField(controller: _expiryController, decoration: const InputDecoration(labelText: 'MM/YY'))),
                const SizedBox(width: 12),
                Expanded(child: TextField(controller: _cvvController, decoration: const InputDecoration(labelText: 'CVV'))),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: _addCard,
             style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
             child: const Text('Add Card', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
  
  void _confirmCardPayment(Map<String, String> card) {
    if (widget.amountToPay == null) return;
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
         title: const Text('Confirm Payment'),
         content: Text('Pay ${widget.amountToPay} TK using ${card['type']} ending in ${card['number']}?'),
         actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context); // Close confirm
                _processPayment('Card');
              },
               child: const Text('Pay Now'),
            ),
         ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isPaymentMode = widget.amountToPay != null;
    final title = isPaymentMode ? 'Pay ${widget.amountToPay} TK' : 'Payment Methods';
    final tab1Label = isPaymentMode ? 'Mobile Banking' : 'Add Credits (Top-up)';
    final tab2Label = isPaymentMode ? 'Saved Cards' : 'Saved Cards';

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(color: Colors.black, fontSize: 18)),
            if (widget.purchaseItem != null)
              Text(widget.purchaseItem!, style: const TextStyle(color: Colors.grey, fontSize: 12)),
          ],
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: Colors.grey,
          indicatorColor: AppColors.primary,
          tabs: [
            Tab(text: tab1Label),
            Tab(text: tab2Label),
          ],
        ),
      ),
      backgroundColor: const Color(0xFFF8F9FA),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Tab 1: Mobile Banking
          SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    children: [
                      const Text('Select Method', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _MethodSelector(
                             name: 'bKash', 
                             color: const Color(0xFFE2136E), 
                             isSelected: _selectedMobileBank == 'bKash',
                             onTap: () => setState(() => _selectedMobileBank = 'bKash'),
                          ),
                          _MethodSelector(
                             name: 'Nagad', 
                             color: const Color(0xFFF6921E), 
                             isSelected: _selectedMobileBank == 'Nagad',
                             onTap: () => setState(() => _selectedMobileBank = 'Nagad'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                // Instructions
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _selectedMobileBank == 'bKash' ? const Color(0xFFFDEDF3) : const Color(0xFFFFF4E5),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _selectedMobileBank == 'bKash' ? const Color(0xFFE2136E) : const Color(0xFFF6921E)),
                  ),
                  child: Column(
                    children: [
                      Row(
                         children: [
                            const Icon(Icons.info_outline, size: 20),
                            const SizedBox(width: 8),
                            Text('Payment for $title', style: const TextStyle(fontWeight: FontWeight.bold)),
                         ],
                      ),
                      const SizedBox(height: 12),
                      const Text('1. Go to your Mobile Banking App.'),
                      const Text('2. Select "Send Money".'),
                      const SizedBox(height: 8),
                      Row(
                         mainAxisAlignment: MainAxisAlignment.center,
                         children: [
                            const Text('3. Number: ', style: TextStyle(fontWeight: FontWeight.bold)),
                            SelectableText(
                               '01737183436', 
                               style: TextStyle(
                                 fontWeight: FontWeight.bold, 
                                 fontSize: 18, 
                                 color: _selectedMobileBank == 'bKash' ? const Color(0xFFE2136E) : const Color(0xFFF6921E)
                               ),
                            ),
                         ],
                      ),
                       const SizedBox(height: 8),
                       Text('4. Amount: ${widget.amountToPay ?? "Any"} TK'),
                       const Text('5. Copy the Transaction ID (TrxID).'),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: _trxIdController,
                  decoration: InputDecoration(
                     labelText: 'Transaction ID (TrxID)',
                     border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                     filled: true,
                     fillColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isProcessing ? null : () => _processPayment('Mobile', trxId: _trxIdController.text.trim()),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _selectedMobileBank == 'bKash' ? const Color(0xFFE2136E) : const Color(0xFFF6921E),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: _isProcessing 
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(isPaymentMode ? 'Verify & Confirm Pay' : 'Verify & Add Credit', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
          
          // Tab 2: Saved Cards
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
               if (isPaymentMode)
                 const Padding(
                   padding: EdgeInsets.only(bottom: 16),
                   child: Text('Tap a card to pay', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                 ),
                 
               ..._savedCards.map((card) => Card(
                 margin: const EdgeInsets.only(bottom: 12),
                 shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                 child: ListTile(
                   leading: const Icon(Icons.credit_card, size: 32, color: AppColors.primary),
                   title: Text(card['type']!),
                   subtitle: Text(card['number']!),
                   trailing: isPaymentMode 
                       ? const Icon(Icons.check_circle_outline) 
                       : IconButton(
                           icon: const Icon(Icons.delete, color: Colors.red),
                           onPressed: () => _removeCard(_savedCards.indexOf(card)),
                         ),
                   onTap: isPaymentMode ? () => _confirmCardPayment(card) : null,
                 ),
               )),
               const SizedBox(height: 24),
               ElevatedButton.icon(
                 onPressed: _showAddCardDialog,
                 icon: const Icon(Icons.add, color: Colors.white),
                 label: const Text('Add New Card', style: TextStyle(color: Colors.white)),
                 style: ElevatedButton.styleFrom(
                   backgroundColor: AppColors.primary,
                   padding: const EdgeInsets.symmetric(vertical: 12),
                   shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                 ),
               ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MethodSelector extends StatelessWidget {
  final String name;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;
  
  const _MethodSelector({required this.name, required this.color, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? color : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: color, width: 2),
        ),
        child: Text(
          name,
          style: TextStyle(
            color: isSelected ? Colors.white : color,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ),
    );
  }
}
