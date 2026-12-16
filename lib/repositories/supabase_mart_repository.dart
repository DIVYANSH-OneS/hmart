import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/seed_catalog.dart';
import '../models/hostel_order.dart';
import '../models/product.dart';
import 'mart_repository.dart';

/// Live Supabase repository with Realtime stream sync across all APKs.
class SupabaseMartRepository implements MartRepository {
  SupabaseMartRepository(this._client);

  final SupabaseClient _client;
  bool _seededChecked = false;

  @override
  bool get isCloudSynced => true;

  Future<void> ensureSeeded() async {
    if (_seededChecked) return;
    _seededChecked = true;
    try {
      final existing = await _client.from('products').select('id').limit(1);
      if (existing.isEmpty) {
        final seedRows = buildSeedCatalog().map((p) => p.toJson()).toList();
        await _client.from('products').upsert(seedRows, onConflict: 'id');
      }
    } catch (_) {
      // Allow app to keep listening to stream even if seed check fails transiently.
      _seededChecked = false;
    }
  }

  @override
  Stream<List<Product>> watchProducts() {
    ensureSeeded();
    return _client
        .from('products')
        .stream(primaryKey: ['id'])
        .order('sort_order', ascending: true)
        .map((rows) => rows.map(Product.fromJson).toList());
  }

  @override
  Stream<List<HostelOrder>> watchOrders() {
    return _client
        .from('orders')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .map((rows) => rows.map(HostelOrder.fromJson).toList());
  }

  @override
  Future<void> upsertProduct(Product product) async {
    await _client.from('products').upsert(product.toJson(), onConflict: 'id');
  }

  @override
  Future<void> deleteProduct(String productId) async {
    await _client.from('products').delete().eq('id', productId);
  }

  @override
  Future<void> updateProductStatus(String productId, StockStatus status) async {
    await _client
        .from('products')
        .update({'stock_status': status.dbValue}).eq('id', productId);
  }

  @override
  Future<void> placeOrder(HostelOrder order) async {
    await _client.from('orders').insert(order.toJson());
  }

  @override
  Future<void> toggleOrderStatus(String orderId, OrderStatus status) async {
    await _client
        .from('orders')
        .update({'status': status.dbValue}).eq('id', orderId);
  }

  @override
  Future<void> resetToSeedCatalog() async {
    final seedRows = buildSeedCatalog().map((p) => p.toJson()).toList();
    await _client.from('products').upsert(seedRows, onConflict: 'id');
  }

  @override
  void dispose() {
    // Supabase streams are managed by SupabaseClient lifecycle.
  }
}
