enum OrderStatus {
  pending('pending', 'Pending'),
  delivered('delivered', 'Delivered');

  const OrderStatus(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static OrderStatus fromString(String value) {
    for (final status in OrderStatus.values) {
      if (status.dbValue == value || status.label == value) {
        return status;
      }
    }
    return OrderStatus.pending;
  }
}

class OrderLineItem {
  const OrderLineItem({
    required this.productId,
    required this.name,
    required this.packLabel,
    required this.unitPrice,
    required this.quantity,
    required this.isMidWeekRestock,
  });

  final String productId;
  final String name;
  final String packLabel;
  final double unitPrice;
  final int quantity;
  final bool isMidWeekRestock;

  double get lineTotal => unitPrice * quantity;

  Map<String, dynamic> toJson() {
    return {
      'product_id': productId,
      'name': name,
      'pack_label': packLabel,
      'unit_price': unitPrice,
      'quantity': quantity,
      'is_mid_week_restock': isMidWeekRestock,
    };
  }

  factory OrderLineItem.fromJson(Map<String, dynamic> json) {
    return OrderLineItem(
      productId: json['product_id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      packLabel: json['pack_label'] as String? ?? '',
      unitPrice: (json['unit_price'] as num?)?.toDouble() ?? 0.0,
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      isMidWeekRestock: json['is_mid_week_restock'] as bool? ?? false,
    );
  }
}

class HostelOrder {
  const HostelOrder({
    required this.id,
    required this.studentName,
    required this.block,
    required this.roomNumber,
    required this.items,
    required this.subtotal,
    required this.deliveryFee,
    required this.total,
    required this.status,
    required this.createdAt,
    this.note,
  });

  final String id;
  final String studentName;
  final String block;
  final String roomNumber;
  final String? note;
  final List<OrderLineItem> items;
  final double subtotal;
  final double deliveryFee;
  final double total;
  final OrderStatus status;
  final DateTime createdAt;

  HostelOrder copyWith({
    OrderStatus? status,
  }) {
    return HostelOrder(
      id: id,
      studentName: studentName,
      block: block,
      roomNumber: roomNumber,
      note: note,
      items: items,
      subtotal: subtotal,
      deliveryFee: deliveryFee,
      total: total,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'student_name': studentName,
      'block': block,
      'room_number': roomNumber,
      'note': note,
      'items': items.map((item) => item.toJson()).toList(),
      'subtotal': subtotal,
      'delivery_fee': deliveryFee,
      'total': total,
      'status': status.dbValue,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }

  factory HostelOrder.fromJson(Map<String, dynamic> json) {
    final rawItems = (json['items'] as List<dynamic>? ?? []);
    return HostelOrder(
      id: json['id'] as String,
      studentName: json['student_name'] as String? ?? '',
      block: json['block'] as String? ?? '',
      roomNumber: json['room_number'] as String? ?? '',
      note: json['note'] as String?,
      items: rawItems
          .map((e) => OrderLineItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0.0,
      deliveryFee: (json['delivery_fee'] as num?)?.toDouble() ?? 0.0,
      total: (json['total'] as num?)?.toDouble() ?? 0.0,
      status: OrderStatus.fromString(json['status'] as String? ?? ''),
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
    );
  }
}
