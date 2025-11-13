import 'package:ecommerce_app/providers/cart_provider.dart';
import 'package:ecommerce_app/screens/payment_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = Provider.of<CartProvider>(context);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.greenAccent,
        elevation: 0,
        title: const Text(
          "Your Cart",
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold, // <-- ADDED THIS
          ),
        ),
      ),
      body: cart.items.isEmpty
          ? const Center(
        child: Text(
          'Your cart is empty.',
          style: TextStyle(color: Color(0xFF010F07)),
        ),
      )
          : SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              const SizedBox(height: 16),
              // List of cart items using OrderedItemCard style
              ...List.generate(
                cart.items.length,
                    (index) {
                  final cartItem = cart.items[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: OrderedItemCard(
                      title: cartItem.name,
                      description: "Size: ${cartItem.size}",
                      numOfItem: cartItem.quantity,
                      price: (cartItem.price * cartItem.quantity),
                      size: cartItem.size,
                      imageUrl: cartItem.imageUrl, // ADD THIS
                      onDelete: () {
                        cart.removeItem(cartItem.id);
                      },
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              // Price breakdown
              PriceRow(text: "Subtotal", price: cart.subtotal),
              const SizedBox(height: 8),
              PriceRow(text: "VAT (12%)", price: cart.vat),
              const SizedBox(height: 8),
              TotalPrice(price: cart.totalPriceWithVat),
              const SizedBox(height: 32),
              PrimaryButton(
                text: "Proceed to Payment (₱${cart.totalPriceWithVat.toStringAsFixed(2)})",
                press: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => PaymentScreen(
                        totalAmount: cart.totalPriceWithVat,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

// Reusable components from OrderDetailsScreen
class PrimaryButton extends StatelessWidget {
  final String text;
  final GestureTapCallback press;

  const PrimaryButton({super.key, required this.text, required this.press});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: const Color(0xFF00BF6D),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: const StadiumBorder(),
        ),
        onPressed: press,
        child: Text(
          text.toUpperCase(),
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

class TotalPrice extends StatelessWidget {
  const TotalPrice({
    super.key,
    required this.price,
  });

  final double price;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text.rich(
          TextSpan(
            text: "Total ",
            style: TextStyle(
                color: Color(0xFF00BF6D), fontWeight: FontWeight.w500),
            children: [
              TextSpan(
                text: "(incl. VAT)",
                style: TextStyle(fontWeight: FontWeight.normal),
              ),
            ],
          ),
        ),
        Text(
          "₱${price.toStringAsFixed(2)}",
          style: const TextStyle(
              color: Color(0xFF00BF6D), fontWeight: FontWeight.w500),
        ),
      ],
    );
  }
}

class PriceRow extends StatelessWidget {
  const PriceRow({
    super.key,
    required this.text,
    required this.price,
  });

  final String text;
  final double price;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          text,
          style: const TextStyle(color: Color(0xFF010F07)),
        ),
        Text(
          "₱${price.toStringAsFixed(2)}",
          style: const TextStyle(color: Color(0xFF010F07)),
        )
      ],
    );
  }
}

class OrderedItemCard extends StatelessWidget {
  const OrderedItemCard({
    super.key,
    required this.numOfItem,
    required this.title,
    required this.description,
    required this.price,
    required this.onDelete,
    required this.size,
    required this.imageUrl, // ADD THIS
  });
  final int numOfItem;
  final String title, description;
  final double price;
  final String size;
  final String imageUrl; // ADD THIS
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product Image
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                image: DecorationImage(
                  image: NetworkImage(imageUrl),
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
                    title,
                    style: Theme.of(context).textTheme.titleMedium!.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),

                  // Size and quantity info
                  Row(
                    children: [
                      // Size badge
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: _getSizeColor(size),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          size,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Quantity badge
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'Qty: $numOfItem',
                          style: TextStyle(
                            color: Colors.grey[700],
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  // Price
                  Text(
                    "₱${price.toStringAsFixed(2)}",
                    style: const TextStyle(
                      color: Color(0xFF00BF6D),
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),

            // Delete button
            Column(
              children: [
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: onDelete,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  iconSize: 20,
                ),
                const SizedBox(height: 8),
              ],
            )
          ],
        ),
        const SizedBox(height: 8),
        const Divider(),
      ],
    );
  }

  // Helper function to get color based on size
  Color _getSizeColor(String size) {
    switch (size.toLowerCase()) {
      case 'small':
        return Colors.blue;
      case 'medium':
        return Colors.green;
      case 'large':
        return Colors.orange;
      case 'extra large':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
}

class NumOfItems extends StatelessWidget {
  const NumOfItems({
    super.key,
    required this.numOfItem,
  });

  final int numOfItem;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 24,
      width: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.all(Radius.circular(4)),
        border: Border.all(
            width: 0.5, color: const Color(0xFF868686).withOpacity(0.3)),
      ),
      child: Text(
        numOfItem.toString(),
        style: Theme.of(context).textTheme.labelLarge!.copyWith(
          color: const Color(0xFF00BF6D),
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}