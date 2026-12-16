import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../data/seed_catalog.dart';
import '../models/hostel_order.dart';
import '../models/product.dart';
import 'mart_repository.dart';

/// Offline/in-memory repository backed optionally by [SharedPreferences].
/// Used automatically when Supabase credentials are not configured so the app
/// works immediately out of the box.
class LocalMartRepository implements MartRepository {
  LocalMartRepository({
    SharedPreferences? prefs,
    List<Product>? initialProducts,
    List<HostelOrder>? initialOrders,
  })  : _prefs = prefs,
        _products = List<Product>.from(
          initialProducts ?? _loadInitialProducts(prefs),
        ),
        _orders = List<HostelOrder>.from(
          initialOrders ?? _loadInitialOrders(prefs),
        );

  static const String _productsKey = 'petpooja_local_products_v1';
  static const String _ordersKey = 'petpooja_local_orders_v1';

  final SharedPreferences? _prefs;
  final List<Product> _products;
  final List<HostelOrder> _orders;

  final _productsController = StreamController<List<Product>>.broadcast();
  final _ordersController = StreamController<List<HostelOrder>>.broadcast();

  static List<Product> _loadInitialProducts(SharedPreferences? prefs) {
    final raw = prefs?.getString(_productsKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        if (decoded.isNotEmpty) {
          return decoded
              .map((e) => Product.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList();
        }
      } catch (_) {
        // Fall through to seed catalog if stored JSON is corrupt.
      }
    }
    return buildSeedCatalog();
  }

  static List<HostelOrder> _loadInitialOrders(SharedPreferences? prefs) {
    final raw = prefs?.getString(_ordersKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        return decoded
            .map(
              (e) => HostelOrder.fromJson(Map<String, dynamic>.from(e as Map)),
            )
            .toList();
      } catch (_) {
        return [];
      }
    }
    return [];
  }

  Future<void> _persistProducts() async {
    final prefs = _prefs;
    if (prefs == null) return;
    final encoded = jsonEncode(_products.map((p) => p.toJson()).toList());
    await prefs.setString(_productsKey, encoded);
  }

  Future<void> _persistOrders() async {
    final prefs = _prefs;
    if (prefs == null) return;
    final encoded = jsonEncode(_orders.map((o) => o.toJson()).toList());
    await prefs.setString(_ordersKey, encoded);
  }

  void _emitProducts() {
    _products.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    if (!_productsController.isClosed) {
      _productsController.add(List<Product>.unmodifiable(_products));
    }
  }

  void _emitOrders() {
    _orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    if (!_ordersController.isClosed) {
      _ordersController.add(List<HostelOrder>.unmodifiable(_orders));
    }
  }

  @override
  bool get isCloudSynced => false;

  @override
  Stream<List<Product>> watchProducts() async* {
    _products.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    yield List<Product>.unmodifiable(_products);
    yield* _productsController.stream;
  }

  @override
  Stream<List<HostelOrder>> watchOrders() async* {
    _orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    yield List<HostelOrder>.unmodifiable(_orders);
    yield* _ordersController.stream;
  }

  @override
  Future<void> upsertProduct(Product product) async {
    final index = _products.indexWhere((p) => p.id == product.id);
    if (index >= 0) {
      _products[index] = product;
    } else {
      final nextOrder = _products.isEmpty
          ? 1
          : _products.map((p) => p.sortOrder).reduce((a, b) => a > b ? a : b) +
              1;
      _products.add(
        product.sortOrder == 0
            ? product.copyWith(sortOrder: nextOrder)
            : product,
      );
    }
    _emitProducts();
    await _persistProducts();
  }

  @override
  Future<void> deleteProduct(String productId) async {
    _products.removeWhere((p) => p.id == productId);
    _emitProducts();
    await _persistProducts();
  }

  @override
  Future<void> updateProductStatus(String productId, StockStatus status) async {
    final index = _products.indexWhere((p) => p.id == productId);
    if (index < 0) return;
    _products[index] = _products[index].copyWith(status: status);
    _emitProducts();
    await _persistProducts();
  }

  @override
  Future<void> placeOrder(HostelOrder order) async {
    _orders.insert(0, order);
    _emitOrders();
    await _persistOrders();
  }

  @override
  Future<void> toggleOrderStatus(String orderId, OrderStatus status) async {
    final index = _orders.indexWhere((o) => o.id == orderId);
    if (index < 0) return;
    _orders[index] = _orders[index].copyWith(status: status);
    _emitOrders();
    await _persistOrders();
  }

  @override
  Future<void> resetToSeedCatalog() async {
    _products
      ..clear()
      ..addAll(buildSeedCatalog());
    _emitProducts();
    await _persistProducts();
  }

  @override
  void dispose() {
    _productsController.close();
    _ordersController.close();
  }
}
