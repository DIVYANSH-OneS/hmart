import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../core/config/app_config.dart';
import '../../models/hostel_order.dart';
import '../../models/product.dart';
import '../../services/csv_export_service.dart';
import '../../state/mart_store.dart';
import '../theme/app_theme.dart';
import '../widgets/mart_card.dart';
import '../widgets/stock_status_badge.dart';

class OwnerAdminScreen extends StatefulWidget {
  const OwnerAdminScreen({
    super.key,
    required this.store,
  });

  final MartStore store;

  @override
  State<OwnerAdminScreen> createState() => _OwnerAdminScreenState();
}

class _OwnerAdminScreenState extends State<OwnerAdminScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  ProductCategory? _categoryFilter;
  StockStatus? _statusFilter;
  String _adminSearch = '';
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  List<Product> _filteredAdminProducts(List<Product> all) {
    final query = _adminSearch.trim().toLowerCase();
    return all.where((p) {
      if (_categoryFilter != null && p.category != _categoryFilter) {
        return false;
      }
      if (_statusFilter != null && p.status != _statusFilter) {
        return false;
      }
      if (query.isNotEmpty &&
          !p.name.toLowerCase().contains(query) &&
          !p.packLabel.toLowerCase().contains(query)) {
        return false;
      }
      return true;
    }).toList();
  }

  Future<void> _exportCsv(List<Product> products) async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    try {
      await CsvExportService.shareBuyListCsv(products);
    } catch (_) {
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      final csv = CsvExportService.generateBuyListCsv(products);
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Wholesale Buy List (CSV)'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: SelectableText(
                csv,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 11.5),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: csv));
                if (ctx.mounted) {
                  Navigator.of(ctx).pop();
                }
                messenger.showSnackBar(
                  const SnackBar(content: Text('CSV copied to clipboard!')),
                );
              },
              child: const Text('Copy CSV'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  Future<void> _openSkuEditor({Product? existing}) async {
    final saved = await showModalBottomSheet<Product>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SkuEditorSheet(existing: existing),
    );
    if (saved != null) {
      await widget.store.upsertProduct(saved);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              existing == null
                  ? 'Added "${saved.name}" to catalog'
                  : 'Updated "${saved.name}"',
            ),
          ),
        );
      }
    }
  }

  Future<void> _confirmDeleteSku(Product product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete SKU?'),
        content: Text(
          'Remove "${product.name} (${product.packLabel})" from the storefront and buy list?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await widget.store.deleteProduct(product.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Deleted "${product.name}"')),
        );
      }
    }
  }

  Future<void> _confirmResetCatalog() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restore Seed Catalog?'),
        content: const Text(
          'This will restore all 36 default hostel SKUs and their seed prices/quantities.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await widget.store.resetToSeedCatalog();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Seed catalog restored (36 SKUs).')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final pendingCount = widget.store.pendingOrdersCount;
        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Owner Admin Dashboard',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
                ),
                Text(
                  widget.store.isCloudSynced
                      ? 'Supabase Realtime Sync Active'
                      : 'Local Fallback Mode (No Supabase keys)',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: widget.store.isCloudSynced
                        ? AppTheme.readyGreen
                        : AppTheme.midWeekAmber,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            actions: [
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'reset') {
                    _confirmResetCatalog();
                  } else if (value == 'csv') {
                    _exportCsv(widget.store.allProducts);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'csv',
                    child: Text('Export Buy List CSV'),
                  ),
                  PopupMenuItem(
                    value: 'reset',
                    child: Text('Restore 36 Seed SKUs'),
                  ),
                ],
              ),
            ],
            bottom: TabBar(
              controller: _tabController,
              labelColor: AppTheme.primaryDark,
              indicatorColor: AppTheme.primary,
              tabs: [
                const Tab(
                  icon: Icon(Icons.inventory_2_outlined, size: 19),
                  text: 'Stock & Restock',
                ),
                Tab(
                  icon: const Icon(Icons.receipt_long_outlined, size: 19),
                  text: pendingCount > 0 ? 'Orders ($pendingCount)' : 'Orders',
                ),
              ],
            ),
          ),
          body: TabBarView(
            controller: _tabController,
            children: [
              _buildStockTab(),
              _buildOrdersTab(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStockTab() {
    final store = widget.store;
    final filtered = _filteredAdminProducts(store.allProducts);

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
      children: [
        _KpiGrid(
          buyCost: store.totalWholesaleBuyCost,
          sellValue: store.totalExpectedSellValue,
          grossProfit: store.totalEstimatedGrossProfit,
          marginPercent: store.overallMarginPercent,
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => _openSkuEditor(),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Add SKU'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _isExporting
                    ? null
                    : () => _exportCsv(store.allProducts),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.download_rounded, size: 18),
                label: Text(_isExporting ? 'Exporting...' : 'Export CSV'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          decoration: InputDecoration(
            hintText: 'Filter SKUs by name or pack...',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _adminSearch.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear_rounded),
                    onPressed: () => setState(() => _adminSearch = ''),
                  )
                : null,
          ),
          onChanged: (value) => setState(() => _adminSearch = value),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              FilterChip(
                label: const Text('All Categories'),
                selected: _categoryFilter == null,
                onSelected: (_) => setState(() => _categoryFilter = null),
              ),
              const SizedBox(width: 6),
              ...ProductCategory.values.map(
                (cat) => Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: FilterChip(
                    label: Text(cat.label),
                    selected: _categoryFilter == cat,
                    onSelected: (_) => setState(
                      () => _categoryFilter =
                          _categoryFilter == cat ? null : cat,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ChoiceChip(
                label: const Text('All Statuses'),
                selected: _statusFilter == null,
                onSelected: (_) => setState(() => _statusFilter = null),
              ),
              const SizedBox(width: 6),
              ...StockStatus.values.map(
                (status) => Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(status.label),
                    selected: _statusFilter == status,
                    onSelected: (_) => setState(
                      () => _statusFilter =
                          _statusFilter == status ? null : status,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Showing ${filtered.length} of ${store.allProducts.length} SKUs',
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: AppTheme.muted,
          ),
        ),
        const SizedBox(height: 8),
        if (filtered.isEmpty)
          const MartCard(
            padding: EdgeInsets.all(24),
            child: Center(
              child: Text(
                'No SKUs match the selected filters.',
                style: TextStyle(color: AppTheme.muted),
              ),
            ),
          )
        else
          ...filtered.map(
            (product) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _AdminProductCard(
                product: product,
                onStatusChanged: (status) =>
                    store.updateProductStatus(product.id, status),
                onQtyChanged: (newQty) => store.upsertProduct(
                  product.copyWith(buyQty: newQty < 0 ? 0 : newQty),
                ),
                onEdit: () => _openSkuEditor(existing: product),
                onDelete: () => _confirmDeleteSku(product),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildOrdersTab() {
    final orders = widget.store.orders;
    if (orders.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.receipt_long_outlined,
                size: 48,
                color: AppTheme.muted,
              ),
              SizedBox(height: 10),
              Text(
                'No hostel orders yet',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.ink,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Orders placed from the customer storefront will appear here in real time.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.muted, fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
      itemCount: orders.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final order = orders[index];
        final isPending = order.status == OrderStatus.pending;
        final timeStr = DateFormat('dd MMM, hh:mm a').format(order.createdAt);

        return MartCard(
          padding: const EdgeInsets.all(14),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${order.studentName} • Room ${order.roomNumber}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                              color: AppTheme.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${order.block} • ${order.id} • $timeStr',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ActionChip(
                      avatar: Icon(
                        isPending
                            ? Icons.pending_actions_rounded
                            : Icons.check_circle_rounded,
                        size: 16,
                        color: isPending
                            ? AppTheme.midWeekAmber
                            : AppTheme.readyGreen,
                      ),
                      backgroundColor: isPending
                          ? AppTheme.midWeekAmberBg
                          : AppTheme.readyGreenBg,
                      side: BorderSide.none,
                      label: Text(
                        order.status.label,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: isPending
                              ? AppTheme.midWeekAmber
                              : AppTheme.readyGreen,
                        ),
                      ),
                      onPressed: () {
                        final nextStatus = isPending
                            ? OrderStatus.delivered
                            : OrderStatus.pending;
                        widget.store.toggleOrderStatus(order.id, nextStatus);
                      },
                    ),
                  ],
                ),
                if (order.note != null && order.note!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.scaffoldBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Note: ${order.note}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontStyle: FontStyle.italic,
                        color: AppTheme.ink,
                      ),
                    ),
                  ),
                ],
                const Divider(height: 16, color: AppTheme.border),
                ...order.items.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${item.quantity}x ${item.name} (${item.packLabel})${item.isMidWeekRestock ? ' [MID-WEEK]' : ''}',
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                        Text(
                          AppConfig.formatInr(item.lineTotal),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 14, color: AppTheme.border),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Subtotal ${AppConfig.formatInr(order.subtotal)} • Delivery ${order.deliveryFee <= 0 ? 'FREE' : AppConfig.formatInr(order.deliveryFee)}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppTheme.muted,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Total ${AppConfig.formatInr(order.total)}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.ink,
                      ),
                    ),
                  ],
                ),
              ],
            ),
        );
      },
    );
  }
}

class _KpiGrid extends StatelessWidget {
  const _KpiGrid({
    required this.buyCost,
    required this.sellValue,
    required this.grossProfit,
    required this.marginPercent,
  });

  final double buyCost;
  final double sellValue;
  final double grossProfit;
  final double marginPercent;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 2.15,
      children: [
        _KpiTile(
          label: 'Wholesale Buy Cost',
          value: AppConfig.formatInr(buyCost),
          accent: AppTheme.ink,
        ),
        _KpiTile(
          label: 'Expected Sell Value',
          value: AppConfig.formatInr(sellValue),
          accent: AppTheme.primaryDark,
        ),
        _KpiTile(
          label: 'Est. Gross Profit',
          value: AppConfig.formatInr(grossProfit),
          accent: AppTheme.readyGreen,
        ),
        _KpiTile(
          label: 'Gross Margin',
          value: '${marginPercent.toStringAsFixed(1)}%',
          accent: AppTheme.readyGreen,
        ),
      ],
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return MartCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                color: AppTheme.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: accent,
              ),
            ),
          ],
        ),
    );
  }
}

class _AdminProductCard extends StatelessWidget {
  const _AdminProductCard({
    required this.product,
    required this.onStatusChanged,
    required this.onQtyChanged,
    required this.onEdit,
    required this.onDelete,
  });

  final Product product;
  final ValueChanged<StockStatus> onStatusChanged;
  final ValueChanged<int> onQtyChanged;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return MartCard(
      padding: const EdgeInsets.all(12),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(product.emoji, style: const TextStyle(fontSize: 26)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${product.name} (${product.packLabel})',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: AppTheme.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${product.category.label} • Margin ${product.marginPercent.toStringAsFixed(1)}%',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Edit SKU',
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 19),
                ),
                IconButton(
                  tooltip: 'Delete SKU',
                  onPressed: onDelete,
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 19,
                    color: Colors.red.shade600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Buy: ${AppConfig.formatInr(product.buyCost)}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Sell: ${AppConfig.formatInr(product.sellPrice)}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primaryDark,
                  ),
                ),
                Text(
                  'Profit: ${AppConfig.formatInr(product.totalProfit)}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.readyGreen,
                  ),
                ),
                StockStatusBadge(status: product.status, compact: true),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Text(
                  'Buy Qty:',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(width: 6),
                IconButton.outlined(
                  visualDensity: VisualDensity.compact,
                  onPressed: product.buyQty > 0
                      ? () => onQtyChanged(product.buyQty - 1)
                      : null,
                  icon: const Icon(Icons.remove, size: 16),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    '${product.buyQty}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ),
                IconButton.outlined(
                  visualDensity: VisualDensity.compact,
                  onPressed: () => onQtyChanged(product.buyQty + 1),
                  icon: const Icon(Icons.add, size: 16),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: StockStatus.values.map((status) {
                final selected = product.status == status;
                return ChoiceChip(
                  label: Text(
                    status.label,
                    style: const TextStyle(fontSize: 11.5),
                  ),
                  selected: selected,
                  onSelected: (_) => onStatusChanged(status),
                );
              }).toList(),
            ),
          ],
        ),
    );
  }
}

class _SkuEditorSheet extends StatefulWidget {
  const _SkuEditorSheet({this.existing});

  final Product? existing;

  @override
  State<_SkuEditorSheet> createState() => _SkuEditorSheetState();
}

class _SkuEditorSheetState extends State<_SkuEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _packController;
  late final TextEditingController _buyCostController;
  late final TextEditingController _sellPriceController;
  late final TextEditingController _buyQtyController;
  late final TextEditingController _emojiController;
  late ProductCategory _category;
  late StockStatus _status;

  @override
  void initState() {
    super.initState();
    final p = widget.existing;
    _nameController = TextEditingController(text: p?.name ?? '');
    _packController = TextEditingController(text: p?.packLabel ?? '');
    _buyCostController = TextEditingController(
      text: p != null ? p.buyCost.toString() : '',
    );
    _sellPriceController = TextEditingController(
      text: p != null ? p.sellPrice.toString() : '',
    );
    _buyQtyController = TextEditingController(
      text: p != null ? p.buyQty.toString() : '20',
    );
    _emojiController = TextEditingController(text: p?.emoji ?? '📦');
    _category = p?.category ?? ProductCategory.snacks;
    _status = p?.status ?? StockStatus.inStock;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _packController.dispose();
    _buyCostController.dispose();
    _sellPriceController.dispose();
    _buyQtyController.dispose();
    _emojiController.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final existing = widget.existing;
    final id = existing?.id ??
        'sku-${DateTime.now().millisecondsSinceEpoch}';

    final product = Product(
      id: id,
      name: _nameController.text.trim(),
      packLabel: _packController.text.trim(),
      category: _category,
      buyCost: double.parse(_buyCostController.text.trim()),
      sellPrice: double.parse(_sellPriceController.text.trim()),
      status: _status,
      buyQty: int.parse(_buyQtyController.text.trim()),
      emoji: _emojiController.text.trim().isEmpty
          ? '📦'
          : _emojiController.text.trim(),
      sortOrder: existing?.sortOrder ?? 0,
    );

    Navigator.of(context).pop(product);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
      decoration: const BoxDecoration(
        color: AppTheme.scaffoldBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.existing == null ? 'Add New SKU' : 'Edit SKU',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Product Name *',
                  hintText: 'e.g., Maggi 2-Minute Masala Noodles',
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextFormField(
                      controller: _packController,
                      decoration: const InputDecoration(
                        labelText: 'Pack Label *',
                        hintText: 'e.g., ₹14 Pack',
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 1,
                    child: TextFormField(
                      controller: _emojiController,
                      textAlign: TextAlign.center,
                      decoration: const InputDecoration(labelText: 'Emoji'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<ProductCategory>(
                initialValue: _category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: ProductCategory.values
                    .map(
                      (c) => DropdownMenuItem(value: c, child: Text(c.label)),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _category = v);
                },
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _buyCostController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Buy Cost (₹) *',
                      ),
                      validator: (v) {
                        final parsed = double.tryParse(v?.trim() ?? '');
                        if (parsed == null || parsed < 0) return 'Invalid';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _sellPriceController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Sell Price (₹) *',
                      ),
                      validator: (v) {
                        final parsed = double.tryParse(v?.trim() ?? '');
                        if (parsed == null || parsed < 0) return 'Invalid';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _buyQtyController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Buy Qty *',
                      ),
                      validator: (v) {
                        final parsed = int.tryParse(v?.trim() ?? '');
                        if (parsed == null || parsed < 0) return 'Invalid';
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<StockStatus>(
                initialValue: _status,
                decoration: const InputDecoration(labelText: 'Stock Status'),
                items: StockStatus.values
                    .map(
                      (s) => DropdownMenuItem(value: s, child: Text(s.label)),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _status = v);
                },
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _save,
                  child: Text(
                    widget.existing == null ? 'Add SKU' : 'Save Changes',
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
