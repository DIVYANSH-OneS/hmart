import '../models/hostel_order.dart';
import '../models/product.dart';

abstract class MartRepository {
  bool get isCloudSynced;

  Stream<List<Product>> watchProducts();
  Stream<List<HostelOrder>> watchOrders();

  Future<void> upsertProduct(Product product);
  Future<void> deleteProduct(String productId);
  Future<void> updateProductStatus(String productId, StockStatus status);

  Future<void> placeOrder(HostelOrder order);
  Future<void> toggleOrderStatus(String orderId, OrderStatus status);

  Future<void> resetToSeedCatalog();
  void dispose();
}
