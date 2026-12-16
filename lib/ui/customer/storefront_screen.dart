import 'package:flutter/material.dart';

import '../../core/config/app_config.dart';
import '../../models/product.dart';
import '../../state/mart_store.dart';
import '../owner/owner_admin_screen.dart';
import '../owner/pin_dialog.dart';
import '../theme/app_theme.dart';
import '../widgets/mart_card.dart';
import '../widgets/stock_status_badge.dart';
import 'cart_checkout_sheet.dart';

class StorefrontScreen extends StatefulWidget {
  const StorefrontScreen({
    super.key,
    required this.store,
  });

  final MartStore store;

  @override
  State<StorefrontScreen> createState() => _StorefrontScreenState();
}

class _StorefrontScreenState extends State<StorefrontScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openOwnerFlow() async {
    final unlocked = await OwnerPinDialog.show(context);
    if (!unlocked || !mounted) return;

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OwnerAdminScreen(store: widget.store),
      ),
    );
  }

  void _openCartSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CartCheckoutSheet(store: widget.store),
    );
  }

  void _openInfoSettingsSheet() {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Hmart Hostel Mart',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            const Text(
              'Shelf-stable sealed snacks, Maggi, biscuits, and hostel essentials delivered directly to Blocks A–F.',
              style: TextStyle(fontSize: 13.5, color: AppTheme.muted),
            ),
            const SizedBox(height: 12),
            const ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.local_shipping_outlined, color: AppTheme.primary),
              title: Text('Delivery Fee'),
              subtitle: Text('₹10 below ₹99 • FREE delivery on orders ₹99+'),
            ),
            const ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.schedule_rounded, color: AppTheme.midWeekAmber),
              title: Text('Mid-Week Restock Pre-Booking'),
              subtitle: Text(
                'Amber-tagged items can be added to your cart to pre-book for the mid-week restock.',
              ),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                widget.store.isCloudSynced
                    ? Icons.cloud_done_outlined
                    : Icons.cloud_off_outlined,
                color: widget.store.isCloudSynced
                    ? AppTheme.readyGreen
                    : AppTheme.muted,
              ),
              title: const Text('Menu Sync Mode'),
              subtitle: Text(
                widget.store.isCloudSynced
                    ? 'Connected to live Supabase catalog'
                    : 'Running on local offline seed catalog',
              ),
            ),
            const Divider(height: 18),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.admin_panel_settings_outlined),
              title: const Text('Owner Mode'),
              subtitle: const Text('PIN required • Manage stock, restocks & orders'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () {
                Navigator.of(ctx).pop();
                _openOwnerFlow();
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final store = widget.store;
        final products = store.filteredProducts;
        final cartCount = store.totalCartCount;

        return Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                _buildHeader(store),
                _buildSearchAndFilters(store),
                _buildDeliveryBanner(store),
                Expanded(
                  child: store.isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : products.isEmpty
                          ? _buildEmptyState(store)
                          : _buildProductList(store, products),
                ),
              ],
            ),
          ),
          bottomNavigationBar: cartCount > 0 ? _buildCartBar(store) : null,
        );
      },
    );
  }

  Widget _buildHeader(MartStore store) {
    return Container(
      color: AppTheme.surface,
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 10),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onLongPress: _openOwnerFlow,
              behavior: HitTestBehavior.opaque,
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppTheme.primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      'HM',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppConfig.appName,
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.ink,
                            height: 1.1,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          AppConfig.appSubtitle,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: store.isCloudSynced
                  ? AppTheme.readyGreenBg
                  : AppTheme.primarySoft,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: store.isCloudSynced
                        ? AppTheme.readyGreen
                        : AppTheme.primaryDark,
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  store.isCloudSynced ? 'Live' : 'Demo',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: store.isCloudSynced
                        ? AppTheme.readyGreen
                        : AppTheme.primaryDark,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Hostel Info & Settings',
            onPressed: _openInfoSettingsSheet,
            icon: const Icon(Icons.tune_rounded, color: AppTheme.ink),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilters(MartStore store) {
    return Container(
      color: AppTheme.surface,
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
      child: Column(
        children: [
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: "Search Maggi, Lay's, Oreo, Coffee...",
              prefixIcon: const Icon(Icons.search_rounded, color: AppTheme.muted),
              suffixIcon: store.searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded),
                      onPressed: () {
                        _searchController.clear();
                        store.setSearchQuery('');
                      },
                    )
                  : null,
            ),
            onChanged: store.setSearchQuery,
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: StoreFilter.values.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final filter = StoreFilter.values[index];
                final selected = store.activeFilter == filter;
                return ChoiceChip(
                  label: Text(
                    filter.label,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : AppTheme.ink,
                    ),
                  ),
                  selected: selected,
                  selectedColor: AppTheme.primary,
                  backgroundColor: AppTheme.scaffoldBg,
                  side: BorderSide(
                    color: selected ? AppTheme.primary : AppTheme.border,
                  ),
                  showCheckmark: false,
                  onSelected: (_) => store.setFilter(filter),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeliveryBanner(MartStore store) {
    final subtotal = store.cartSubtotal;
    final remaining = store.amountForFreeDelivery;
    final unlockedFree = subtotal >= AppConfig.freeDeliveryThreshold;

    final String message;
    final Color bg;
    final Color fg;
    final IconData icon;

    if (subtotal == 0) {
      message = 'Free delivery at ₹99+ • ₹10 below ₹99 • Blocks A–F';
      bg = AppTheme.primarySoft;
      fg = AppTheme.primaryDark;
      icon = Icons.delivery_dining_rounded;
    } else if (unlockedFree) {
      message = 'FREE hostel delivery unlocked! (₹0 delivery fee)';
      bg = AppTheme.readyGreenBg;
      fg = AppTheme.readyGreen;
      icon = Icons.check_circle_rounded;
    } else {
      message =
          'Add ${AppConfig.formatInr(remaining)} more to unlock FREE delivery!';
      bg = AppTheme.midWeekAmberBg;
      fg = AppTheme.midWeekAmber;
      icon = Icons.local_shipping_outlined;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: bg,
      child: Row(
        children: [
          Icon(icon, size: 17, color: fg),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductList(MartStore store, List<Product> products) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isTablet = constraints.maxWidth >= 640;
        if (!isTablet) {
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
            itemCount: products.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final product = products[index];
              return _CustomerProductCard(
                product: product,
                quantityInCart: store.quantityInCart(product.id),
                onAdd: () => store.addToCart(product),
                onDecrement: () => store.decrementFromCart(product.id),
              );
            },
          );
        }

        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            mainAxisExtent: 132,
          ),
          itemCount: products.length,
          itemBuilder: (context, index) {
            final product = products[index];
            return _CustomerProductCard(
              product: product,
              quantityInCart: store.quantityInCart(product.id),
              onAdd: () => store.addToCart(product),
              onDecrement: () => store.decrementFromCart(product.id),
            );
          },
        );
      },
    );
  }

  Widget _buildEmptyState(MartStore store) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.search_off_rounded, size: 48, color: AppTheme.muted),
            const SizedBox(height: 10),
            const Text(
              'No items match your search',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppTheme.ink,
              ),
            ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: () {
                _searchController.clear();
                store.setSearchQuery('');
                store.setFilter(StoreFilter.all);
              },
              child: const Text('Reset Filters'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCartBar(MartStore store) {
    final count = store.totalCartCount;
    final total = store.totalPayable;
    final fee = store.deliveryFee;

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        decoration: const BoxDecoration(
          color: AppTheme.surface,
          border: Border(top: BorderSide(color: AppTheme.border)),
        ),
        child: Material(
          color: AppTheme.primary,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: _openCartSheet,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '$count ${count == 1 ? 'item' : 'items'}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${AppConfig.formatInr(total)} Total',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                          ),
                        ),
                        Text(
                          fee <= 0
                              ? 'Includes FREE delivery'
                              : 'Includes ₹10 delivery fee',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'View Cart',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                      SizedBox(width: 4),
                      Icon(
                        Icons.arrow_forward_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Customer-facing product card. Strictly displays ONLY customer fields
/// (name, packLabel, category, sellPrice, status, emoji) and never wholesale costs.
class _CustomerProductCard extends StatelessWidget {
  const _CustomerProductCard({
    required this.product,
    required this.quantityInCart,
    required this.onAdd,
    required this.onDecrement,
  });

  final Product product;
  final int quantityInCart;
  final VoidCallback onAdd;
  final VoidCallback onDecrement;

  @override
  Widget build(BuildContext context) {
    final isSoldOut = !product.isOrderable;

    return MartCard(
      child: Opacity(
        opacity: isSoldOut ? 0.65 : 1.0,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppTheme.scaffoldBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.border),
                ),
                alignment: Alignment.center,
                child: Text(
                  product.emoji,
                  style: const TextStyle(fontSize: 28),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    StockStatusBadge(status: product.status, compact: true),
                    const SizedBox(height: 5),
                    Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                        color: AppTheme.ink,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${product.packLabel} • ${product.category.label}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.muted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    AppConfig.formatInr(product.sellPrice),
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                      color: AppTheme.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (isSoldOut)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.soldOutGreyBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        'SOLD OUT',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.soldOutGrey,
                        ),
                      ),
                    )
                  else if (quantityInCart == 0)
                    SizedBox(
                      height: 34,
                      child: OutlinedButton(
                        onPressed: onAdd,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.primaryDark,
                          backgroundColor: AppTheme.primarySoft,
                          side: const BorderSide(color: AppTheme.primary),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          '+ ADD',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    )
                  else
                    Container(
                      height: 34,
                      decoration: BoxDecoration(
                        color: AppTheme.primary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          InkWell(
                            onTap: onDecrement,
                            borderRadius: BorderRadius.circular(10),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 7,
                              ),
                              child: Icon(
                                Icons.remove,
                                size: 16,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Text(
                              '$quantityInCart',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                          InkWell(
                            onTap: onAdd,
                            borderRadius: BorderRadius.circular(10),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 7,
                              ),
                              child: Icon(
                                Icons.add,
                                size: 16,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
