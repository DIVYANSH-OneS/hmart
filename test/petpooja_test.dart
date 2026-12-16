import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petpooja_hostel_mart/core/config/app_config.dart';
import 'package:petpooja_hostel_mart/data/seed_catalog.dart';
import 'package:petpooja_hostel_mart/main.dart';
import 'package:petpooja_hostel_mart/models/hostel_order.dart';
import 'package:petpooja_hostel_mart/models/product.dart';
import 'package:petpooja_hostel_mart/repositories/local_mart_repository.dart';
import 'package:petpooja_hostel_mart/services/csv_export_service.dart';
import 'package:petpooja_hostel_mart/services/whatsapp_service.dart';
import 'package:petpooja_hostel_mart/state/mart_store.dart';

void main() {
  group('Seed Catalog & Business Rules', () {
    test('contains exactly 36 SKUs across 4 categories', () {
      final catalog = buildSeedCatalog();
      expect(catalog.length, 36);

      final maggiCount = catalog
          .where((p) => p.category == ProductCategory.maggiNoodles)
          .length;
      final snacksCount =
          catalog.where((p) => p.category == ProductCategory.snacks).length;
      final biscuitsCount =
          catalog.where((p) => p.category == ProductCategory.biscuits).length;
      final essentialsCount = catalog
          .where((p) => p.category == ProductCategory.hostelEssentials)
          .length;

      expect(maggiCount, 10);
      expect(snacksCount, 10);
      expect(biscuitsCount, 10);
      expect(essentialsCount, 6);
    });

    test('delivery fee is ₹10 below ₹99 and FREE at ₹99+', () {
      expect(AppConfig.calculateDeliveryFee(0), 0);
      expect(AppConfig.calculateDeliveryFee(50), 10);
      expect(AppConfig.calculateDeliveryFee(98), 10);
      expect(AppConfig.calculateDeliveryFee(99), 0);
      expect(AppConfig.calculateDeliveryFee(150), 0);
    });
  });

  group('WhatsApp & CSV Services', () {
    test('formats WhatsApp order message with MID-WEEK RESTOCK tag', () {
      final order = HostelOrder(
        id: 'PP-101',
        studentName: 'Rohan Verma',
        block: AppConfig.hostelBlocks[2],
        roomNumber: '201',
        note: 'Call near stairs',
        items: const [
          OrderLineItem(
            productId: 'maggi-14',
            name: 'Maggi 2-Minute Masala Noodles',
            packLabel: '₹14 Pack',
            unitPrice: 14,
            quantity: 2,
            isMidWeekRestock: false,
          ),
          OrderLineItem(
            productId: 'maggi-56',
            name: 'Maggi 2-Minute Masala (4-Pack)',
            packLabel: '₹56 Family Pack',
            unitPrice: 56,
            quantity: 1,
            isMidWeekRestock: true,
          ),
        ],
        subtotal: 84,
        deliveryFee: 10,
        total: 94,
        status: OrderStatus.pending,
        createdAt: DateTime(2026, 12, 16, 21, 30),
      );

      final text = WhatsAppService.formatOrderMessage(order);
      expect(text, contains('PP-101'));
      expect(text, contains('Rohan Verma'));
      expect(text, contains('Block C — Chatori Block'));
      expect(text, contains('Room: 201'));
      expect(text, contains('[MID-WEEK RESTOCK]'));
      expect(text, contains('Subtotal: ₹84'));
      expect(text, contains('Delivery Fee: ₹10'));
      expect(text, contains('Total Payable: ₹94'));
    });

    test('generates CSV buy list with all 36 seed SKUs', () {
      final csv = CsvExportService.generateBuyListCsv(buildSeedCatalog());
      final lines = csv.trim().split('\n');
      expect(lines.length, 37); // 1 header + 36 SKU rows
      expect(lines.first, contains('Buy Cost (INR)'));
      expect(csv, contains('Maggi 2-Minute Masala Noodles'));
    });
  });

  group('Storefront & Owner PIN Integration', () {
    testWidgets('customer storefront renders without wholesale cost leaks and PIN unlocks owner mode', (tester) async {
      final repo = LocalMartRepository();
      final store = MartStore(repository: repo);
      addTearDown(store.dispose);

      await tester.pumpWidget(PetPoojaApp(store: store));
      await tester.pumpAndSettle();

      // Storefront title and first SKU visible
      expect(find.text('Hmart'), findsOneWidget);
      expect(find.text('Maggi 2-Minute Masala Noodles'), findsWidgets);

      // Customer storefront must NEVER display wholesale cost/margin labels
      expect(find.textContaining('Wholesale Buy Cost'), findsNothing);
      expect(find.textContaining('Est. Gross Profit'), findsNothing);
      expect(find.textContaining('Buy:'), findsNothing);

      // Long-press Hmart badge opens PIN dialog
      await tester.longPress(find.text('Hmart'));
      await tester.pumpAndSettle();
      expect(find.text('Owner Access'), findsOneWidget);

      // Enter PIN 2027 and unlock
      await tester.enterText(find.byKey(const Key('owner_pin_field')), '2027');
      await tester.tap(find.text('Unlock'));
      await tester.pumpAndSettle();

      // Owner dashboard visible with KPI cards
      expect(find.text('Owner Admin Dashboard'), findsOneWidget);
      expect(find.text('Wholesale Buy Cost'), findsOneWidget);
      expect(find.text('Expected Sell Value'), findsOneWidget);
      expect(find.text('Est. Gross Profit'), findsOneWidget);
    });
  });
}
