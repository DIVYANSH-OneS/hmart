import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/app_config.dart';
import '../models/cart_item.dart';
import '../models/hostel_order.dart';
import '../models/product.dart';
import '../repositories/mart_repository.dart';

enum StoreFilter {
  all('All'),
  midWeek('Mid-Week Restock'),
  maggiNoodles('Maggi & Noodles'),
  snacks('Snacks ₹10+'),
  biscuits('Biscuits'),
  hostelEssentials('Hostel Essentials');

  const StoreFilter(this.label);

  final String label;
}

class MartStore extends ChangeNotifier {
  MartStore({
    required MartRepository repository,
    SharedPreferences? prefs,
  })  : _repository = repository,
        _prefs = prefs {
    _loadSavedCartAndProfile();
    _productsSub = _repository.watchProducts().listen(
      (items) {
        if (_isDisposed) return;
        _products = items;
        _isLoading = false;
        _syncError = null;
        _reconcileCartWithCatalog();
        notifyListeners();
      },
      onError: (Object error) {
        if (_isDisposed) return;
        _isLoading = false;
        _syncError = error.toString();
        notifyListeners();
      },
    );

    _ordersSub = _repository.watchOrders().listen(
      (items) {
        if (_isDisposed) return;
        _orders = items;
        notifyListeners();
      },
      onError: (_) {
        // Orders stream errors should not break customer storefront browsing.
      },
    );
  }

  static const String _cartPrefsKey = 'petpooja_cart_v1';
  static const String _studentNameKey = 'petpooja_student_name';
  static const String _studentBlockKey = 'petpooja_student_block';
  static const String _studentRoomKey = 'petpooja_student_room';

  final MartRepository _repository;
  final SharedPreferences? _prefs;

  StreamSubscription<List<Product>>? _productsSub;
  StreamSubscription<List<HostelOrder>>? _ordersSub;

  List<Product> _products = [];
  List<HostelOrder> _orders = [];
  final Map<String, int> _cartQuantities = {};

  StoreFilter _activeFilter = StoreFilter.all;
  String _searchQuery = '';
  bool _isLoading = true;
  String? _syncError;

  String _savedStudentName = '';
  String _savedBlock = AppConfig.hostelBlocks.first;
  String _savedRoomNumber = '';
  bool _isDisposed = false;

  bool get isCloudSynced => _repository.isCloudSynced;
  bool get isLoading => _isLoading;
  String? get syncError => _syncError;

  List<Product> get allProducts => List.unmodifiable(_products);
  List<HostelOrder> get orders => List.unmodifiable(_orders);

  StoreFilter get activeFilter => _activeFilter;
  String get searchQuery => _searchQuery;

  String get savedStudentName => _savedStudentName;
  String get savedBlock => _savedBlock;
  String get savedRoomNumber => _savedRoomNumber;

  List<Product> get filteredProducts {
    final query = _searchQuery.trim().toLowerCase();
    return _products.where((product) {
      final matchesFilter = switch (_activeFilter) {
        StoreFilter.all => true,
        StoreFilter.midWeek => product.status == StockStatus.midWeek,
        StoreFilter.maggiNoodles =>
          product.category == ProductCategory.maggiNoodles,
        StoreFilter.snacks => product.category == ProductCategory.snacks,
        StoreFilter.biscuits => product.category == ProductCategory.biscuits,
        StoreFilter.hostelEssentials =>
          product.category == ProductCategory.hostelEssentials,
      };
      if (!matchesFilter) return false;
      if (query.isEmpty) return true;
      return product.name.toLowerCase().contains(query) ||
          product.packLabel.toLowerCase().contains(query) ||
          product.category.label.toLowerCase().contains(query);
    }).toList();
  }

  List<CartItem> get cartItems {
    final productMap = {for (final p in _products) p.id: p};
    final items = <CartItem>[];
    for (final entry in _cartQuantities.entries) {
      final product = productMap[entry.key];
      if (product != null && product.isOrderable && entry.value > 0) {
        items.add(CartItem(product: product, quantity: entry.value));
      }
    }
    return items;
  }

  int quantityInCart(String productId) => _cartQuantities[productId] ?? 0;

  int get totalCartCount =>
      cartItems.fold<int>(0, (sum, item) => sum + item.quantity);

  double get cartSubtotal =>
      cartItems.fold<double>(0.0, (sum, item) => sum + item.lineTotal);

  double get deliveryFee => AppConfig.calculateDeliveryFee(cartSubtotal);

  double get totalPayable => cartSubtotal + deliveryFee;

  double get amountForFreeDelivery {
    if (cartSubtotal <= 0) return AppConfig.freeDeliveryThreshold;
    final remaining = AppConfig.freeDeliveryThreshold - cartSubtotal;
    return remaining > 0 ? remaining : 0;
  }

  // Owner KPI aggregations
  double get totalWholesaleBuyCost =>
      _products.fold<double>(0.0, (sum, p) => sum + p.totalBuyCost);

  double get totalExpectedSellValue =>
      _products.fold<double>(0.0, (sum, p) => sum + p.totalSellValue);

  double get totalEstimatedGrossProfit =>
      totalExpectedSellValue - totalWholesaleBuyCost;

  double get overallMarginPercent => totalExpectedSellValue > 0
      ? (totalEstimatedGrossProfit / totalExpectedSellValue) * 100
      : 0;

  int get pendingOrdersCount =>
      _orders.where((o) => o.status == OrderStatus.pending).length;

  void setFilter(StoreFilter filter) {
    if (_activeFilter == filter) return;
    _activeFilter = filter;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  void addToCart(Product product) {
    if (!product.isOrderable) return;
    _cartQuantities[product.id] = (_cartQuantities[product.id] ?? 0) + 1;
    _persistCart();
    notifyListeners();
  }

  void decrementFromCart(String productId) {
    final current = _cartQuantities[productId] ?? 0;
    if (current <= 1) {
      _cartQuantities.remove(productId);
    } else {
      _cartQuantities[productId] = current - 1;
    }
    _persistCart();
    notifyListeners();
  }

  void clearCart() {
    _cartQuantities.clear();
    _persistCart();
    notifyListeners();
  }

  Future<HostelOrder> createAndSaveOrder({
    required String studentName,
    required String block,
    required String roomNumber,
    String? note,
  }) async {
    final items = cartItems;
    if (items.isEmpty) {
      throw StateError('Cannot place an order with an empty cart.');
    }
    final subtotal = cartSubtotal;
    final fee = AppConfig.calculateDeliveryFee(subtotal);
    final total = subtotal + fee;

    final now = DateTime.now();
    final orderId =
        'PP-${now.millisecondsSinceEpoch.toString().substring(7)}';

    final order = HostelOrder(
      id: orderId,
      studentName: studentName.trim(),
      block: block,
      roomNumber: roomNumber.trim(),
      note: (note != null && note.trim().isNotEmpty) ? note.trim() : null,
      items: items
          .map(
            (item) => OrderLineItem(
              productId: item.product.id,
              name: item.product.name,
              packLabel: item.product.packLabel,
              unitPrice: item.product.sellPrice,
              quantity: item.quantity,
              isMidWeekRestock: item.isMidWeekRestock,
            ),
          )
          .toList(),
      subtotal: subtotal,
      deliveryFee: fee,
      total: total,
      status: OrderStatus.pending,
      createdAt: now,
    );

    await _repository.placeOrder(order);
    await _saveStudentProfile(
      studentName: order.studentName,
      block: order.block,
      roomNumber: order.roomNumber,
    );
    clearCart();
    return order;
  }

  Future<void> upsertProduct(Product product) =>
      _repository.upsertProduct(product);

  Future<void> deleteProduct(String productId) =>
      _repository.deleteProduct(productId);

  Future<void> updateProductStatus(String productId, StockStatus status) =>
      _repository.updateProductStatus(productId, status);

  Future<void> toggleOrderStatus(String orderId, OrderStatus newStatus) =>
      _repository.toggleOrderStatus(orderId, newStatus);

  Future<void> resetToSeedCatalog() => _repository.resetToSeedCatalog();

  void _reconcileCartWithCatalog() {
    if (_products.isEmpty || _cartQuantities.isEmpty) return;
    final byId = {for (final p in _products) p.id: p};
    var changed = false;
    _cartQuantities.removeWhere((productId, _) {
      final product = byId[productId];
      final shouldRemove = product == null || !product.isOrderable;
      if (shouldRemove) changed = true;
      return shouldRemove;
    });
    if (changed) {
      _persistCart();
    }
  }

  void _loadSavedCartAndProfile() {
    final prefs = _prefs;
    if (prefs == null) return;
    _savedStudentName = prefs.getString(_studentNameKey) ?? '';
    final block = prefs.getString(_studentBlockKey);
    if (block != null && AppConfig.hostelBlocks.contains(block)) {
      _savedBlock = block;
    }
    _savedRoomNumber = prefs.getString(_studentRoomKey) ?? '';

    final rawCart = prefs.getString(_cartPrefsKey);
    if (rawCart != null && rawCart.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawCart) as Map<String, dynamic>;
        for (final entry in decoded.entries) {
          final qty = (entry.value as num?)?.toInt() ?? 0;
          if (qty > 0) {
            _cartQuantities[entry.key] = qty;
          }
        }
      } catch (_) {
        // Ignore corrupt saved cart.
      }
    }
  }

  Future<void> _persistCart() async {
    final prefs = _prefs;
    if (prefs == null) return;
    await prefs.setString(_cartPrefsKey, jsonEncode(_cartQuantities));
  }

  Future<void> _saveStudentProfile({
    required String studentName,
    required String block,
    required String roomNumber,
  }) async {
    _savedStudentName = studentName;
    _savedBlock = block;
    _savedRoomNumber = roomNumber;
    final prefs = _prefs;
    if (prefs == null) return;
    await prefs.setString(_studentNameKey, studentName);
    await prefs.setString(_studentBlockKey, block);
    await prefs.setString(_studentRoomKey, roomNumber);
  }

  @override
  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    _productsSub?.cancel();
    _ordersSub?.cancel();
    _repository.dispose();
    super.dispose();
  }
}
