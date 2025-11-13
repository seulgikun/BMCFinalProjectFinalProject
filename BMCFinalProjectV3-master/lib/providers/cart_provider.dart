import 'package:flutter/foundation.dart';
import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class CartItem {
  final String id;
  final String name;
  final double price;
  final int quantity;
  final String size;
  final String productId;
  final String imageUrl;

  CartItem({
    required this.id,
    required this.productId,
    required this.name,
    required this.price,
    this.quantity = 1,
    required this.size,
    required this.imageUrl,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'productId': productId,
      'name': name,
      'price': price,
      'quantity': quantity,
      'size': size,
      'imageUrl': imageUrl,
    };
  }

  factory CartItem.fromJson(Map<String, dynamic> json) {
    return CartItem(
      id: json['id'],
      productId: json['productId'] ?? json['id'],
      name: json['name'],
      price: (json['price'] is int) ? (json['price'] as int).toDouble() : json['price'],
      quantity: json['quantity'],
      size: json['size'] ?? 'Medium',
      imageUrl: json['imageUrl'] ?? '', // FIXED: Added default value
    );
  }
}

class CartProvider with ChangeNotifier {
  List<CartItem> _items = [];
  String? _userId;
  StreamSubscription? _authSubscription;

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<CartItem> get items => _items;

  double get subtotal {
    double total = 0.0;
    for (var item in _items) {
      total += (item.price * item.quantity);
    }
    return total;
  }

  double get vat {
    return subtotal * 0.12;
  }

  double get totalPriceWithVat {
    return subtotal + vat;
  }

  int get itemCount {
    return _items.fold(0, (total, item) => total + item.quantity);
  }

  // ADD THIS: Getter for userId to use in PaymentScreen
  String? get userId => _userId;

  CartProvider() {
    print('CartProvider created.');
    initializeAuthListener();
  }

  void initializeAuthListener() {
    print('CartProvider auth listener initialized');
    _authSubscription = _auth.authStateChanges().listen((User? user) {
      if (user == null) {
        print('User logged out, clearing cart.');
        _userId = null;
        _items = [];
      } else {
        print('User logged in: ${user.uid}. Fetching cart...');
        _userId = user.uid;
        _fetchCart();
      }
      notifyListeners();
    });
  }

  Future<void> _fetchCart() async {
    if (_userId == null) return;

    try {
      final doc = await _firestore.collection('userCarts').doc(_userId).get();

      if (doc.exists && doc.data()!['cartItems'] != null) {
        final List<dynamic> cartData = doc.data()!['cartItems'];

        _items = cartData.map((item) {
          try {
            return CartItem.fromJson(item);
          } catch (e) {
            print('Error parsing cart item: $e');
            // Return a default item with imageUrl
            return CartItem(
              id: item['id'] ?? 'unknown',
              productId: item['productId'] ?? item['id'] ?? 'unknown',
              name: item['name'] ?? 'Unknown Product',
              price: (item['price'] is int) ? (item['price'] as int).toDouble() : (item['price'] ?? 0.0),
              quantity: item['quantity'] ?? 1,
              size: item['size'] ?? 'Medium',
              imageUrl: item['imageUrl'] ?? '', // FIXED: Added imageUrl
            );
          }
        }).toList();

        print('Cart fetched successfully: ${_items.length} items');
      } else {
        _items = [];
      }
    } catch (e) {
      print('Error fetching cart: $e');
      _items = [];
    }
    notifyListeners();
  }

  Future<void> _saveCart() async {
    if (_userId == null) return;

    try {
      final List<Map<String, dynamic>> cartData =
      _items.map((item) => item.toJson()).toList();

      await _firestore.collection('userCarts').doc(_userId).set({
        'cartItems': cartData,
        'lastUpdated': FieldValue.serverTimestamp(),
      });
      print('Cart saved to Firestore');
    } catch (e) {
      print('Error saving cart: $e');
    }
  }

  void addItem(String productId, String name, double price, int quantity, {String size = 'Medium', String imageUrl = ''}) {
    // Generate a unique ID for the cart item (productId + size)
    final String cartItemId = '${productId}_$size';

    // Check if the item with same productId AND size is already in the cart
    var index = _items.indexWhere((item) => item.id == cartItemId);

    if (index != -1) {
      // If item exists, update the quantity
      _items[index] = CartItem(
        id: cartItemId,
        productId: productId,
        name: name,
        price: price,
        quantity: _items[index].quantity + quantity,
        size: size,
        imageUrl: imageUrl,
      );
    } else {
      // If item doesn't exist, add new item
      _items.add(CartItem(
        id: cartItemId,
        productId: productId,
        name: name,
        price: price,
        quantity: quantity,
        size: size,
        imageUrl: imageUrl,
      ));
    }

    _saveCart();
    notifyListeners();
  }

  void removeItem(String id) {
    _items.removeWhere((item) => item.id == id);
    _saveCart();
    notifyListeners();
  }

  // FIXED: Update quantity method now includes imageUrl
  void updateQuantity(String id, int newQuantity) {
    if (newQuantity <= 0) {
      removeItem(id);
      return;
    }

    var index = _items.indexWhere((item) => item.id == id);
    if (index != -1) {
      _items[index] = CartItem(
        id: _items[index].id,
        productId: _items[index].productId,
        name: _items[index].name,
        price: _items[index].price,
        quantity: newQuantity,
        size: _items[index].size,
        imageUrl: _items[index].imageUrl, // FIXED: Added imageUrl
      );
      _saveCart();
      notifyListeners();
    }
  }

  // Check if a product with specific size is in cart
  bool isProductInCart(String productId, String size) {
    final String cartItemId = '${productId}_$size';
    return _items.any((item) => item.id == cartItemId);
  }

  // Get quantity of a specific product with size in cart
  int getProductQuantity(String productId, String size) {
    final String cartItemId = '${productId}_$size';
    var item = _items.firstWhere(
          (item) => item.id == cartItemId,
      orElse: () => CartItem(
        id: '',
        productId: '',
        name: '',
        price: 0,
        quantity: 0,
        size: '',
        imageUrl: '', // FIXED: Added imageUrl
      ),
    );
    return item.quantity;
  }

  Future<void> placeOrder() async {
    if (_userId == null || _items.isEmpty) {
      throw Exception('Cart is empty or user is not logged in.');
    }

    try {
      final List<Map<String, dynamic>> cartData =
      _items.map((item) => item.toJson()).toList();

      final double sub = subtotal;
      final double v = vat;
      final double total = totalPriceWithVat;
      final int count = itemCount;

      await _firestore.collection('orders').add({
        'userId': _userId,
        'items': cartData,
        'subtotal': sub,
        'vat': v,
        'totalPrice': total,
        'itemCount': count,
        'status': 'Pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

    } catch (e) {
      print('Error placing order: $e');
      throw e;
    }
  }

  Future<void> clearCart() async {
    _items = [];

    if (_userId != null) {
      try {
        await _firestore.collection('userCarts').doc(_userId).set({
          'cartItems': [],
          'lastUpdated': FieldValue.serverTimestamp(),
        });
        print('Firestore cart cleared.');
      } catch (e) {
        print('Error clearing Firestore cart: $e');
      }
    }

    notifyListeners();
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}