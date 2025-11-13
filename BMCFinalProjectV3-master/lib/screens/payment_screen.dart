import 'package:ecommerce_app/providers/cart_provider.dart';
import 'package:ecommerce_app/screens/order_success_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

enum PaymentMethod { card, gcash, bank }

class PaymentScreen extends StatefulWidget {
  final double totalAmount;
  final Map<String, dynamic>? productDetails;
  final bool isDirectPurchase;

  const PaymentScreen({
    super.key,
    required this.totalAmount,
    this.productDetails,
    this.isDirectPurchase = false,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  PaymentMethod _selectedMethod = PaymentMethod.card;
  bool _isLoading = false;

  // VAT calculation constants
  static const double vatRate = 0.12; // 12% VAT

  // Calculate subtotal (price without VAT)
  double get _subtotal {
    if (widget.isDirectPurchase && widget.productDetails != null) {
      // For Buy Now: quantity * price
      return widget.productDetails!['price'] * widget.productDetails!['quantity'];
    } else {
      // For cart purchase: use the provided total amount (which should be subtotal)
      return widget.totalAmount;
    }
  }

  // Calculate VAT amount
  double get _vatAmount {
    return _subtotal * vatRate;
  }

  // Calculate total amount with VAT
  double get _totalWithVat {
    return _subtotal + _vatAmount;
  }

  // NEW: Safe method to get item count text
  String _getItemCountText() {
    if (widget.productDetails != null) {
      final quantity = widget.productDetails!['quantity'] ?? 1;
      return '$quantity item${quantity > 1 ? 's' : ''}';
    } else {
      final cartProvider = Provider.of<CartProvider>(context, listen: false);
      final itemCount = cartProvider.items.fold(0, (sum, item) => sum + item.quantity);
      return '$itemCount item${itemCount > 1 ? 's' : ''}';
    }
  }

  // NEW: Safe method to get total item count
  int get _totalItemCount {
    if (widget.productDetails != null) {
      return widget.productDetails!['quantity'] ?? 1;
    } else {
      final cartProvider = Provider.of<CartProvider>(context, listen: false);
      return cartProvider.items.fold(0, (sum, item) => sum + item.quantity);
    }
  }

  Future<void> _processPayment() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Simulate payment processing
      await Future.delayed(const Duration(seconds: 3));

      final cartProvider = Provider.of<CartProvider>(context, listen: false);
      final user = FirebaseAuth.instance.currentUser;

      // Check if user is logged in
      if (user == null) {
        throw Exception('User is not logged in. Please log in to continue.');
      }

      if (widget.productDetails != null) {
        // Handle Buy Now (direct purchase)
        await _processDirectPurchase(user.uid);
      } else {
        // Handle cart purchase (original logic)
        if (cartProvider.items.isEmpty) {
          throw Exception('Cart is empty. Please add items to cart.');
        }
        await cartProvider.placeOrder();
        await cartProvider.clearCart();
      }

      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const OrderSuccessScreen()),
              (route) => false,
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to place order: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // Process direct purchase for Buy Now
  Future<void> _processDirectPurchase(String userId) async {
    final productDetails = widget.productDetails!;

    try {
      // Create order directly in Firestore with VAT calculation
      await FirebaseFirestore.instance.collection('orders').add({
        'userId': userId,
        'items': [{
          'productId': productDetails['productId'],
          'name': productDetails['name'],
          'price': productDetails['price'],
          'quantity': productDetails['quantity'],
          'size': productDetails['size'],
          'imageUrl': productDetails['imageUrl'],
        }],
        'subtotal': _subtotal,
        'vat': _vatAmount,
        'totalPrice': _totalWithVat,
        'itemCount': _totalItemCount,
        'status': 'Pending',
        'paymentMethod': _selectedMethod.toString().split('.').last,
        'isDirectPurchase': true,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to create order: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Confirm Payment'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Show purchase type for Buy Now
            if (widget.productDetails != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.greenAccent),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.flash_on, color: Colors.black),
                    const SizedBox(width: 8),
                    Text(
                      'Direct Purchase - Buy Now',
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Product details for Buy Now
            if (widget.productDetails != null) ...[
              _buildProductDetails(),
              const SizedBox(height: 16),
            ],

            // Price breakdown with VAT
            _buildPriceBreakdown(),
            const SizedBox(height: 24),
            const Divider(),

            // Payment method selection
            Text(
              'Select Payment Method:',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),

            // RadioListTile for Card
            RadioListTile<PaymentMethod>(
              title: const Text('Credit/Debit Card'),
              secondary: const Icon(Icons.credit_card),
              value: PaymentMethod.card,
              groupValue: _selectedMethod,
              onChanged: (PaymentMethod? value) {
                setState(() {
                  _selectedMethod = value!;
                });
              },
            ),

            // RadioListTile for GCash
            RadioListTile<PaymentMethod>(
              title: const Text('GCash'),
              secondary: const Icon(Icons.phone_android),
              value: PaymentMethod.gcash,
              groupValue: _selectedMethod,
              onChanged: (PaymentMethod? value) {
                setState(() {
                  _selectedMethod = value!;
                });
              },
            ),

            // RadioListTile for Bank Transfer
            RadioListTile<PaymentMethod>(
              title: const Text('Bank Transfer'),
              secondary: const Icon(Icons.account_balance),
              value: PaymentMethod.bank,
              groupValue: _selectedMethod,
              onChanged: (PaymentMethod? value) {
                setState(() {
                  _selectedMethod = value!;
                });
              },
            ),

            const SizedBox(height: 32),

            // The "Pay Now" button
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              onPressed: _isLoading ? null : _processPayment,
              child: _isLoading
                  ? const CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              )
                  : Text('Pay Now (₱${_totalWithVat.toStringAsFixed(2)})'),
            ),
          ],
        ),
      ),
    );
  }

  // Widget to show product details for Buy Now
  Widget _buildProductDetails() {
    final product = widget.productDetails!;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Order Summary:',
            style: Theme.of(context).textTheme.titleMedium!.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              // Product image
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  image: DecorationImage(
                    image: NetworkImage(product['imageUrl']),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product['name'],
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Size: ${product['size']} • Qty: ${product['quantity']}',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '₱${(product['price'] * product['quantity']).toStringAsFixed(2)}',
                      style: TextStyle(
                        color: Colors.deepPurple,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Widget to show price breakdown with VAT
  Widget _buildPriceBreakdown() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Price Breakdown:',
            style: Theme.of(context).textTheme.titleMedium!.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),

          // Subtotal - FIXED: Added () to call the function
          _buildPriceRow(
            'Subtotal (${_getItemCountText()})', // ✅ FIXED: Added ()
            _subtotal,
          ),
          const SizedBox(height: 8),

          // VAT
          _buildPriceRow(
            'VAT (${(vatRate * 100).toStringAsFixed(0)}%)',
            _vatAmount,
            isVat: true,
          ),
          const SizedBox(height: 12),

          const Divider(),
          const SizedBox(height: 8),

          // Total
          _buildPriceRow(
            'Total Amount:',
            _totalWithVat,
            isTotal: true,
          ),
        ],
      ),
    );
  }

  // Helper widget for price rows
  Widget _buildPriceRow(String label, double amount, {bool isVat = false, bool isTotal = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isTotal ? 16 : 14,
            fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
            color: isTotal ? Colors.deepPurple : Colors.black87,
          ),
        ),
        Text(
          '₱${amount.toStringAsFixed(2)}',
          style: TextStyle(
            fontSize: isTotal ? 18 : 14,
            fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
            color: isTotal ? Colors.deepPurple : (isVat ? Colors.red : Colors.black87),
          ),
        ),
      ],
    );
  }
}