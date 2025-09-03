import 'package:flutter/material.dart';
import 'package:flutter_application_1/chatbot/HomePage.dart';
import 'package:flutter_application_1/clientside/ClientOrderTrackingScreen.dart';
import 'package:flutter_application_1/clientside/cart_screen.dart';
import 'package:flutter_application_1/clientside/cartprovider.dart';
import 'package:flutter_application_1/clientside/clientchart.dart';
import 'package:flutter_application_1/clientside/orderlistscreen.dart';
import 'package:flutter_application_1/profile/clientProfile.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [ChangeNotifierProvider(create: (_) => CartProvider())],
      child: MaterialApp(
        title: 'E-farm',
        theme: ThemeData(
          primarySwatch: Colors.green,
          visualDensity: VisualDensity.adaptivePlatformDensity,
        ),
        home: const ClientMarketPage(),
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}

class CurvedAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final List<Widget>? actions;
  final bool showBackButton;

  const CurvedAppBar({
    super.key,
    required this.title,
    this.actions,
    this.showBackButton = false,
  });

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Text(
        title,
        style: GoogleFonts.dmSans(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
      centerTitle: true,
      leading:
          showBackButton
              ? IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              )
              : null,
      actions: actions,
      flexibleSpace: ClipPath(
        clipper: _AppBarClipper(),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.green[800]!, Colors.green[600]!],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
      ),
      shape: const ContinuousRectangleBorder(
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

class _AppBarClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 20);
    path.quadraticBezierTo(
      size.width / 4,
      size.height,
      size.width / 2,
      size.height,
    );
    path.quadraticBezierTo(
      3 * size.width / 4,
      size.height,
      size.width,
      size.height - 20,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}

class CurvedBottomNavigationBar extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;

  const CurvedBottomNavigationBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: _BottomNavBarClipper(),
      child: Container(
        height: 70,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.green[800]!, Colors.green[600]!],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: currentIndex,
          onTap: onTap,
          backgroundColor: Colors.transparent,
          selectedItemColor: Colors.white,
          unselectedItemColor: Colors.white.withOpacity(0.7),
          elevation: 0,
          type: BottomNavigationBarType.fixed,
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
            BottomNavigationBarItem(icon: Icon(Icons.search), label: 'Search'),
            BottomNavigationBarItem(
              icon: Icon(Icons.shopping_bag),
              label: 'cart',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.line_style_outlined),
              label: 'orders',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.design_services),
              label: 'chatbot',
            ),
            BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
          ],
        ),
      ),
    );
  }
}

class _BottomNavBarClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.moveTo(0, 20);
    path.quadraticBezierTo(size.width / 4, 0, size.width / 2, 0);
    path.quadraticBezierTo(3 * size.width / 4, 0, size.width, 20);
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}

class ClientMarketPage extends StatefulWidget {
  const ClientMarketPage({super.key});

  @override
  State<ClientMarketPage> createState() => _ClientMarketPageState();
}

class _ClientMarketPageState extends State<ClientMarketPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  List<Map<String, dynamic>> _categories = [];
  List<Map<String, dynamic>> _allProducts = [];
  bool _isLoading = true;
  String? _error;
  String _searchQuery = '';
  int _currentIndex = 0;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadData();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      // Load categories with images from Firestore
      final categoriesSnapshot = await _firestore
          .collection('categories')
          .get(const GetOptions(source: Source.serverAndCache));

      _categories = await Future.wait(
        categoriesSnapshot.docs.map((doc) async {
          final imageUrl = await _getCategoryImageUrl(doc.id);
          return {
            'id': doc.id,
            'name': doc.id,
            'image': imageUrl ?? 'assets/default_category.png',
          };
        }),
      );

      // Load all products with images from Firestore
      final allProducts = <Map<String, dynamic>>[];
      for (var category in _categories) {
        final productsSnapshot = await _firestore
            .collection('categories')
            .doc(category['id'])
            .collection('products')
            .where('isAvailable', isEqualTo: true)
            .get(const GetOptions(source: Source.serverAndCache));

        final categoryProducts = await Future.wait(
          productsSnapshot.docs.map((doc) async {
            final data = doc.data();
            final productName = data['name'] ?? 'Unnamed Product';
            final imageUrl = await _getProductImageUrl(doc.reference);

            return {
              'id': doc.id,
              'name': productName,
              'image': imageUrl ?? 'assets/default_product.png',
              'price': (data['price'] as num?)?.toDouble() ?? 0.0,
              'category': category['name'],
              'farmer': data['farmerName'] ?? 'Unknown Farmer',
              'unit': data['unit'] ?? 'each',
              'description': data['description'] ?? 'No description available',
              'reference':
                  doc.reference, // Store document reference for later use
            };
          }),
        );
        allProducts.addAll(categoryProducts);
      }

      setState(() {
        _allProducts = allProducts;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading data: $e');
      setState(() {
        _error = 'Failed to load data. Please try again.';
        _isLoading = false;
      });
    }
  }

  Future<String?> _getCategoryImageUrl(String categoryName) async {
    try {
      final doc =
          await _firestore
              .collection('category_images')
              .doc(categoryName)
              .get();
      return doc.data()?['image_url'];
    } catch (e) {
      debugPrint('Error getting category image: $e');
      return null;
    }
  }

  Future<String?> _getProductImageUrl(DocumentReference productRef) async {
    try {
      // First check if there's a direct image URL in the product document
      final productDoc = await productRef.get();
      final productData = productDoc.data() as Map<String, dynamic>?;

      if (productData != null && productData['imageUrl'] != null) {
        return productData['imageUrl'];
      }

      // If not found, check the product_images collection
      final productImagesDoc =
          await _firestore
              .collection('product_images')
              .doc(productRef.id)
              .get();

      if (productImagesDoc.exists &&
          productImagesDoc.data()?['imageUrl'] != null) {
        return productImagesDoc.data()?['imageUrl'];
      }

      return null;
    } catch (e) {
      debugPrint('Error getting product image: $e');
      return null;
    }
  }

  List<Map<String, dynamic>> get _filteredProducts {
    return _allProducts.where((product) {
      return product['name'].toString().toLowerCase().contains(
        _searchQuery.toLowerCase(),
      );
    }).toList();
  }

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  // Add these to your state class
  String? _selectedCategory1;
  String? _selectedSortOption; // Track selected sort option

  final List<String> _sortOptions = ['Default', 'Low to High', 'High to Low'];

  // Method to sort products
  List<Map<String, dynamic>> _sortProducts(
    List<Map<String, dynamic>> products,
  ) {
    if (_selectedSortOption == 'Low to High') {
      products.sort(
        (a, b) => (a['price'] as double).compareTo(b['price'] as double),
      );
    } else if (_selectedSortOption == 'High to Low') {
      products.sort(
        (a, b) => (b['price'] as double).compareTo(a['price'] as double),
      );
    }
    // For 'Default' or null, no sorting is applied
    return products;
  }

  // Filtered products getter with sorting
  List<Map<String, dynamic>> get _filteredProductsByCategoryAndPrice {
    List<Map<String, dynamic>> filtered = _filteredProducts;

    if (_selectedCategory1 != null) {
      filtered =
          filtered.where((product) {
            return product['category'].toString().toLowerCase() ==
                _selectedCategory1!.toLowerCase();
          }).toList();
    }

    // Apply sorting
    return _sortProducts(filtered);
  }

  Widget _buildCategoryAndPriceFilterSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: Row(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "Our Products",
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                ),
              ),
              Spacer(),
              ElevatedButton.icon(
                onPressed: _showFilterBottomSheet,
                icon: Icon(Icons.filter_list),
                label: Text('filter'), // Changed from 'Filter' to 'Sort'
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green[200],
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Filtered products list
        SizedBox(
          height: 220,
          child:
              _filteredProductsByCategoryAndPrice.isEmpty
                  ? const Center(child: Text('No products found'))
                  : ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount:
                        _filteredProductsByCategoryAndPrice.length > 5
                            ? 5
                            : _filteredProductsByCategoryAndPrice.length,
                    itemBuilder: (context, index) {
                      final product =
                          _filteredProductsByCategoryAndPrice[index];
                      return _buildProductCard(product);
                    },
                  ),
        ),
      ],
    );
  }

  void _showFilterBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          expand: false,
          maxChildSize: 0.5, // Reduced size since we have fewer options
          initialChildSize: 0.4,
          builder: (_, controller) {
            return Container(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.grey[400],
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  Text(
                    'Sort Products',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),

                  // Sort Options
                  ..._sortOptions.map((option) {
                    return RadioListTile<String>(
                      title: Text(option),
                      value: option,
                      groupValue: _selectedSortOption ?? 'Default',
                      onChanged: (value) {
                        setState(() {
                          _selectedSortOption =
                              value == 'Default' ? null : value;
                        });
                        Navigator.pop(context);
                      },
                    );
                  }).toList(),

                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            setState(() {
                              _selectedSortOption = null;
                              _selectedCategory1 = null;
                            });
                            Navigator.pop(context);
                          },
                          child: Text('Reset'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.grey[300],
                            foregroundColor: Colors.black,
                          ),
                        ),
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text('Apply'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green[200],
                            foregroundColor: Colors.black,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  String? _selectedCategory;

  Widget _buildCategoryFilterSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section title and view all button
        const SizedBox(height: 12),

        // Category filter chips row
        SizedBox(
          height: 50,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              // "All" category chip
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  label: Text('All'),
                  selected: _selectedCategory == null,
                  onSelected: (selected) {
                    setState(() {
                      _selectedCategory = null;
                    });
                  },
                  selectedColor: Colors.green[200],
                  backgroundColor: Colors.grey[200],
                  labelStyle: TextStyle(
                    color:
                        _selectedCategory == null
                            ? Colors.black
                            : Colors.grey[700],
                  ),
                ),
              ),

              // Category chips
              ..._categories.map((category) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(category['name']),
                    selected: _selectedCategory == category['name'],
                    onSelected: (selected) {
                      setState(() {
                        _selectedCategory = selected ? category['name'] : null;
                      });
                    },
                    selectedColor: Colors.green[200],
                    backgroundColor: Colors.grey[200],
                    labelStyle: TextStyle(
                      color:
                          _selectedCategory == category['name']
                              ? Colors.black
                              : Colors.grey[700],
                    ),
                  ),
                );
              }).toList(),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Categories container with all categories
        const SizedBox(height: 12),

        // Filtered products list
        SizedBox(
          height: 220,
          child:
              _filteredProductsByCategory.isEmpty
                  ? const Center(child: Text('No products found'))
                  : ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount:
                        _filteredProductsByCategory.length > 5
                            ? 5
                            : _filteredProductsByCategory.length,
                    itemBuilder: (context, index) {
                      final product = _filteredProductsByCategory[index];
                      return _buildProductCard(product);
                    },
                  ),
        ),
      ],
    );
  }

  List<Map<String, dynamic>> get _filteredProductsByCategory {
    if (_selectedCategory == null) {
      return _filteredProducts;
    }
    return _filteredProducts.where((product) {
      return product['category'].toString().toLowerCase() ==
          _selectedCategory!.toLowerCase();
    }).toList();
  }

  Future<Widget> getCartItems(String userId) async {
    try {
      final querySnapshot =
          await FirebaseFirestore.instance
              .collection('carts')
              .doc(userId)
              .collection('items')
              .get();

      if (querySnapshot.docs.isEmpty) {
        return const SizedBox();
      }

      // Get unique products by name
      final uniqueProducts = <String, Map<String, dynamic>>{};
      for (final doc in querySnapshot.docs) {
        final data = doc.data();
        final productName = data['name']?.toString() ?? 'Unnamed Product';
        if (!uniqueProducts.containsKey(productName)) {
          uniqueProducts[productName] = {
            'image': data['image']?.toString() ?? 'assets/default_product.png',
            'name': productName,
            'price': (data['price'] as num?)?.toDouble() ?? 0.0,
          };
        }
      }

      if (uniqueProducts.isEmpty) {
        return const SizedBox();
      }

      return ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: uniqueProducts.length,
        itemBuilder: (context, index) {
          final product = uniqueProducts.values.elementAt(index);
          return Container(
            margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  spreadRadius: 1,
                  blurRadius: 3,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: CachedNetworkImage(
                  imageUrl: product['image'],
                  width: 60,
                  height: 60,
                  fit: BoxFit.cover,
                  placeholder:
                      (context, url) => Image.asset(
                        'assets/default_product.png',
                        width: 60,
                        height: 60,
                        fit: BoxFit.cover,
                      ),
                  errorWidget:
                      (context, url, error) => Image.asset(
                        'assets/default_product.png',
                        width: 60,
                        height: 60,
                        fit: BoxFit.cover,
                      ),
                ),
              ),
              title: Text(
                product['name'],
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              trailing: Text(
                'RS${product['price'].toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.green,
                ),
              ),
            ),
          );
        },
      );
    } catch (e) {
      debugPrint('Error fetching cart items: $e');
      return const SizedBox();
    }
  }

  Widget _buildHomeScreen() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search products...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 20),
          _buildCategoryAndPriceFilterSection(),
          const SizedBox(height: 20),
          _buildCategoryFilterSection(),
          const SizedBox(height: 20),
          _buildFeaturedProductsSection(),
          const SizedBox(height: 20),
          _buildCategoriesSection(),
          const SizedBox(height: 20),
          // Text(
          //   "Recommended for you",
          //   style: GoogleFonts.dmSans(
          //     fontSize: 18,
          //     fontWeight: FontWeight.bold,
          //   ),
          // ),
          // const SizedBox(height: 10),
          // FutureBuilder<Widget>(
          //   future: getCartItems(_auth.currentUser?.uid ?? 'test_user'),
          //   builder: (context, snapshot) {
          //     if (snapshot.connectionState == ConnectionState.waiting) {
          //       return const Center(child: CircularProgressIndicator());
          //     }
          //     return snapshot.data ?? const SizedBox();
          //   },
          // ),
        ],
      ),
    );
  }

  Widget _buildSearchScreen() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search products...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        Expanded(
          child:
              _filteredProducts.isEmpty
                  ? Center(
                    child: Text(
                      'No products found',
                      style: GoogleFonts.dmSans(fontSize: 18),
                    ),
                  )
                  : GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.8,
                        ),
                    itemCount: _filteredProducts.length,
                    itemBuilder: (context, index) {
                      final product = _filteredProducts[index];
                      return _buildProductCard(product);
                    },
                  ),
        ),
      ],
    );
  }

  Widget _buildProfileScreen() {
    final user = _auth.currentUser;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          const SizedBox(height: 20),
          CircleAvatar(
            radius: 50,
            backgroundImage:
                user?.photoURL != null
                    ? NetworkImage(user!.photoURL!)
                    : const AssetImage('assets/default_profile.png')
                        as ImageProvider,
          ),
          const SizedBox(height: 16),
          Text(
            user?.displayName ?? 'Guest User',
            style: GoogleFonts.dmSans(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            user?.email ?? 'No email provided',
            style: GoogleFonts.dmSans(fontSize: 16, color: Colors.grey[600]),
          ),
          const SizedBox(height: 30),
          _buildProfileOption(
            icon: Icons.history,
            title: 'My Orders',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder:
                      (context) => OrdersListScreen(userId: user?.uid ?? ''),
                ),
              );
            },
          ),
          _buildProfileOption(
            icon: Icons.settings,
            title: 'Settings',
            onTap: () {
              // Navigate to settings screen
            },
          ),
          _buildProfileOption(
            icon: Icons.help,
            title: 'Help & Support',
            onTap: () {
              // Navigate to help screen
            },
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () async {
              await _auth.signOut();
              // Navigate to login screen or root
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red[400],
              minimumSize: const Size(double.infinity, 50),
            ),
            child: Text(
              'Sign Out',
              style: GoogleFonts.dmSans(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileOption({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(icon, color: Colors.green[800]),
        title: Text(
          title,
          style: GoogleFonts.dmSans(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }

  Widget _buildFeaturedProductsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Featured Products',
              style: GoogleFonts.dmSans(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder:
                        (context) => AllProductsScreen(
                          products: _filteredProducts,
                          title: 'All Products',
                        ),
                  ),
                );
              },
              child: Text(
                'View All',
                style: GoogleFonts.dmSans(
                  color: Colors.green[800],
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 220,
          child:
              _filteredProducts.isEmpty
                  ? const Center(child: Text('No products found'))
                  : ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount:
                        _filteredProducts.length > 5
                            ? 5
                            : _filteredProducts.length,
                    itemBuilder: (context, index) {
                      final product = _filteredProducts[index];
                      return _buildProductCard(product);
                    },
                  ),
        ),
      ],
    );
  }

  Widget _buildProductCard(Map<String, dynamic> product) {
    return Container(
      width: 160,
      margin: const EdgeInsets.only(right: 12),
      child: Card(
        borderOnForeground: false,
        clipBehavior: Clip.antiAlias,
        shadowColor: Colors.black,
        child: InkWell(
          onTap: () {
            _showProductDetails(context, product);
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: CachedNetworkImage(
                    imageUrl: product['image'],
                    fit: BoxFit.cover,
                    width: double.infinity,
                    placeholder:
                        (context, url) => Image.asset(
                          'assets/default_product.png',
                          fit: BoxFit.cover,
                          width: double.infinity,
                        ),
                    errorWidget:
                        (context, url, error) => Image.asset(
                          'assets/default_product.png',
                          fit: BoxFit.cover,
                          width: double.infinity,
                        ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product['name'],
                      style: GoogleFonts.dmSans(fontWeight: FontWeight.bold),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      'Rs${product['price'].toStringAsFixed(2)}/${product['unit']}',
                      style: GoogleFonts.dmSans(
                        color: Colors.green[800],
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      product['category'],
                      style: GoogleFonts.dmSans(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                    Text(
                      "⭐️⭐️⭐️⭐️⭐️",
                      style: GoogleFonts.dmSans(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoriesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Categories',
          style: GoogleFonts.dmSans(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.2,
          ),
          itemCount: _categories.length,
          itemBuilder: (context, index) {
            final category = _categories[index];
            return _buildCategoryCard(category);
          },
        ),
      ],
    );
  }

  final Map<String, String> _categoryImages = {
    'bakery and biscuits': 'assets/category/biscuits.png',
    'dairy,bread and eggs': 'assets/category/bread.png',
    'fertilizer': 'assets/category/fertilizers.png',
    'fruit': 'assets/category/fruits.png',
    'health': 'assets/category/biscuits.png',
    'grocery': 'assets/category/grocery.png',
    'roots': 'assets/category/roots.png',
    'vegetables': 'assets/category/vegetables.png',
    // Add more categories and image paths as needed
  };

  Widget _buildCategoryCard(Map<String, dynamic> category) {
    final String categoryName = category['name'].toString().toLowerCase();
    final String? imagePath = _categoryImages[categoryName];

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 3,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          final categoryProducts =
              _allProducts.where((product) {
                return product['category'].toString().toLowerCase() ==
                    categoryName;
              }).toList();

          Navigator.push(
            context,
            MaterialPageRoute(
              builder:
                  (context) => AllProductsScreen(
                    products: categoryProducts,
                    title: category['name'],
                  ),
            ),
          );
        },
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (imagePath != null)
              Padding(
                padding: const EdgeInsets.all(12.0),
                child: Image.asset(imagePath, height: 60, fit: BoxFit.contain),
              )
            else
              Padding(
                padding: const EdgeInsets.all(12.0),
                child: Image.asset(
                  'assets/default_category.png',
                  height: 60,
                  fit: BoxFit.contain,
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                category['name'],
                style: GoogleFonts.dmSans(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showProductDetails(BuildContext context, Map<String, dynamic> product) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: CachedNetworkImage(
                  imageUrl: product['image'],
                  height: 200,
                  placeholder:
                      (context, url) => Image.asset(
                        'assets/default_product.png',
                        height: 200,
                      ),
                  errorWidget:
                      (context, url, error) => Image.asset(
                        'assets/default_product.png',
                        height: 200,
                      ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                product['name'],
                style: GoogleFonts.dmSans(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Rs${product['price'].toStringAsFixed(2)} per ${product['unit']}',
                style: GoogleFonts.dmSans(
                  fontSize: 18,
                  color: Colors.green[800],
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Category: ${product['category']}',
                style: GoogleFonts.dmSans(
                  fontSize: 16,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Sold by: ${product['farmer']}',
                style: GoogleFonts.dmSans(
                  fontSize: 16,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Description:',
                style: GoogleFonts.dmSans(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                product['description'],
                style: GoogleFonts.dmSans(fontSize: 14),
              ),
              const SizedBox(height: 20),
              Text("⭐️⭐️⭐️⭐️⭐️"),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    final cart = Provider.of<CartProvider>(
                      context,
                      listen: false,
                    );
                    cart.addItem(
                      product['id'],
                      product['name'],
                      product['price'],
                      product['unit'],
                      product['image'],
                    );
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('${product['name']} added to cart!'),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green[800],
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    'Add to Cart',
                    style: GoogleFonts.dmSans(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar:
          _currentIndex == 0
              ? CurvedAppBar(
                title: 'Market',
                actions: [
                  IconButton(
                    icon: const Icon(Icons.shopping_cart),
                    onPressed: () => setState(() => _currentIndex = 2),
                  ),
                ],
              )
              : AppBar(
                title: Text(
                  _getAppBarTitle(),
                  style: GoogleFonts.dmSans(fontWeight: FontWeight.bold),
                ),
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => setState(() => _currentIndex = 0),
                ),
                backgroundColor: Colors.green[800],
              ),
      drawer: buildCustomDrawer(context),
      body:
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
              ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(_error!),
                    ElevatedButton(
                      onPressed: _loadData,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              )
              : _getCurrentScreen(),
      bottomNavigationBar: CurvedBottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
      ),
    );
  }

  Widget _getCurrentScreen() {
    switch (_currentIndex) {
      case 0:
        return _buildHomeScreen();
      case 1:
        return _buildSearchScreen();
      case 2:
        return CartScreen();
      case 3:
        return ClientOrderTrackingScreen();
      case 4:
        return GeminiChatScreen();
      case 5:
        return clientProfilePage();
      default:
        return Container();
    }
  }

  String _getAppBarTitle() {
    switch (_currentIndex) {
      case 1:
        return 'Search Products';
      case 2:
        return 'My Cart';
      case 3:
        return 'All ';
      case 4:
        return 'chatbot';
      case 5:
        return 'My Profile';
      default:
        return 'Farmers Market';
    }
  }

  Drawer buildCustomDrawer(BuildContext context) {
    return Drawer(
      backgroundColor: const Color(0xFFF9F9F9),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(20),
          bottomRight: Radius.circular(20),
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
        children: [
          ListTile(
            leading: const Icon(
              Icons.show_chart_rounded,
              color: Color(0xFF6F51FF),
            ),
            title: Text(
              'Price Chart',
              style: GoogleFonts.dmSans(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            tileColor: const Color(0xFFECEAFF),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AdvancedProductPriceChart(),
                ),
              );
            },
          ),
          const SizedBox(height: 20),
          // Add more ListTiles if needed
        ],
      ),
    );
  }
}

class AllProductsScreen extends StatelessWidget {
  final List<Map<String, dynamic>> products;
  final String title;

  const AllProductsScreen({
    super.key,
    required this.products,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CurvedAppBar(title: title, showBackButton: true),
      body:
          products.isEmpty
              ? const Center(child: Text('No products available'))
              : GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.8,
                ),
                itemCount: products.length,
                itemBuilder: (context, index) {
                  final product = products[index];
                  return Card(
                    child: InkWell(
                      onTap: () {
                        _showProductDetails(context, product);
                      },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: CachedNetworkImage(
                              imageUrl: product['image'],
                              fit: BoxFit.cover,
                              width: double.infinity,
                              placeholder:
                                  (context, url) => Image.asset(
                                    'assets/default_product.png',
                                    fit: BoxFit.cover,
                                    width: double.infinity,
                                  ),
                              errorWidget:
                                  (context, url, error) => Image.asset(
                                    'assets/default_product.png',
                                    fit: BoxFit.cover,
                                    width: double.infinity,
                                  ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  product['name'],
                                  style: GoogleFonts.dmSans(
                                    fontWeight: FontWeight.bold,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  'Rs${product['price'].toStringAsFixed(2)}/${product['unit']}',
                                  style: GoogleFonts.dmSans(
                                    color: Colors.green[800],
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                if (product['farmer'] != null)
                                  Text(
                                    'By ${product['farmer']}',
                                    style: GoogleFonts.dmSans(
                                      fontSize: 12,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                              ],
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

  void _showProductDetails(BuildContext context, Map<String, dynamic> product) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: CachedNetworkImage(
                  imageUrl: product['image'],
                  height: 200,
                  placeholder:
                      (context, url) => Image.asset(
                        'assets/default_product.png',
                        height: 200,
                      ),
                  errorWidget:
                      (context, url, error) => Image.asset(
                        'assets/default_product.png',
                        height: 200,
                      ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                product['name'],
                style: GoogleFonts.dmSans(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Rs${product['price'].toStringAsFixed(2)} per ${product['unit']}',
                style: GoogleFonts.dmSans(
                  fontSize: 18,
                  color: Colors.green[800],
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Category: ${product['category']}',
                style: GoogleFonts.dmSans(
                  fontSize: 16,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Sold by: ${product['farmer']}',
                style: GoogleFonts.dmSans(
                  fontSize: 16,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Description:',
                style: GoogleFonts.dmSans(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                product['description'],
                style: GoogleFonts.dmSans(fontSize: 14),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    final cart = Provider.of<CartProvider>(
                      context,
                      listen: false,
                    );
                    cart.addItem(
                      product['id'],
                      product['name'],
                      product['price'],
                      product['unit'],
                      product['image'],
                    );
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('${product['name']} added to cart!'),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green[800],
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    'Add to Cart',
                    style: GoogleFonts.dmSans(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }
}

class AllCategoriesScreen extends StatelessWidget {
  final List<Map<String, dynamic>> categories;
  final List<Map<String, dynamic>> products;

  const AllCategoriesScreen({
    super.key,
    required this.categories,
    required this.products,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CurvedAppBar(title: 'All Categories', showBackButton: true),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.2,
        ),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final category = categories[index];
          final categoryProducts =
              products.where((product) {
                return product['category'].toString().toLowerCase() ==
                    category['name'].toString().toLowerCase();
              }).toList();

          return Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder:
                        (context) => AllProductsScreen(
                          products: categoryProducts,
                          title: category['name'],
                        ),
                  ),
                );
              },
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: CachedNetworkImage(
                        imageUrl: category['image'],
                        fit: BoxFit.contain,
                        placeholder:
                            (context, url) => Image.asset(
                              'assets/default_category.png',
                              fit: BoxFit.contain,
                            ),
                        errorWidget:
                            (context, url, error) => Image.asset(
                              'assets/default_category.png',
                              fit: BoxFit.contain,
                            ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Column(
                      children: [
                        Text(
                          category['name'],
                          style: GoogleFonts.dmSans(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '${categoryProducts.length} items',
                          style: GoogleFonts.dmSans(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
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
