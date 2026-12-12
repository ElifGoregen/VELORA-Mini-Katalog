import 'dart:convert';
import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:material_ui/material_ui.dart';

import 'data/products.dart';
import 'models/product.dart';

void main() {
  runApp(const VeloraApp());
}

class ProductDetailArguments {
  final Product product;
  final bool isFavorite;
  final VoidCallback onFavorite;
  final VoidCallback onAddToCart;

  const ProductDetailArguments({
    required this.product,
    required this.isFavorite,
    required this.onFavorite,
    required this.onAddToCart,
  });
}

class VeloraApp extends StatelessWidget {
  const VeloraApp({super.key});

  @override
  Widget build(BuildContext context) {
    const background = Color(0xFFFAF8F4);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'VELORA',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF88715E),
          surface: background,
        ),
        fontFamily: 'Roboto',
      ),
      onGenerateRoute: (settings) {
        if (settings.name == ProductDetailPage.routeName) {
          final args = settings.arguments as ProductDetailArguments;

          bool isFavorite = args.isFavorite;

          return MaterialPageRoute(
            settings: settings,
            builder: (context) {
              return StatefulBuilder(
                builder: (context, setDetailState) {
                  return ProductDetailPage(
                    product: args.product,
                    isFavorite: isFavorite,
                    onFavorite: () {
                      final willAdd = !isFavorite;

                      args.onFavorite();

                      setDetailState(() {
                        isFavorite = willAdd;
                      });
                    },
                    onAddToCart: args.onAddToCart,
                  );
                },
              );
            },
          );
        }

        return null;
      },
      home: const SplashScreen(),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 3800), goToHome);
  }

  void goToHome() {
    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const HomePage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    const ivory = Color(0xFFF7F1E9);
    const champagne = Color(0xFFD8BE9C);

    return Scaffold(
      backgroundColor: const Color(0xFF38291F),
      body: Stack(
        fit: StackFit.expand,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 1.12, end: 1.0),
            duration: const Duration(milliseconds: 3800),
            curve: Curves.easeOutCubic,
            builder: (context, scale, child) {
              return Transform.scale(scale: scale, child: child);
            },
            child: Image.asset(
              'assets/images/splash_velora.png',
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color(0xFFE9DCCB),
                        Color(0xFFB69A7D),
                        Color(0xFF49372B),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                );
              },
            ),
          ),

          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x5534261E),
                  Color(0x08000000),
                  Color(0x1A211710),
                  Color(0xE62B2019),
                ],
                stops: [0.0, 0.34, 0.58, 1.0],
              ),
            ),
          ),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 30, 28, 34),
              child: Column(
                children: [
                  const Spacer(),
                  const Spacer(),

                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 3200),
                    builder: (context, value, child) {
                      return SizedBox(
                        width: 112,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: LinearProgressIndicator(
                            value: value,
                            minHeight: 2,
                            backgroundColor: const Color(0x66F7F1E9),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              champagne,
                            ),
                          ),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 24),

                  SizedBox(
                    width: 190,
                    height: 48,
                    child: OutlinedButton(
                      onPressed: goToHome,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: ivory,
                        side: const BorderSide(color: champagne),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                      ),
                      child: const Text(
                        'KEŞFET',
                        style: TextStyle(letterSpacing: 2, fontSize: 11),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController searchController = TextEditingController();
  List<Product> productItems = [];
  String selectedCategory = 'Tümü';
  String selectedSortOption = 'Varsayılan';
  int selectedPage = 0;
  List<Map<String, dynamic>> orders = [];
  final Set<int> favorites = {};
  final Map<int, int> cart = {};

  bool _isCartLoaded = false;

  final List<String> categories = [
    'Tümü',
    'Yüz Bakımı',
    'Temizleme',
    'Serumlar',
    'Güneş Koruma',
    'Maskeler',
    'Vücut Bakımı',
  ];

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    try {
      // Ürünleri JSON dosyasından yükle.
      final loadedProducts = await loadProducts();

      if (!mounted) return;

      setState(() {
        productItems = loadedProducts;
      });

      // Ürünler yüklendikten sonra sepet ve favorileri yükle.
      await _loadCart();
      await _loadFavorites();
      await _loadOrders();
    } catch (e) {
      debugPrint('Ürünler yüklenemedi: $e');

      if (mounted) {
        setState(() {
          _isCartLoaded = true;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ürünler yüklenirken bir hata oluştu.')),
        );
      }
    }
  }

  Future<void> _loadCart() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedCart = prefs.getString('velora_cart');

      if (savedCart != null) {
        final decoded = jsonDecode(savedCart) as Map<String, dynamic>;
        final restoredCart = <int, int>{};

        decoded.forEach((key, value) {
          final id = int.tryParse(key);
          final quantity = value is int ? value : int.tryParse('$value');

          if (id != null &&
              quantity != null &&
              quantity > 0 &&
              productItems.any((product) => product.id == id)) {
            restoredCart[id] = quantity;
          }
        });

        cart.addAll(restoredCart);
      }
    } catch (e) {
      debugPrint('Sepet yüklenemedi: $e');
    }

    if (mounted) {
      setState(() {
        _isCartLoaded = true;
      });
    }
  }

  Future<void> _saveCart() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = cart.map((key, value) => MapEntry(key.toString(), value));
      await prefs.setString('velora_cart', jsonEncode(data));
    } catch (e) {
      debugPrint('Sepet kaydedilemedi: $e');
    }
  }

  Future<void> _loadFavorites() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedFavorites = prefs.getStringList('velora_favorites');

      if (savedFavorites != null) {
        favorites.addAll(
          savedFavorites
              .map((id) => int.tryParse(id))
              .whereType<int>()
              .where((id) => productItems.any((product) => product.id == id)),
        );
      }
    } catch (e) {
      debugPrint('Favoriler yüklenemedi: $e');
    }

    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _saveFavorites() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        'velora_favorites',
        favorites.map((id) => id.toString()).toList(),
      );
    } catch (e) {
      debugPrint('Favoriler kaydedilemedi: $e');
    }
  }

  Future<void> _loadOrders() async {
    final prefs = await SharedPreferences.getInstance();
    final savedOrders = prefs.getString('velora_orders');

    if (savedOrders != null) {
      final decodedOrders = jsonDecode(savedOrders) as List;

      if (mounted) {
        setState(() {
          orders = decodedOrders
              .map((order) => Map<String, dynamic>.from(order))
              .toList();
        });
      }
    }
  }

  Future<void> _saveOrders() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('velora_orders', jsonEncode(orders));
  }

  Future<void> startCheckout() async {
    if (cart.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();

    if (!mounted) return;

    final details = await Navigator.push<CheckoutDetails>(
      context,
      MaterialPageRoute(
        builder: (_) => CheckoutAddressPage(
          initialName: prefs.getString('velora_name') ?? '',
          initialPhone: prefs.getString('velora_phone') ?? '',
          initialAddress: prefs.getString('velora_address') ?? '',
        ),
      ),
    );

    if (details == null || !mounted) return;

    final paymentMethod = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const DemoPaymentPage()),
    );

    if (paymentMethod == null || !mounted) return;

    // Teslimat bilgilerini profile de kaydet.
    await prefs.setString('velora_name', details.name);
    await prefs.setString('velora_phone', details.phone);
    await prefs.setString('velora_address', details.address);

    await completeOrder(details: details, paymentMethod: paymentMethod);
  }

  Future<void> completeOrder({
    required CheckoutDetails details,
    required String paymentMethod,
  }) async {
    if (cart.isEmpty) return;

    final subtotal = cartTotal;
    final shipping = subtotal >= 1500 ? 0 : 79;

    final orderItems = cart.entries.map((entry) {
      final product = productItems.firstWhere((p) => p.id == entry.key);

      return {
        'id': product.id,
        'name': product.name,
        'price': product.price,
        'image': product.image,
        'quantity': entry.value,
      };
    }).toList();

    final now = DateTime.now();

    final order = {
      'orderNumber': 'VL${now.millisecondsSinceEpoch}',
      'date': now.toIso8601String(),
      'items': orderItems,
      'subtotal': subtotal,
      'shipping': shipping,
      'total': subtotal + shipping,
      'status': 'Sipariş alındı',
      'deliveryName': details.name,
      'deliveryPhone': details.phone,
      'deliveryAddress': details.address,
      'paymentMethod': paymentMethod,
    };

    setState(() {
      orders.insert(0, order);
      cart.clear();
    });

    await _saveOrders();
    await _saveCart();

    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFFFAF8F4),
        icon: const Icon(
          Icons.check_circle_outline,
          color: Color(0xFF68856B),
          size: 48,
        ),
        title: const Text('Siparişiniz alındı!', textAlign: TextAlign.center),
        content: const Text(
          'Demo siparişiniz başarıyla oluşturuldu. '
          'Siparişlerinizi profilinizden takip edebilirsiniz.',
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              setState(() {
                selectedPage = 3;
              });
            },
            child: const Text(
              'Siparişlerime Git',
              style: TextStyle(color: Color(0xFF77604D)),
            ),
          ),
        ],
      ),
    );
  }

  int get cartCount =>
      cart.values.fold(0, (total, quantity) => total + quantity);

  double get cartTotal {
    double total = 0;

    for (final entry in cart.entries) {
      final matchingProducts = productItems.where(
        (product) => product.id == entry.key,
      );

      if (matchingProducts.isNotEmpty) {
        total += matchingProducts.first.price * entry.value;
      }
    }

    return total;
  }

  List<Product> get visibleProducts {
    final filteredProducts = productItems.where((product) {
      final matchesCategory =
          selectedCategory == 'Tümü' || product.category == selectedCategory;

      final query = searchController.text.toLowerCase().trim();

      final matchesSearch =
          product.name.toLowerCase().contains(query) ||
          product.category.toLowerCase().contains(query);

      final matchesFavorite =
          selectedPage != 1 || favorites.contains(product.id);

      return matchesCategory && matchesSearch && matchesFavorite;
    }).toList();

    switch (selectedSortOption) {
      case 'Ada göre (A-Z)':
        filteredProducts.sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
        break;

      case 'Fiyat: Artan':
        filteredProducts.sort((a, b) => a.price.compareTo(b.price));
        break;

      case 'Fiyat: Azalan':
        filteredProducts.sort((a, b) => b.price.compareTo(a.price));
        break;
    }

    return filteredProducts;
  }

  List<Product> get newArrivals {
    return productItems.reversed.take(6).toList();
  }

  List<Product> get bestSellers {
    return productItems.take(6).toList();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void toggleFavorite(int id) {
    setState(() {
      if (favorites.contains(id)) {
        favorites.remove(id);
      } else {
        favorites.add(id);
      }
    });

    _saveFavorites();
  }

  void addToCart(Product product) {
    setState(() {
      cart[product.id] = (cart[product.id] ?? 0) + 1;
    });

    _saveCart();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${product.name} sepete eklendi.'),
        backgroundColor: const Color(0xFF77604D),
        duration: const Duration(seconds: 3),
        action: SnackBarAction(
          label: 'Sepete Git',
          textColor: Colors.white,
          onPressed: () {
            // Ürün detay ekranı açıksa önce onu kapat.
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            }

            // Ardından sepet sayfasına geç.
            setState(() {
              selectedPage = 2;
            });
          },
        ),
      ),
    );
  }

  void increaseQuantity(int id) {
    setState(() {
      cart[id] = (cart[id] ?? 0) + 1;
    });

    _saveCart();
  }

  void decreaseQuantity(int id) {
    setState(() {
      final quantity = cart[id] ?? 0;

      if (quantity <= 1) {
        cart.remove(id);
      } else {
        cart[id] = quantity - 1;
      }
    });

    _saveCart();
  }

  void removeFromCart(int id) {
    setState(() {
      cart.remove(id);
    });

    _saveCart();
  }

  void openProduct(Product product) {
    Navigator.pushNamed(
      context,
      ProductDetailPage.routeName,
      arguments: ProductDetailArguments(
        product: product,
        isFavorite: favorites.contains(product.id),
        onFavorite: () {
          final willAdd = !favorites.contains(product.id);

          toggleFavorite(product.id);

          ScaffoldMessenger.of(context).hideCurrentSnackBar();

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                willAdd
                    ? '${product.name} favorilerine eklendi.'
                    : '${product.name} favorilerinden çıkarıldı.',
              ),
              backgroundColor: const Color(0xFF77604D),
              duration: const Duration(seconds: 2),
            ),
          );
        },
        onAddToCart: () => addToCart(product),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFFFAF8F4),
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'VELORA',
          style: TextStyle(
            fontSize: 25,
            letterSpacing: 5,
            fontWeight: FontWeight.w500,
            color: Color(0xFF493B32),
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.menu, color: Color(0xFF493B32)),
          onPressed: () {
            showAboutDialog(
              context: context,
              applicationName: 'VELORA',
              applicationVersion: '1.0.0',
              applicationLegalese: 'Beauty & Skincare Collection',
            );
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.favorite_border, color: Color(0xFF493B32)),
            onPressed: () {
              setState(() {
                selectedPage = 1;
              });
            },
          ),
        ],
      ),
      body: !_isCartLoaded
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF77604D)),
            )
          : selectedPage == 2
          ? CartPage(
              products: productItems,
              cart: cart,
              total: cartTotal,
              onIncrease: increaseQuantity,
              onDecrease: decreaseQuantity,
              onRemove: removeFromCart,
              onCheckout: startCheckout,
              onExplore: () {
                setState(() {
                  selectedPage = 0;
                });
              },
            )
          : selectedPage == 1
          ? _buildFavoritesPage()
          : selectedPage == 3
          ? ProfilePage(
              orders: orders,
              onFavorites: () {
                setState(() {
                  selectedPage = 1;
                });
              },
              onCart: () {
                setState(() {
                  selectedPage = 2;
                });
              },
            )
          : _buildProductArea(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: selectedPage,
        onTap: (index) {
          setState(() {
            selectedPage = index;
            selectedCategory = 'Tümü';
            searchController.clear();
          });
        },
        backgroundColor: Colors.white,
        selectedItemColor: const Color(0xFF77604D),
        unselectedItemColor: const Color(0xFFB8A99B),
        selectedFontSize: 11,
        unselectedFontSize: 11,
        type: BottomNavigationBarType.fixed,
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.storefront_outlined),
            label: 'Keşfet',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.favorite_border),
            label: 'Favoriler',
          ),
          BottomNavigationBarItem(
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.shopping_bag_outlined),
                if (cartCount > 0)
                  Positioned(
                    right: -9,
                    top: -7,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Color(0xFF77604D),
                        shape: BoxShape.circle,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 17,
                        minHeight: 17,
                      ),
                      child: Text(
                        '$cartCount',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            label: 'Sepetim',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: 'Profilim',
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryCards() {
    final categoryItems = categories
        .where((category) => category != 'Tümü')
        .toList();

    return SizedBox(
      height: 135,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: categoryItems.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final category = categoryItems[index];

          final categoryProducts = productItems
              .where((product) => product.category == category)
              .toList();

          if (categoryProducts.isEmpty) {
            return const SizedBox.shrink();
          }

          final image = categoryProducts.first.image;

          return GestureDetector(
            onTap: () {
              setState(() {
                selectedCategory = category;
              });
            },
            child: SizedBox(
              width: 105,
              child: Column(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.asset(
                        image,
                        width: 105,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          color: const Color(0xFFECE5DC),
                          child: const Icon(
                            Icons.spa_outlined,
                            color: Color(0xFF88715E),
                            size: 35,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    category,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF493B32),
                      fontWeight: FontWeight.w500,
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

  Widget _buildFavoritesPage() {
    final favoriteProducts = productItems
        .where((product) => favorites.contains(product.id))
        .toList();

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 25, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'YOUR PERSONAL COLLECTION',
                  style: TextStyle(
                    fontSize: 10,
                    letterSpacing: 3,
                    color: Color(0xFF9A8471),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Favorilerim',
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF493B32),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${favoriteProducts.length} favori ürün',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF9A8471),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),

        if (favoriteProducts.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(30),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.favorite_border,
                      size: 65,
                      color: Color(0xFFAA9580),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Henüz favori ürünün yok.',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF493B32),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Beğendiğin ürünleri kalp simgesine dokunarak burada saklayabilirsin.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.6,
                        color: Color(0xFF88715E),
                      ),
                    ),
                    const SizedBox(height: 22),
                    ElevatedButton(
                      onPressed: () {
                        setState(() {
                          selectedPage = 0;
                        });
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF77604D),
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('ÜRÜNLERİ KEŞFET'),
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: favoriteProducts.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 20,
                  childAspectRatio: 0.64,
                ),
                itemBuilder: (context, index) {
                  final product = favoriteProducts[index];

                  return ProductCard(
                    product: product,
                    isFavorite: true,
                    onFavorite: () => toggleFavorite(product.id),
                    onTap: () => openProduct(product),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildProductSection({
    required String title,
    required List<Product> products,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF493B32),
                ),
              ),
              const Icon(
                Icons.arrow_forward,
                size: 19,
                color: Color(0xFF88715E),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 285,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            scrollDirection: Axis.horizontal,
            itemCount: products.length,
            separatorBuilder: (_, _) => const SizedBox(width: 14),
            itemBuilder: (context, index) {
              final product = products[index];

              return SizedBox(
                width: 165,
                child: ProductCard(
                  product: product,
                  isFavorite: favorites.contains(product.id),
                  onFavorite: () => toggleFavorite(product.id),
                  onTap: () => openProduct(product),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildProductArea() {
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'YOUR BEAUTY, YOUR RITUAL',
                  style: TextStyle(
                    fontSize: 10,
                    letterSpacing: 3,
                    color: Color(0xFF9A8471),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Güzelliğin doğal\nzarafeti.',
                  style: TextStyle(
                    fontSize: 34,
                    height: 1.2,
                    fontWeight: FontWeight.w400,
                    color: Color(0xFF493B32),
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE9DFD3),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'KENDİNE ZAMAN AYIR',
                              style: TextStyle(
                                fontSize: 9,
                                letterSpacing: 2,
                                color: Color(0xFF806B59),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Cildine iyi bak,\nkendini iyi hisset.',
                              style: TextStyle(
                                fontSize: 20,
                                height: 1.35,
                                color: Color(0xFF493B32),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Günlük bakımının\nvazgeçilmez parçaları.',
                              style: TextStyle(
                                fontSize: 11,
                                height: 1.5,
                                color: Color(0xFF806B59),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        Icons.spa_outlined,
                        size: 85,
                        color: Color(0xFF9C826C),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 25),

                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    'Kategorileri Keşfet',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF493B32),
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                _buildCategoryCards(),

                const SizedBox(height: 10),
                const SizedBox(height: 26),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFEAE3DA)),
                  ),
                  child: TextField(
                    controller: searchController,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      hintText: 'Ürün veya kategori ara...',
                      hintStyle: TextStyle(
                        fontSize: 13,
                        color: Color(0xFFAA9C90),
                      ),
                      prefixIcon: Icon(Icons.search, color: Color(0xFF88715E)),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(vertical: 15),
                    ),
                  ),
                ),
                const SizedBox(height: 25),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Kategoriler',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF493B32),
                      ),
                    ),
                    Text(
                      '${productItems.length} ürün',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF9A8471),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 38,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: categories.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final category = categories[index];
                      final isSelected = selectedCategory == category;

                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            selectedCategory = category;
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 15,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFF77604D)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFFE5DCD2)),
                          ),
                          child: Text(
                            category,
                            style: TextStyle(
                              fontSize: 11,
                              color: isSelected
                                  ? Colors.white
                                  : const Color(0xFF77604D),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                _buildProductSection(
                  title: 'Yeni Gelenler',
                  products: newArrivals,
                ),

                const SizedBox(height: 30),

                _buildProductSection(
                  title: 'Çok Satanlar',
                  products: bestSellers,
                ),

                const SizedBox(height: 25),

                Text(
                  'Tüm Ürünler',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF493B32),
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Kendine en uygun bakım ürünlerini keşfet.',
                  style: TextStyle(fontSize: 11, color: Color(0xFF9A8471)),
                ),
                const SizedBox(height: 16),

                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    const Icon(Icons.sort, size: 18, color: Color(0xFF77604D)),
                    const SizedBox(width: 8),
                    DropdownButton<String>(
                      value: selectedSortOption,
                      underline: const SizedBox(),
                      dropdownColor: const Color(0xFFFAF8F4),
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF493B32),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'Varsayılan',
                          child: Text('Varsayılan'),
                        ),
                        DropdownMenuItem(
                          value: 'Ada göre (A-Z)',
                          child: Text('Ada göre (A-Z)'),
                        ),
                        DropdownMenuItem(
                          value: 'Fiyat: Artan',
                          child: Text('Fiyat: Artan'),
                        ),
                        DropdownMenuItem(
                          value: 'Fiyat: Azalan',
                          child: Text('Fiyat: Azalan'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value == null) return;

                        setState(() {
                          selectedSortOption = value;
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
        if (visibleProducts.isEmpty)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(35),
              child: Center(
                child: Text(
                  'Bu kategoride ürün bulunamadı.',
                  style: TextStyle(color: Color(0xFF88715E)),
                ),
              ),
            ),
          )
        else
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: visibleProducts.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 20,
                  childAspectRatio: 0.64,
                ),
                itemBuilder: (context, index) {
                  final product = visibleProducts[index];

                  return ProductCard(
                    product: product,
                    isFavorite: favorites.contains(product.id),
                    onFavorite: () => toggleFavorite(product.id),
                    onTap: () => openProduct(product),
                  );
                },
              ),
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 25)),
      ],
    );
  }
}

// Ürün kartı

class ProductCard extends StatelessWidget {
  final Product product;
  final bool isFavorite;
  final VoidCallback onFavorite;
  final VoidCallback onTap;

  const ProductCard({
    super.key,
    required this.product,
    required this.isFavorite,
    required this.onFavorite,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool hasDiscount =
        product.oldPrice != null && product.oldPrice! > product.price;

    return GestureDetector(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              children: [
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xFFECE5DC),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.asset(
                      product.image,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return const Center(
                          child: Icon(
                            Icons.spa_outlined,
                            size: 55,
                            color: Color(0xFFAA9580),
                          ),
                        );
                      },
                    ),
                  ),
                ),

                // İndirim etiketi
                if (hasDiscount)
                  Positioned(
                    top: 9,
                    left: 9,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF9B5545),
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Text(
                        '%${product.discountPercentage ?? 0} İNDİRİM',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ),

                // Favori butonu
                Positioned(
                  top: 9,
                  right: 9,
                  child: GestureDetector(
                    onTap: onFavorite,
                    child: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isFavorite ? Icons.favorite : Icons.favorite_border,
                        size: 18,
                        color: isFavorite
                            ? Colors.redAccent
                            : const Color(0xFF77604D),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 9),

          Text(
            product.category.toUpperCase(),
            maxLines: 1,
            style: const TextStyle(
              fontSize: 9,
              letterSpacing: 1.3,
              color: Color(0xFFAA9580),
            ),
          ),

          const SizedBox(height: 4),

          Text(
            product.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: Color(0xFF493B32),
            ),
          ),

          const SizedBox(height: 5),

          // Fiyat alanı
          Row(
            children: [
              if (hasDiscount) ...[
                Text(
                  '${product.oldPrice!.toStringAsFixed(0)} TL',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFFAA9580),
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  '${product.price.toStringAsFixed(0)} TL',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: hasDiscount
                        ? const Color(0xFF9B5545)
                        : const Color(0xFF77604D),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class ProductDetailPage extends StatelessWidget {
  static const String routeName = '/product-detail';
  final Product product;
  final bool isFavorite;
  final VoidCallback onFavorite;
  final VoidCallback onAddToCart;

  const ProductDetailPage({
    super.key,
    required this.product,
    required this.isFavorite,
    required this.onFavorite,
    required this.onAddToCart,
  });

  @override
  Widget build(BuildContext context) {
    const brown = Color(0xFF77604D);
    const darkBrown = Color(0xFF493B32);
    const beige = Color(0xFFFAF8F4);
    const lightBeige = Color(0xFFECE5DC);
    const muted = Color(0xFF88715E);

    final hasDiscount =
        product.oldPrice != null && product.oldPrice! > product.price;

    return Scaffold(
      backgroundColor: beige,
      appBar: AppBar(
        backgroundColor: beige,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'VELORA',
          style: TextStyle(
            letterSpacing: 4,
            color: darkBrown,
            fontSize: 20,
            fontWeight: FontWeight.w500,
          ),
        ),
        actions: [
          IconButton(
            onPressed: onFavorite,
            icon: Icon(
              isFavorite ? Icons.favorite : Icons.favorite_border,
              color: brown,
              size: 25,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: AspectRatio(
                  aspectRatio: 0.95,
                  child: Image.asset(
                    product.image,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: lightBeige,
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.spa_outlined,
                          size: 80,
                          color: Color(0xFFAA9580),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 35),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.category.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 11,
                      letterSpacing: 2.5,
                      color: Color(0xFFAA9580),
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  const SizedBox(height: 12),

                  Text(
                    product.name,
                    style: const TextStyle(
                      fontSize: 28,
                      height: 1.3,
                      fontWeight: FontWeight.w500,
                      color: darkBrown,
                    ),
                  ),

                  const SizedBox(height: 15),

                  // Fiyat ve indirim alanı
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (hasDiscount) ...[
                              Row(
                                children: [
                                  Text(
                                    '${product.oldPrice!.toStringAsFixed(0)} TL',
                                    style: const TextStyle(
                                      fontSize: 15,
                                      color: Color(0xFFAA9580),
                                      decoration: TextDecoration.lineThrough,
                                    ),
                                  ),
                                  const SizedBox(width: 9),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF0DED8),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      '%${product.discountPercentage ?? 0} İNDİRİM',
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF9B5545),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 5),
                            ],
                            Text(
                              '${product.price.toStringAsFixed(0)} TL',
                              style: TextStyle(
                                fontSize: 25,
                                fontWeight: FontWeight.w700,
                                color: hasDiscount
                                    ? const Color(0xFF9B5545)
                                    : brown,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: lightBeige,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.spa_outlined, size: 15, color: brown),
                            SizedBox(width: 5),
                            Text(
                              'VELORA CARE',
                              style: TextStyle(
                                fontSize: 10,
                                letterSpacing: 1,
                                color: brown,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 25),
                  const Divider(color: Color(0xFFE5DCD2)),
                  const SizedBox(height: 22),

                  const Text(
                    'Ürün Hakkında',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w600,
                      color: darkBrown,
                    ),
                  ),

                  const SizedBox(height: 12),

                  Text(
                    product.description,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.8,
                      color: muted,
                    ),
                  ),

                  const SizedBox(height: 28),

                  _detailInfoCard(
                    icon: Icons.science_outlined,
                    title: 'Ürün İçeriği',
                    description: product.ingredients.isEmpty
                        ? 'Ürün içeriği henüz belirtilmemiştir.'
                        : product.ingredients,
                  ),

                  const SizedBox(height: 12),

                  _detailInfoCard(
                    icon: Icons.spa_outlined,
                    title: 'Nasıl Kullanılır?',
                    description: product.usageInstructions.isEmpty
                        ? 'Kullanım talimatı ambalaj üzerinde belirtilmiştir.'
                        : product.usageInstructions,
                  ),

                  const SizedBox(height: 12),

                  _detailInfoCard(
                    icon: Icons.calendar_month_outlined,
                    title: 'Kullanım Sıklığı',
                    description: product.usageFrequency.isEmpty
                        ? 'Ürün ambalajındaki talimatlara uyunuz.'
                        : product.usageFrequency,
                  ),

                  const SizedBox(height: 12),

                  _detailInfoCard(
                    icon: Icons.info_outline,
                    title: 'Uyarılar',
                    description: product.warnings.isEmpty
                        ? 'Kullanım öncesinde ürün etiketini kontrol edin.'
                        : product.warnings,
                  ),

                  const SizedBox(height: 30),

                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton.icon(
                      onPressed: onAddToCart,
                      icon: const Icon(
                        Icons.shopping_bag_outlined,
                        color: Colors.white,
                      ),
                      label: const Text(
                        'SEPETE EKLE',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.5,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: brown,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  Center(
                    child: TextButton.icon(
                      onPressed: onFavorite,
                      icon: Icon(
                        isFavorite ? Icons.favorite : Icons.favorite_border,
                        color: brown,
                        size: 19,
                      ),
                      label: Text(
                        isFavorite
                            ? 'Favorilerimden çıkar'
                            : 'Favorilerime ekle',
                        style: const TextStyle(color: brown, fontSize: 13),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailInfoCard({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: const Color(0xFFF1ECE5),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFF77604D), size: 23),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF493B32),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.6,
                    color: Color(0xFF88715E),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Sepet ekranı

// Sepet ekranı
class CartPage extends StatelessWidget {
  final List<Product> products;
  final Map<int, int> cart;
  final double total;
  final ValueChanged<int> onIncrease;
  final ValueChanged<int> onDecrease;
  final ValueChanged<int> onRemove;
  final VoidCallback onExplore;
  final VoidCallback onCheckout;

  const CartPage({
    super.key,
    required this.products,
    required this.cart,
    required this.total,
    required this.onIncrease,
    required this.onDecrease,
    required this.onRemove,
    required this.onExplore,
    required this.onCheckout,
  });

  @override
  Widget build(BuildContext context) {
    final cartProducts = products
        .where((product) => cart.containsKey(product.id))
        .toList();

    const double freeShippingLimit = 1500;
    const double shippingFee = 79;

    final remainingForFreeShipping = (freeShippingLimit - total)
        .clamp(0, freeShippingLimit)
        .toDouble();

    final currentShipping = total >= freeShippingLimit ? 0.0 : shippingFee;
    final grandTotal = total + currentShipping;
    final shippingProgress = (total / freeShippingLimit).clamp(0.0, 1.0);

    final totalDiscount = cartProducts.fold<double>(0, (sum, product) {
      final quantity = cart[product.id] ?? 0;

      if (product.oldPrice != null && product.oldPrice! > product.price) {
        return sum + (product.oldPrice! - product.price) * quantity;
      }

      return sum;
    });

    if (cartProducts.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(30),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(25),
                decoration: const BoxDecoration(
                  color: Color(0xFFECE5DC),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.shopping_bag_outlined,
                  size: 55,
                  color: Color(0xFF88715E),
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'Sepetin henüz boş',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF493B32),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Kendine güzel bir bakım rutini oluşturmak için ürünleri keşfet.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.6,
                  color: Color(0xFF88715E),
                ),
              ),
              const SizedBox(height: 25),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: onExplore,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF77604D),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('ALIŞVERİŞE BAŞLA'),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
            children: [
              const Text(
                'Sepetim',
                style: TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF493B32),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${cart.values.fold(0, (a, b) => a + b)} ürün sepetinde',
                style: const TextStyle(fontSize: 12, color: Color(0xFF9A8471)),
              ),
              const SizedBox(height: 22),

              ...cartProducts.map((product) {
                final quantity = cart[product.id] ?? 0;
                final hasDiscount =
                    product.oldPrice != null &&
                    product.oldPrice! > product.price;

                return Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: const Color(0xFFEAE3DA)),
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(11),
                        child: Image.asset(
                          product.image,
                          width: 85,
                          height: 100,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              width: 85,
                              height: 100,
                              color: const Color(0xFFECE5DC),
                              child: const Icon(
                                Icons.spa_outlined,
                                color: Color(0xFFAA9580),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              product.category.toUpperCase(),
                              style: const TextStyle(
                                fontSize: 9,
                                letterSpacing: 1,
                                color: Color(0xFFAA9580),
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              product.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF493B32),
                              ),
                            ),
                            const SizedBox(height: 7),

                            if (hasDiscount) ...[
                              Row(
                                children: [
                                  Text(
                                    '${product.oldPrice!.toStringAsFixed(0)} TL',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Color(0xFFAA9580),
                                      decoration: TextDecoration.lineThrough,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF7E8E2),
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                    child: Text(
                                      '%${product.discountPercentage ?? 0} İNDİRİM',
                                      style: const TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFFAA7567),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                            ],

                            Text(
                              '${product.price.toStringAsFixed(0)} TL',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF77604D),
                              ),
                            ),
                            const SizedBox(height: 9),

                            Row(
                              children: [
                                _quantityButton(
                                  icon: Icons.remove,
                                  onTap: () => onDecrease(product.id),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 13,
                                  ),
                                  child: Text(
                                    '$quantity',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF493B32),
                                    ),
                                  ),
                                ),
                                _quantityButton(
                                  icon: Icons.add,
                                  onTap: () => onIncrease(product.id),
                                ),
                                const Spacer(),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () => onRemove(product.id),
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Color(0xFFAA7567),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),

        Container(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Color(0xFFE5DCD2))),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1ECE5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        total >= freeShippingLimit
                            ? 'Ücretsiz kargo kazandınız!'
                            : '${remainingForFreeShipping.toStringAsFixed(0)} TL daha alışveriş yap, kargo bedava!',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF77604D),
                        ),
                      ),
                      const SizedBox(height: 10),
                      LinearProgressIndicator(
                        value: shippingProgress,
                        backgroundColor: const Color(0xFFE1D7CB),
                        color: const Color(0xFF77604D),
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Ara Toplam',
                      style: TextStyle(fontSize: 14, color: Color(0xFF88715E)),
                    ),
                    Text(
                      '${total.toStringAsFixed(0)} TL',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF493B32),
                      ),
                    ),
                  ],
                ),

                if (totalDiscount > 0) ...[
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Toplam İndirim',
                        style: TextStyle(
                          fontSize: 14,
                          color: Color(0xFF68856B),
                        ),
                      ),
                      Text(
                        '-${totalDiscount.toStringAsFixed(0)} TL',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF68856B),
                        ),
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: 14),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Kargo Ücreti',
                      style: TextStyle(fontSize: 14, color: Color(0xFF88715E)),
                    ),
                    Text(
                      currentShipping == 0
                          ? 'ÜCRETSİZ'
                          : '${currentShipping.toStringAsFixed(0)} TL',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: currentShipping == 0
                            ? const Color(0xFF68856B)
                            : const Color(0xFF493B32),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Genel Toplam',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF493B32),
                      ),
                    ),
                    Text(
                      '${grandTotal.toStringAsFixed(0)} TL',
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF77604D),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: onCheckout,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF77604D),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      'ALIŞVERİŞİ TAMAMLA',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _quantityButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: const Color(0xFFF2EEE8),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 16, color: const Color(0xFF77604D)),
      ),
    );
  }
}

// Profil ekranı
class ProfilePage extends StatefulWidget {
  final VoidCallback onFavorites;
  final VoidCallback onCart;
  final List<Map<String, dynamic>> orders;

  const ProfilePage({
    super.key,
    required this.onFavorites,
    required this.onCart,
    required this.orders,
  });
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();
  final addressController = TextEditingController();

  final ImagePicker imagePicker = ImagePicker();

  String? avatarPath;
  bool isLoaded = false;

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  Future<void> loadProfile() async {
    final prefs = await SharedPreferences.getInstance();

    nameController.text = prefs.getString('velora_name') ?? '';
    emailController.text = prefs.getString('velora_email') ?? '';
    phoneController.text = prefs.getString('velora_phone') ?? '';
    addressController.text = prefs.getString('velora_address') ?? '';
    avatarPath = prefs.getString('velora_avatar');

    if (mounted) {
      setState(() {
        isLoaded = true;
      });
    }
  }

  // Galeriden profil fotoğrafı seç ve uygulama klasörüne kaydet
  Future<void> pickProfileImage() async {
    try {
      final XFile? selectedImage = await imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1000,
      );

      if (selectedImage == null) return;

      final directory = await getApplicationDocumentsDirectory();

      final extension = selectedImage.path.contains('.')
          ? selectedImage.path.substring(selectedImage.path.lastIndexOf('.'))
          : '.jpg';

      final savedImage = await File(selectedImage.path)
          .copy('${directory.path}/velora_profile$extension');

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('velora_avatar', savedImage.path);

      if (mounted) {
        setState(() {
          avatarPath = savedImage.path;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profil fotoğrafın güncellendi.'),
            backgroundColor: Color(0xFF77604D),
          ),
        );
      }
    } catch (e) {
      debugPrint('Profil fotoğrafı seçilemedi: $e');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Fotoğraf seçilirken bir hata oluştu.')),
        );
      }
    }
  }

  // Profil fotoğrafını kaldır
  Future<void> removeProfileImage() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('velora_avatar');

    if (avatarPath != null) {
      final file = File(avatarPath!);
      if (await file.exists()) {
        await file.delete();
      }
    }

    if (mounted) {
      setState(() {
        avatarPath = null;
      });
    }
  }

  Future<void> saveProfile() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('velora_name', nameController.text);
    await prefs.setString('velora_email', emailController.text);
    await prefs.setString('velora_phone', phoneController.text);
    await prefs.setString('velora_address', addressController.text);

    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    addressController.dispose();
    super.dispose();
  }

  void editProfile() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: const Color(0xFFFAF8F4),
          title: const Text(
            'Profil Bilgilerim',
            style: TextStyle(color: Color(0xFF493B32)),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _field(nameController, 'Ad Soyad', Icons.person_outline),
                _field(emailController, 'E-posta', Icons.email_outlined),
                _field(phoneController, 'Telefon', Icons.phone_outlined),
                _field(
                  addressController,
                  'Teslimat Adresi',
                  Icons.location_on_outlined,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text(
                'Vazgeç',
                style: TextStyle(color: Color(0xFF88715E)),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                await saveProfile();

                if (!mounted || !dialogContext.mounted) return;

                Navigator.pop(dialogContext);

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Profil bilgileriniz kaydedildi.'),
                    backgroundColor: Color(0xFF77604D),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF77604D),
                foregroundColor: Colors.white,
              ),
              child: const Text('Kaydet'),
            ),
          ],
        );
      },
    );
  }

  Widget _field(TextEditingController controller, String label, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: const Color(0xFF88715E)),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE5DCD2)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE5DCD2)),
          ),
        ),
      ),
    );
  }

  Widget profileOption({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(15),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        leading: Icon(icon, color: const Color(0xFF77604D)),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            color: Color(0xFF493B32),
            fontWeight: FontWeight.w500,
          ),
        ),
        trailing: const Icon(Icons.chevron_right, color: Color(0xFFAA9580)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!isLoaded) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF77604D)),
      );
    }

    final hasAvatar = avatarPath != null && File(avatarPath!).existsSync();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'HESABIM',
            style: TextStyle(
              fontSize: 10,
              letterSpacing: 3,
              color: Color(0xFF9A8471),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Profilim',
            style: TextStyle(
              fontSize: 30,
              color: Color(0xFF493B32),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 25),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: const Color(0xFFE9DFD3),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                GestureDetector(
                  onTap: pickProfileImage,
                  child: Stack(
                    children: [
                      Container(
                        width: 95,
                        height: 95,
                        decoration: const BoxDecoration(
                          color: Color(0xFFFAF8F4),
                          shape: BoxShape.circle,
                        ),
                        child: ClipOval(
                          child: hasAvatar
                              ? Image.file(
                                  File(avatarPath!),
                                  width: 95,
                                  height: 95,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) {
                                    return const Icon(
                                      Icons.person_outline,
                                      size: 52,
                                      color: Color(0xFF88715E),
                                    );
                                  },
                                )
                              : const Icon(
                                  Icons.person_outline,
                                  size: 52,
                                  color: Color(0xFF88715E),
                                ),
                        ),
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.all(7),
                          decoration: const BoxDecoration(
                            color: Color(0xFF77604D),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.camera_alt_outlined,
                            size: 16,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 7),
                const Text(
                  'Fotoğrafı değiştirmek için dokun',
                  style: TextStyle(fontSize: 10, color: Color(0xFF88715E)),
                ),
                if (hasAvatar)
                  TextButton(
                    onPressed: removeProfileImage,
                    child: const Text(
                      'Fotoğrafı kaldır',
                      style: TextStyle(fontSize: 11, color: Color(0xFF9A6255)),
                    ),
                  ),
                const SizedBox(height: 10),
                Text(
                  nameController.text.isEmpty
                      ? 'VELORA Kullanıcısı'
                      : nameController.text,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF493B32),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  emailController.text.isEmpty
                      ? 'Profil bilgilerinizi tamamlayın'
                      : emailController.text,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF88715E),
                  ),
                ),
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  onPressed: editProfile,
                  icon: const Icon(Icons.edit_outlined, size: 17),
                  label: const Text('Profili Düzenle'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF77604D),
                    foregroundColor: Colors.white,
                    elevation: 0,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          const Text(
            'HESAP BİLGİLERİ',
            style: TextStyle(
              fontSize: 11,
              letterSpacing: 2,
              color: Color(0xFF9A8471),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: const Color(0xFFEAE3DA)),
            ),
            child: Column(
              children: [
                profileOption(
                  icon: Icons.person_outline,
                  title: nameController.text.isEmpty
                      ? 'Ad Soyad ekle'
                      : nameController.text,
                  onTap: editProfile,
                ),
                const Divider(height: 1, color: Color(0xFFEAE3DA)),
                profileOption(
                  icon: Icons.phone_outlined,
                  title: phoneController.text.isEmpty
                      ? 'Telefon numarası ekle'
                      : phoneController.text,
                  onTap: editProfile,
                ),
                const Divider(height: 1, color: Color(0xFFEAE3DA)),
                profileOption(
                  icon: Icons.location_on_outlined,
                  title: addressController.text.isEmpty
                      ? 'Teslimat adresi ekle'
                      : 'Teslimat adresim',
                  onTap: editProfile,
                ),
              ],
            ),
          ),
          const SizedBox(height: 25),
          const Text(
            'ALIŞVERİŞLERİM',
            style: TextStyle(
              fontSize: 11,
              letterSpacing: 2,
              color: Color(0xFF9A8471),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: const Color(0xFFEAE3DA)),
            ),
            child: Column(
              children: [
                profileOption(
                  icon: Icons.favorite_border,
                  title: 'Favorilerim',
                  onTap: widget.onFavorites,
                ),
                const Divider(height: 1, color: Color(0xFFEAE3DA)),
                profileOption(
                  icon: Icons.shopping_bag_outlined,
                  title: 'Sepetim',
                  onTap: widget.onCart,
                ),
                const Divider(height: 1, color: Color(0xFFEAE3DA)),
                profileOption(
                  icon: Icons.receipt_long_outlined,
                  title: 'Siparişlerim (${widget.orders.length})',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => OrdersPage(orders: widget.orders),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 25),
          const Text(
            'HAKKINDA',
            style: TextStyle(
              fontSize: 11,
              letterSpacing: 2,
              color: Color(0xFF9A8471),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: const Color(0xFFEAE3DA)),
            ),
            child: profileOption(
              icon: Icons.spa_outlined,
              title: 'VELORA Beauty & Skincare',
              onTap: () {
                showAboutDialog(
                  context: context,
                  applicationName: 'VELORA',
                  applicationVersion: '1.0.0',
                  applicationLegalese: 'Beauty & Skincare Collection',
                );
              },
            ),
          ),
          const SizedBox(height: 30),
          const Center(
            child: Text(
              'VELORA  •  BEAUTY IN EVERY DETAIL',
              style: TextStyle(
                fontSize: 9,
                letterSpacing: 2,
                color: Color(0xFFAA9580),
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class OrdersPage extends StatelessWidget {
  final List<Map<String, dynamic>> orders;

  const OrdersPage({super.key, required this.orders});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF8F4),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFAF8F4),
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'SİPARİŞLERİM',
          style: TextStyle(
            letterSpacing: 3,
            fontSize: 17,
            color: Color(0xFF493B32),
          ),
        ),
      ),
      body: orders.isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.receipt_long_outlined,
                    size: 65,
                    color: Color(0xFFAA9580),
                  ),
                  SizedBox(height: 18),
                  Text(
                    'Henüz siparişiniz bulunmuyor.',
                    style: TextStyle(fontSize: 17, color: Color(0xFF493B32)),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Oluşturduğunuz siparişler burada görünecek.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF88715E)),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(18),
              itemCount: orders.length,
              itemBuilder: (context, index) {
                final order = orders[index];
                final items = (order['items'] as List?) ?? [];

                final date = DateTime.tryParse(order['date']?.toString() ?? '');

                final formattedDate = date == null
                    ? 'Tarih belirtilmemiş'
                    : '${date.day.toString().padLeft(2, '0')}.'
                          '${date.month.toString().padLeft(2, '0')}.'
                          '${date.year}';

                final paymentMethod =
                    order['paymentMethod']?.toString() ?? 'Belirtilmemiş';

                final deliveryAddress =
                    order['deliveryAddress']?.toString() ?? '';

                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(17),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFEAE3DA)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.receipt_long_outlined,
                            color: Color(0xFF77604D),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              order['orderNumber']?.toString() ?? '',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF493B32),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        formattedDate,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF88715E),
                        ),
                      ),
                      const Divider(height: 24),

                      ...items.map((item) {
                        final name = item['name']?.toString() ?? 'Ürün';
                        final quantity = item['quantity'] ?? 1;
                        final price = (item['price'] as num?)?.toDouble() ?? 0;

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 9),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '$name  x$quantity',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF493B32),
                                  ),
                                ),
                              ),
                              Text(
                                '${(price * (quantity as num)).toStringAsFixed(0)} TL',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF77604D),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),

                      const Divider(height: 22),

                      Row(
                        children: [
                          const Icon(
                            Icons.payment_outlined,
                            size: 19,
                            color: Color(0xFF88715E),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'Ödeme Yöntemi',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF88715E),
                            ),
                          ),
                          const Spacer(),
                          Flexible(
                            child: Text(
                              paymentMethod,
                              textAlign: TextAlign.end,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF493B32),
                              ),
                            ),
                          ),
                        ],
                      ),

                      if (deliveryAddress.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 19,
                              color: Color(0xFF88715E),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'Teslimat Adresi',
                              style: TextStyle(
                                fontSize: 12,
                                color: Color(0xFF88715E),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Padding(
                          padding: const EdgeInsets.only(left: 27),
                          child: Text(
                            deliveryAddress,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF493B32),
                            ),
                          ),
                        ),
                      ],

                      const Divider(height: 24),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Sipariş Durumu',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF88715E),
                            ),
                          ),
                          Text(
                            order['status']?.toString() ?? 'Sipariş alındı',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF68856B),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Genel Toplam',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF493B32),
                            ),
                          ),
                          Text(
                            '${(order['total'] as num?)?.toStringAsFixed(0) ?? '0'} TL',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF77604D),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

class CheckoutDetails {
  final String name;
  final String phone;
  final String address;

  const CheckoutDetails({
    required this.name,
    required this.phone,
    required this.address,
  });
}

class CheckoutAddressPage extends StatefulWidget {
  final String initialName;
  final String initialPhone;
  final String initialAddress;

  const CheckoutAddressPage({
    super.key,
    required this.initialName,
    required this.initialPhone,
    required this.initialAddress,
  });

  @override
  State<CheckoutAddressPage> createState() => _CheckoutAddressPageState();
}

class _CheckoutAddressPageState extends State<CheckoutAddressPage> {
  final formKey = GlobalKey<FormState>();

  late final TextEditingController nameController;
  late final TextEditingController phoneController;
  late final TextEditingController addressController;

  @override
  void initState() {
    super.initState();

    nameController = TextEditingController(text: widget.initialName);
    phoneController = TextEditingController(text: widget.initialPhone);
    addressController = TextEditingController(text: widget.initialAddress);
  }

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    addressController.dispose();
    super.dispose();
  }

  InputDecoration fieldDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: const Color(0xFF88715E)),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Color(0xFFE5DCD2)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Color(0xFFE5DCD2)),
      ),
    );
  }

  void continueToPayment() {
    if (!formKey.currentState!.validate()) return;

    Navigator.pop(
      context,
      CheckoutDetails(
        name: nameController.text.trim(),
        phone: phoneController.text.trim(),
        address: addressController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF8F4),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFAF8F4),
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'TESLİMAT BİLGİLERİ',
          style: TextStyle(
            fontSize: 16,
            letterSpacing: 2,
            color: Color(0xFF493B32),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Siparişin nereye gönderilsin?',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF493B32),
                ),
              ),
              const SizedBox(height: 9),
              const Text(
                'Teslimat bilgilerini kontrol et ve devam et.',
                style: TextStyle(fontSize: 13, color: Color(0xFF88715E)),
              ),
              const SizedBox(height: 28),
              TextFormField(
                controller: nameController,
                decoration: fieldDecoration('Ad Soyad', Icons.person_outline),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Ad soyad alanı zorunludur.'
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: fieldDecoration(
                  'Telefon Numarası',
                  Icons.phone_outlined,
                ),
                validator: (value) => value == null || value.trim().length < 10
                    ? 'Geçerli bir telefon numarası girin.'
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: addressController,
                minLines: 3,
                maxLines: 5,
                decoration: fieldDecoration(
                  'Açık Teslimat Adresi',
                  Icons.location_on_outlined,
                ),
                validator: (value) => value == null || value.trim().length < 10
                    ? 'Lütfen açık adresinizi girin.'
                    : null,
              ),
              const SizedBox(height: 25),
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: const Color(0xFFECE5DC),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.local_shipping_outlined,
                      color: Color(0xFF77604D),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '1500 TL ve üzeri alışverişlerde kargo ücretsizdir.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF493B32),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                height: 53,
                child: ElevatedButton(
                  onPressed: continueToPayment,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF77604D),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  child: const Text(
                    'ÖDEMEYE DEVAM ET',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DemoPaymentPage extends StatefulWidget {
  const DemoPaymentPage({super.key});

  @override
  State<DemoPaymentPage> createState() => _DemoPaymentPageState();
}

class _DemoPaymentPageState extends State<DemoPaymentPage> {
  String selectedMethod = 'Kart ile ödeme (demo)';

  final _formKey = GlobalKey<FormState>();
  final cardNameController = TextEditingController();
  final cardNumberController = TextEditingController();
  final expiryController = TextEditingController();
  final cvvController = TextEditingController();

  @override
  void dispose() {
    cardNameController.dispose();
    cardNumberController.dispose();
    expiryController.dispose();
    cvvController.dispose();
    super.dispose();
  }

  Widget _paymentOption({
    required String title,
    required String subtitle,
    required String value,
    required IconData icon,
  }) {
    final isSelected = selectedMethod == value;

    return GestureDetector(
      onTap: () {
        setState(() {
          selectedMethod = value;
        });
      },
      child: Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFECE5DC) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF77604D)
                : const Color(0xFFEAE3DA),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF77604D), size: 27),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF493B32),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF88715E),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: const Color(0xFF77604D),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cardField({
    required String label,
    required TextEditingController controller,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
    int? maxLength,
    bool obscureText = false,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF493B32),
            ),
          ),
          const SizedBox(height: 7),
          TextFormField(
            controller: controller,
            keyboardType: keyboardType,
            maxLength: maxLength,
            obscureText: obscureText,
            validator: validator,
            decoration: InputDecoration(
              hintText: hint,
              counterText: '',
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 15,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(color: Color(0xFFEAE3DA)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(color: Color(0xFF77604D)),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(color: Colors.red),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(color: Colors.red),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmPayment() {
    if (selectedMethod == 'Kart ile ödeme (demo)') {
      if (!_formKey.currentState!.validate()) {
        return;
      }
    }

    // Kart bilgileri hiçbir yere kaydedilmez.
    Navigator.pop(context, selectedMethod);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF8F4),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFAF8F4),
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'ÖDEME YÖNTEMİ',
          style: TextStyle(
            fontSize: 16,
            letterSpacing: 2,
            color: Color(0xFF493B32),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Nasıl ödemek istersin?',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w500,
                color: Color(0xFF493B32),
              ),
            ),
            const SizedBox(height: 9),
            const Text(
              'Proje gösterimi için demo ödeme seçenekleri.',
              style: TextStyle(fontSize: 13, color: Color(0xFF88715E)),
            ),
            const SizedBox(height: 25),

            _paymentOption(
              title: 'Kart ile ödeme',
              subtitle: 'Demo kart ödemesi',
              value: 'Kart ile ödeme (demo)',
              icon: Icons.credit_card_outlined,
            ),
            const SizedBox(height: 14),
            _paymentOption(
              title: 'Kapıda ödeme',
              subtitle: 'Teslimat sırasında ödeme (demo)',
              value: 'Kapıda ödeme (demo)',
              icon: Icons.local_shipping_outlined,
            ),

            if (selectedMethod == 'Kart ile ödeme (demo)') ...[
              const SizedBox(height: 25),
              const Text(
                'Kart Bilgileri',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF493B32),
                ),
              ),
              const SizedBox(height: 7),
              const Text(
                'Bu alanlar yalnızca demo amaçlıdır. Gerçek kart bilgilerinizi girmeyin.',
                style: TextStyle(
                  fontSize: 12,
                  height: 1.5,
                  color: Color(0xFF88715E),
                ),
              ),
              const SizedBox(height: 18),

              Form(
                key: _formKey,
                child: Column(
                  children: [
                    _cardField(
                      label: 'Kart Üzerindeki İsim',
                      controller: cardNameController,
                      hint: 'Örn. ELIF GOREGEN',
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Kart üzerindeki ismi girin.';
                        }
                        return null;
                      },
                    ),
                    _cardField(
                      label: 'Kart Numarası',
                      controller: cardNumberController,
                      hint: '0000 0000 0000 0000',
                      keyboardType: TextInputType.number,
                      maxLength: 19,
                      validator: (value) {
                        final number = (value ?? '').replaceAll(' ', '');
                        if (number.length != 16 ||
                            int.tryParse(number) == null) {
                          return '16 haneli demo kart numarası girin.';
                        }
                        return null;
                      },
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: _cardField(
                            label: 'Son Kullanma Tarihi',
                            controller: expiryController,
                            hint: 'AA/YY',
                            keyboardType: TextInputType.datetime,
                            maxLength: 5,
                            validator: (value) {
                              if (value == null ||
                                  !RegExp(r'^(0[1-9]|1[0-2])\/\d{2}$')
                                      .hasMatch(value)) {
                                return 'AA/YY girin.';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: _cardField(
                            label: 'CVV',
                            controller: cvvController,
                            hint: '123',
                            keyboardType: TextInputType.number,
                            maxLength: 3,
                            obscureText: true,
                            validator: (value) {
                              if (value == null ||
                                  !RegExp(r'^\d{3}$').hasMatch(value)) {
                                return '3 haneli CVV girin.';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 15),
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: const Color(0xFFECE5DC),
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, color: Color(0xFF77604D)),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Bu uygulama bir katalog ve demo projesidir. '
                      'Gerçek ödeme alınmaz. Kart bilgileri saklanmaz.',
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.5,
                        color: Color(0xFF493B32),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            SizedBox(
              width: double.infinity,
              height: 53,
              child: ElevatedButton(
                onPressed: _confirmPayment,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF77604D),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
                child: const Text(
                  'SİPARİŞİ ONAYLA',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
