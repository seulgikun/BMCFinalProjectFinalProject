import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ecommerce_app/widgets/product_card.dart';

class AdminSoldOutProductsScreen extends StatefulWidget {
  const AdminSoldOutProductsScreen({super.key});

  @override
  State<AdminSoldOutProductsScreen> createState() => _AdminSoldOutProductsScreenState();
}

class _AdminSoldOutProductsScreenState extends State<AdminSoldOutProductsScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> _toggleProductAvailability(String productId, bool isCurrentlySoldOut) async {
    try {
      await _firestore.collection('products').doc(productId).update({
        'isSoldOut': !isCurrentlySoldOut,
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isCurrentlySoldOut ?
          'Product marked as available!' :
          'Product marked as sold out!'
          ),
          backgroundColor: isCurrentlySoldOut ? Colors.green : Colors.orange,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error updating product: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Manage Product Availability',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        backgroundColor: Colors.greenAccent,
        foregroundColor: Colors.black,
        elevation: 2,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestore.collection('products').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF00BF6D)),
              ),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Error: ${snapshot.error}',
                style: TextStyle(color: Colors.grey[700]),
              ),
            );
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text(
                'No products found.',
                style: TextStyle(color: Colors.grey, fontSize: 16),
              ),
            );
          }

          final products = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.all(16.0),
            itemCount: products.length,
            itemBuilder: (context, index) {
              final productDoc = products[index];
              final productData = productDoc.data() as Map<String, dynamic>;
              final isSoldOut = (productData['isSoldOut'] ?? false) as bool;

              return Card(
                elevation: 2,
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Row(
                    children: [
                      // Product Image
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          image: DecorationImage(
                            image: NetworkImage(productData['imageUrl'] ?? ''),
                            fit: BoxFit.cover,
                          ),
                          color: Colors.grey[200],
                        ),
                      ),

                      const SizedBox(width: 12),

                      // Product Info
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              productData['name'] ?? 'No Name',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '₱${(productData['price'] ?? 0).toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF00BF6D),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${productData['gender']} • ${productData['clothingType']}',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Toggle Button
                      Container(
                        decoration: BoxDecoration(
                          color: isSoldOut ? Colors.red : Colors.green,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: IconButton(
                          icon: Icon(
                            isSoldOut ? Icons.visibility_off : Icons.visibility,
                            color: Colors.white,
                          ),
                          onPressed: () {
                            _toggleProductAvailability(productDoc.id, isSoldOut);
                          },
                          tooltip: isSoldOut ? 'Mark as Available' : 'Mark as Sold Out',
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}