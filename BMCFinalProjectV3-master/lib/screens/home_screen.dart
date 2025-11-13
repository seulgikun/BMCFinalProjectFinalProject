import 'package:ecommerce_app/screens/notifications_screen.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:ecommerce_app/screens/admin_panel_screen.dart';
import 'package:ecommerce_app/screens/product_detail_screen.dart';
import '../widgets/product_card.dart';
import 'package:ecommerce_app/screens/order_history_screen.dart';
import 'package:ecommerce_app/screens/profile_screen.dart';
import 'package:ecommerce_app/widgets/notification_icon.dart';
import 'package:ecommerce_app/providers/cart_provider.dart';
import 'package:ecommerce_app/screens/cart_screen.dart';
import 'package:provider/provider.dart';
import 'package:ecommerce_app/screens/chat_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  String _userRole = 'user'; // default role
  bool _isLoadingRole = true;

  // 2. Get the current user
  final User? _currentUser = FirebaseAuth.instance.currentUser;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Search functionality variables
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  String _searchQuery = '';
  bool _isSearching = false;

  // UPDATED: Category filter variables
  String _selectedGender = 'All'; // 'All', 'Men', 'Women'
  String _selectedClothingType = 'All'; // 'All', 'Shorts', 'Longsleeve', etc.

  final List<String> _genderCategories = ['All', 'Men', 'Women'];
  final List<String> _clothingTypeCategories = [
    'All',
    'Shorts',
    'Longsleeve',
    'Tshirt',
    'Dress',
    'Jacket',
    'Pants' // ADDED: Pants category
  ];

  @override
  void initState() {
    super.initState();
    print('🏠 HomeScreen initState called');
    print('👤 Current user: $_currentUser');
    print('🔑 User UID: ${_currentUser?.uid}');
    _fetchUserRole();
  }

  @override
  void dispose() {
    print('🗑️ HomeScreen dispose called');
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  Future<void> _fetchUserRole() async {
    print('🔍 Starting _fetchUserRole...');
    final user = _auth.currentUser;

    if (user == null) {
      print('❌ No user found, setting role to default');
      setState(() => _isLoadingRole = false);
      return;
    }

    try {
      print('📡 Fetching user role from Firestore...');
      print('📝 User UID: ${user.uid}');

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      print('📄 Document exists: ${doc.exists}');
      print('📄 Document data: ${doc.data()}');

      if (doc.exists && doc.data() != null) {
        final role = doc.data()!['role'] ?? 'user';
        print('✅ User role found: $role');
        setState(() {
          _userRole = role;
          _isLoadingRole = false;
        });
      } else {
        print('⚠️ No user document, using default role');
        setState(() {
          _userRole = 'user';
          _isLoadingRole = false;
        });
      }
    } catch (e) {
      print("❌ Error fetching user role: $e");
      print('🔄 Setting default role due to error');
      setState(() => _isLoadingRole = false);
    }

    print('🎯 Role loading complete. Role: $_userRole, Loading: $_isLoadingRole');
  }

  void _logout() async {
    print('🚪 Logout initiated');
    await _auth.signOut();
  }

  void _startSearch() {
    print('🔍 Starting search mode');
    setState(() {
      _isSearching = true;
    });
    _searchFocusNode.requestFocus();
  }

  void _stopSearch() {
    print('❌ Stopping search mode');
    setState(() {
      _isSearching = false;
      _searchQuery = '';
      _searchController.clear();
    });
    _searchFocusNode.unfocus();
  }

  void _onSearchChanged(String query) {
    print('📝 Search query changed: "$query"');
    setState(() {
      _searchQuery = query.trim();
    });
  }

  // UPDATED: Category selection functions
  void _selectGender(String? gender) {
    if (gender != null) {
      print('🎯 Gender selected: $gender');
      setState(() {
        _selectedGender = gender;
      });
    }
  }

  void _selectClothingType(String? clothingType) {
    if (clothingType != null) {
      print('🎯 Clothing type selected: $clothingType');
      setState(() {
        _selectedClothingType = clothingType;
      });
    }
  }

  Widget _buildAppBarTitle() {
    print('🎨 Building app bar title, isSearching: $_isSearching');

    if (_isSearching) {
      return TextField(
        controller: _searchController,
        focusNode: _searchFocusNode,
        decoration: InputDecoration(
          hintText: 'Search products...',
          hintStyle: TextStyle(color: Colors.black),
          border: InputBorder.none,
          contentPadding: EdgeInsets.zero,
        ),
        style: const TextStyle(color: Colors.black, fontSize: 16),
        autofocus: true,
        onChanged: _onSearchChanged,
        onSubmitted: (_) {
          print('🔍 Search submitted: ${_searchController.text}');
        },
      );
    } else {
      print('🖼️ Showing logo in app bar');
      return Image.asset(
        'assets/images/playstore.png',
        height: 40,
      );
    }
  }

  // UPDATED: Build category dropdown buttons with fixed overflow
  Widget _buildCategoryFilters() {
    print('🎯 Building category filters, gender: $_selectedGender, clothing type: $_selectedClothingType');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        children: [
          // Gender Dropdown - Full width
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Gender:',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedGender,
                    icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF00BF6D)),
                    iconSize: 24,
                    isExpanded: true,
                    style: const TextStyle(
                      color: Colors.black,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                    borderRadius: BorderRadius.circular(8),
                    dropdownColor: Colors.white,
                    onChanged: _selectGender,
                    items: _genderCategories.map<DropdownMenuItem<String>>((String value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                            value,
                            style: TextStyle(
                              color: value == _selectedGender ? const Color(0xFF00BF6D) : Colors.black,
                              fontWeight: value == _selectedGender ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Clothing Type Dropdown - Full width
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Clothing Type:',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedClothingType,
                    icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF00BF6D)),
                    iconSize: 24,
                    isExpanded: true,
                    style: const TextStyle(
                      color: Colors.black,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                    borderRadius: BorderRadius.circular(8),
                    dropdownColor: Colors.white,
                    onChanged: _selectClothingType,
                    items: _clothingTypeCategories.map<DropdownMenuItem<String>>((String value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                            value,
                            style: TextStyle(
                              color: value == _selectedClothingType ? const Color(0xFF00BF6D) : Colors.black,
                              fontWeight: value == _selectedClothingType ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _buildAppBarActions() {
    print(' Building app bar actions, isSearching: $_isSearching, userRole: $_userRole');

    if (_isSearching) {
      return [
        IconButton(
          icon: Icon(Icons.close, color: Colors.black),
          onPressed: _stopSearch,
        ),
      ];
    } else {
      List<Widget> actions = [];

      // Search button
      actions.add(
        IconButton(
          icon: Icon(Icons.search, color: Colors.black),
          tooltip: 'Search',
          onPressed: _startSearch,
        ),
      );

      // Admin button (only visible for admins)
      if (_userRole == 'admin') {
        print('👑 Adding admin button to app bar');
        actions.add(
          IconButton(
            icon: Icon(Icons.admin_panel_settings, color: Colors.black),
            onPressed: () {
              print('🛠️ Navigating to Admin Panel');
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AdminPanelScreen()),
              );
            },
          ),
        );
      }

      // Orders button
      actions.add(
        IconButton(
          icon: Icon(Icons.receipt_long, color: Colors.black),
          tooltip: 'My Orders',
          onPressed: () {
            print('📦 Navigating to Order History');
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const OrderHistoryScreen(),
              ),
            );
          },
        ),
      );

      // Cart (only visible for regular users)
      if (_userRole == 'user') {
        print('🛒 Adding cart button to app bar');
        actions.add(
          Consumer<CartProvider>(
            builder: (context, cart, child) {
              // FIX: Safely handle itemCount to prevent null errors
              final itemCount = cart.itemCount ?? 0;
              print('🛒 Cart item count: $itemCount');

              return Badge(
                label: Text(itemCount.toString()),
                isLabelVisible: itemCount > 0,
                child: IconButton(
                  icon: Icon(Icons.shopping_cart, color: Colors.black),
                  onPressed: () {
                    print('🛒 Navigating to Cart Screen');
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (context) => const CartScreen()),
                    );
                  },
                ),
              );
            },
          ),
        );
      }

      // Notification Icon
      actions.add(
        IconButton(
          icon: const NotificationIcon(),
          onPressed: () {
            print('🔔 Navigating to Notifications');
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const NotificationsScreen(),
              ),
            );
          },
        ),
      );

      // Profile Icon
      actions.add(
        IconButton(
          icon: Icon(Icons.person_outline, color: Colors.black),
          tooltip: 'Profile',
          onPressed: () {
            print('👤 Navigating to Profile');
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const ProfileScreen(),
              ),
            );
          },
        ),
      );

      print('📋 App bar actions count: ${actions.length}');
      return actions;
    }
  }

  @override
  Widget build(BuildContext context) {
    print('🎨 HomeScreen build method called');
    print('📊 Current state - isLoadingRole: $_isLoadingRole, userRole: $_userRole, isSearching: $_isSearching');
    print('🎯 Current gender: $_selectedGender, clothing type: $_selectedClothingType');

    if (_isLoadingRole) {
      print('⏳ Showing loading screen for role fetch');
      return Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(const Color(0xFF00BF6D)),
          ),
        ),
      );
    }

    print('🚀 Building main HomeScreen content');
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.greenAccent,
        elevation: 0,
        title: _buildAppBarTitle(),
        centerTitle: false,
        actions: _buildAppBarActions(),
      ),

      body: SingleChildScrollView( // CHANGED: Wrap entire body in SingleChildScrollView
        child: Column(
          children: [
            // UPDATED: Category filter dropdowns - will scroll away with content
            _buildCategoryFilters(),

            // 🛍 Product Grid with Search & Category Filter
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('products')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                print('📦 Products StreamBuilder state: ${snapshot.connectionState}');
                print('📦 Products StreamBuilder hasData: ${snapshot.hasData}');
                print('📦 Products StreamBuilder hasError: ${snapshot.hasError}');
                print('📦 Products StreamBuilder error: ${snapshot.error}');

                if (snapshot.connectionState == ConnectionState.waiting) {
                  print('⏳ Products stream waiting for data...');
                  return const Center(
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF00BF6D)),
                    ),
                  );
                }

                if (snapshot.hasError) {
                  print('❌ Products stream error: ${snapshot.error}');
                  return Center(
                    child: Text(
                      'Error: ${snapshot.error}',
                      style: TextStyle(color: Colors.grey[700]),
                    ),
                  );
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  print('📭 No products found in Firestore');
                  return Center(
                    child: Text(
                      'No products found. Add some in the Admin Panel!',
                      style: TextStyle(color: Colors.grey[700]),
                    ),
                  );
                }

                final products = snapshot.data!.docs;
                print('📊 Total products fetched: ${products.length}');
                print('🔍 Current search query: "$_searchQuery"');
                print('🎯 Current gender filter: "$_selectedGender"');
                print('🎯 Current clothing type filter: "$_selectedClothingType"');

                // UPDATED: Filter products based on search query AND both category filters
                final filteredProducts = products.where((doc) {
                  final productData = doc.data() as Map<String, dynamic>;

                  // NEW: Check if product is sold out - skip if it is
                  final isSoldOut = (productData['isSoldOut'] ?? false) as bool;
                  if (isSoldOut) {
                    return false; // Don't show sold out products
                  }

                  // Get the separate gender and clothingType fields
                  final productGender = (productData['gender'] ?? '').toString();
                  final productClothingType = (productData['clothingType'] ?? '').toString();

                  // For backward compatibility, also check the combined category field
                  final productCategory = (productData['category'] ?? '').toString();

                  // Apply gender filter
                  if (_selectedGender != 'All') {
                    // Check both the gender field AND the category field for backward compatibility
                    final genderMatches = productGender == _selectedGender ||
                        productCategory == _selectedGender;
                    if (!genderMatches) {
                      return false;
                    }
                  }

                  // Apply clothing type filter
                  if (_selectedClothingType != 'All') {
                    // Check both the clothingType field AND the category field for backward compatibility
                    final clothingTypeMatches = productClothingType == _selectedClothingType ||
                        productCategory == _selectedClothingType;
                    if (!clothingTypeMatches) {
                      return false;
                    }
                  }

                  // Apply search filter
                  if (_searchQuery.isNotEmpty) {
                    final productName = (productData['name'] ?? '').toString().toLowerCase();
                    final productDescription = (productData['description'] ?? '').toString().toLowerCase();
                    final searchLower = _searchQuery.toLowerCase();

                    final matches = productName.contains(searchLower) ||
                        productDescription.contains(searchLower);

                    if (!matches) {
                      return false;
                    }
                  }

                  return true;
                }).toList();

                print('🎯 Filtered products count: ${filteredProducts.length}');

                if (filteredProducts.isEmpty) {
                  print('🔍 No products found for current filters');
                  return Column(
                    children: [
                      const SizedBox(height: 20), // Add some space
                      Icon(Icons.search_off, size: 64, color: Colors.grey[400]),
                      const SizedBox(height: 16),
                      Text(
                        _searchQuery.isNotEmpty
                            ? 'No products found for "$_searchQuery"${_selectedGender != 'All' || _selectedClothingType != 'All' ? ' with current filters' : ''}'
                            : 'No products found with current filters',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 16,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      if (_searchQuery.isNotEmpty || _selectedGender != 'All' || _selectedClothingType != 'All')
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _searchQuery = '';
                              _selectedGender = 'All';
                              _selectedClothingType = 'All';
                              _searchController.clear();
                            });
                          },
                          child: const Text(
                            'Clear all filters',
                            style: TextStyle(color: Color(0xFF00BF6D)),
                          ),
                        ),
                      const SizedBox(height: 20), // Add some space at bottom
                    ],
                  );
                }

                print('🏗️ Building product grid with ${filteredProducts.length} items');
                return GridView.builder(
                  padding: const EdgeInsets.all(16.0),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 0.62,
                  ),
                  itemCount: filteredProducts.length,
                  shrinkWrap: true, // CHANGED: Add shrinkWrap
                  physics: const NeverScrollableScrollPhysics(), // CHANGED: Disable inner scrolling
                  itemBuilder: (context, index) {
                    final productDoc = filteredProducts[index];
                    final productData = productDoc.data() as Map<String, dynamic>;

                    print('🔄 Building product card $index: ${productData['name']}');

                    return ProductCard(
                      productName: productData['name'] ?? 'No Name',
                      price: (productData['price'] ?? 0).toDouble(),
                      imageUrl: productData['imageUrl'] ?? '',
                      onTap: () {
                        print('👆 Tapped product: ${productData['name']}');
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => ProductDetailScreen(
                              productData: productData,
                              productId: productDoc.id,
                            ),
                          ),
                        );
                      },
                      onAddToCart: () {
                        print('🛒 Add to cart tapped for: ${productData['name']}');
                      },
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),

      // --- ADDED FLOATING ACTION BUTTON ---
      floatingActionButton: _userRole == 'user' && _currentUser != null
          ? StreamBuilder<DocumentSnapshot>(
        stream: _firestore.collection('chats').doc(_currentUser!.uid).snapshots(),
        builder: (context, snapshot) {
          print('💬 FAB StreamBuilder state: ${snapshot.connectionState}');
          print('💬 FAB StreamBuilder hasData: ${snapshot.hasData}');
          print('💬 FAB Document exists: ${snapshot.data?.exists}');

          // FIX: Safely handle unreadCount
          int unreadCount = 0;
          if (snapshot.hasData && snapshot.data!.exists) {
            final data = snapshot.data!.data();
            if (data != null && data is Map<String, dynamic>) {
              unreadCount = (data['unreadByUserCount'] ?? 0) as int;
            }
          }

          print('🎯 Building FAB with unread count: $unreadCount');
          return Badge(
            label: Text(unreadCount.toString()),
            isLabelVisible: unreadCount > 0,
            child: FloatingActionButton.extended(
              icon: const Icon(Icons.support_agent),
              label: const Text('Contact Admin'),
              backgroundColor: const Color(0xFF00BF6D),
              foregroundColor: Colors.white,
              elevation: 0,
              onPressed: () {
                print('💬 Navigating to Chat Screen');
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => ChatScreen(
                      chatRoomId: _currentUser!.uid,
                    ),
                  ),
                );
              },
            ),
          );
        },
      )
          : null,
    );
  }
}