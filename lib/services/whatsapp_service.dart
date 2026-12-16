import 'package:url_launcher/url_launcher.dart';

import '../core/config/app_config.dart';
import '../models/hostel_order.dart';

class WhatsAppService {
  WhatsAppService._();

  static String formatOrderMessage(HostelOrder order) {
    final buffer = StringBuffer()
      ..writeln('*Hmart Hostel Mart — New Order*')
      ..writeln('Order ID: ${order.id}')
      ..writeln('Student: ${order.studentName}')
      ..writeln('Hostel: ${order.block}')
      ..writeln('Room: ${order.roomNumber}');

    if (order.note != null && order.note!.trim().isNotEmpty) {
      buffer.writeln('Note: ${order.note!.trim()}');
    }

    buffer
      ..writeln('')
      ..writeln('*Items:*');

    for (final item in order.items) {
      final restockTag = item.isMidWeekRestock ? ' [MID-WEEK RESTOCK]' : '';
      buffer.writeln(
        '• ${item.quantity}x ${item.name} (${item.packLabel})$restockTag — ${AppConfig.formatInr(item.lineTotal)}',
      );
    }

    final deliveryLabel = order.deliveryFee <= 0
        ? 'FREE'
        : AppConfig.formatInr(order.deliveryFee);

    buffer
      ..writeln('')
      ..writeln('Subtotal: ${AppConfig.formatInr(order.subtotal)}')
      ..writeln('Delivery Fee: $deliveryLabel')
      ..writeln('*Total Payable: ${AppConfig.formatInr(order.total)}*');

    return buffer.toString().trim();
  }

  static Uri buildWhatsAppUri(HostelOrder order, {String? ownerPhone}) {
    final phone = (ownerPhone ?? AppConfig.ownerWhatsAppNumber)
        .replaceAll(RegExp(r'[^0-9]'), '');
    final text = Uri.encodeComponent(formatOrderMessage(order));
    return Uri.parse('https://wa.me/$phone?text=$text');
  }

  static Future<bool> launchOrder(HostelOrder order, {String? ownerPhone}) async {
    final uri = buildWhatsAppUri(order, ownerPhone: ownerPhone);
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
