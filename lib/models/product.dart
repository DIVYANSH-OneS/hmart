enum ProductCategory {
  maggiNoodles('maggi_noodles', 'Maggi & Noodles'),
  snacks('snacks', 'Snacks ₹10+'),
  biscuits('biscuits', 'Biscuits'),
  hostelEssentials('hostel_essentials', 'Hostel Essentials');

  const ProductCategory(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static ProductCategory fromString(String value) {
    for (final category in ProductCategory.values) {
      if (category.dbValue == value || category.label == value) {
        return category;
      }
    }
    return ProductCategory.snacks;
  }
}

enum StockStatus {
  inStock('in_stock', 'Ready Now'),
  midWeek('mid_week', 'Mid-Week Restock'),
  soldOut('sold_out', 'Sold Out');

  const StockStatus(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static StockStatus fromString(String value) {
    for (final status in StockStatus.values) {
      if (status.dbValue == value || status.label == value) {
        return status;
      }
    }
    return StockStatus.inStock;
  }
}

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.packLabel,
    required this.category,
    required this.buyCost,
    required this.sellPrice,
    required this.status,
    required this.buyQty,
    this.emoji = '📦',
    this.sortOrder = 0,
  });

  final String id;
  final String name;
  final String packLabel;
  final ProductCategory category;

  /// Wholesale cost per unit. Strictly restricted to Owner Admin views.
  final double buyCost;

  /// Customer retail price per unit.
  final double sellPrice;

  final StockStatus status;

  /// Planned/stocked quantity for wholesale procurement & KPI tracking.
  final int buyQty;

  final String emoji;
  final int sortOrder;

  bool get isOrderable => status != StockStatus.soldOut;

  // Owner-only financial metrics
  double get totalBuyCost => buyCost * buyQty;
  double get totalSellValue => sellPrice * buyQty;
  double get unitProfit => sellPrice - buyCost;
  double get totalProfit => totalSellValue - totalBuyCost;
  double get marginPercent =>
      sellPrice > 0 ? ((sellPrice - buyCost) / sellPrice) * 100 : 0;

  Product copyWith({
    String? id,
    String? name,
    String? packLabel,
    ProductCategory? category,
    double? buyCost,
    double? sellPrice,
    StockStatus? status,
    int? buyQty,
    String? emoji,
    int? sortOrder,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      packLabel: packLabel ?? this.packLabel,
      category: category ?? this.category,
      buyCost: buyCost ?? this.buyCost,
      sellPrice: sellPrice ?? this.sellPrice,
      status: status ?? this.status,
      buyQty: buyQty ?? this.buyQty,
      emoji: emoji ?? this.emoji,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'pack_label': packLabel,
      'category': category.dbValue,
      'buy_cost': buyCost,
      'sell_price': sellPrice,
      'stock_status': status.dbValue,
      'buy_qty': buyQty,
      'emoji': emoji,
      'sort_order': sortOrder,
    };
  }

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'] as String,
      name: json['name'] as String,
      packLabel: json['pack_label'] as String? ?? '',
      category: ProductCategory.fromString(json['category'] as String? ?? ''),
      buyCost: _toDouble(json['buy_cost']),
      sellPrice: _toDouble(json['sell_price']),
      status: StockStatus.fromString(json['stock_status'] as String? ?? ''),
      buyQty: _toInt(json['buy_qty']),
      emoji: json['emoji'] as String? ?? '📦',
      sortOrder: _toInt(json['sort_order']),
    );
  }

  static double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }
}
