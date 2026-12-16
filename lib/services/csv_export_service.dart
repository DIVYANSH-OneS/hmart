import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/product.dart';

class CsvExportService {
  CsvExportService._();

  static String generateBuyListCsv(List<Product> products) {
    final buffer = StringBuffer();
    buffer.writeln(
      'SKU ID,Item Name,Pack,Category,Stock Status,Buy Qty,Buy Cost (INR),Line Buy Cost (INR),Sell Price (INR),Expected Sell Value (INR),Est. Profit (INR),Margin (%)',
    );

    for (final product in products) {
      final row = [
        _escapeCsv(product.id),
        _escapeCsv(product.name),
        _escapeCsv(product.packLabel),
        _escapeCsv(product.category.label),
        _escapeCsv(product.status.label),
        product.buyQty.toString(),
        product.buyCost.toStringAsFixed(2),
        product.totalBuyCost.toStringAsFixed(2),
        product.sellPrice.toStringAsFixed(2),
        product.totalSellValue.toStringAsFixed(2),
        product.totalProfit.toStringAsFixed(2),
        product.marginPercent.toStringAsFixed(1),
      ].join(',');
      buffer.writeln(row);
    }

    return buffer.toString();
  }

  static Future<void> shareBuyListCsv(List<Product> products) async {
    final csvContent = generateBuyListCsv(products);
    final dir = await getTemporaryDirectory();
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    final file = File('${dir.path}/hmart_buy_list_$stamp.csv');
    await file.writeAsString(csvContent);

    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'text/csv')],
      subject: 'Hmart Hostel Mart - Wholesale Buy List ($stamp)',
      text: 'Hmart Hostel Mart wholesale buy list (${products.length} SKUs).',
    );
  }

  static String _escapeCsv(String value) {
    if (value.contains(',') || value.contains('"') || value.contains('\n')) {
      final escaped = value.replaceAll('"', '""');
      return '"$escaped"';
    }
    return value;
  }
}
