import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/config/app_config.dart';
import '../../models/hostel_order.dart';
import '../../services/whatsapp_service.dart';
import '../../state/mart_store.dart';
import '../theme/app_theme.dart';
import '../widgets/mart_card.dart';

class CartCheckoutSheet extends StatefulWidget {
  const CartCheckoutSheet({
    super.key,
    required this.store,
  });

  final MartStore store;

  @override
  State<CartCheckoutSheet> createState() => _CartCheckoutSheetState();
}

class _CartCheckoutSheetState extends State<CartCheckoutSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _roomController;
  late final TextEditingController _noteController;
  late String _selectedBlock;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.store.savedStudentName,
    );
    _roomController = TextEditingController(
      text: widget.store.savedRoomNumber,
    );
    _noteController = TextEditingController();
    _selectedBlock = widget.store.savedBlock;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _roomController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submitOrder() async {
    if (_isSubmitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSubmitting = true);
    try {
      final order = await widget.store.createAndSaveOrder(
        studentName: _nameController.text,
        block: _selectedBlock,
        roomNumber: _roomController.text,
        note: _noteController.text,
      );

      final launched = await WhatsAppService.launchOrder(order);
      if (!mounted) return;

      final messenger = ScaffoldMessenger.of(context);
      final rootContext = Navigator.of(context, rootNavigator: true).context;
      Navigator.of(context).pop();
      if (launched) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              'Order ${order.id} saved! Opening WhatsApp to confirm.',
            ),
            backgroundColor: AppTheme.readyGreen,
          ),
        );
      } else if (rootContext.mounted) {
        await _showFallbackMessageDialog(rootContext, messenger, order);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not place order: $e'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  static Future<void> _showFallbackMessageDialog(
    BuildContext context,
    ScaffoldMessengerState messenger,
    HostelOrder order,
  ) async {
    final formatted = WhatsAppService.formatOrderMessage(order);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Order ${order.id} Saved'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'WhatsApp could not be opened automatically on this device. Copy the formatted order below or retry:',
                style: TextStyle(fontSize: 13, color: AppTheme.muted),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.scaffoldBg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.border),
                ),
                child: SelectableText(
                  formatted,
                  style: const TextStyle(fontSize: 12.5, height: 1.35),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: formatted));
              if (ctx.mounted) {
                Navigator.of(ctx).pop();
              }
              messenger.showSnackBar(
                const SnackBar(content: Text('Order message copied!')),
              );
            },
            child: const Text('Copy Message'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              WhatsAppService.launchOrder(order);
            },
            child: const Text('Retry WhatsApp'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final items = widget.store.cartItems;
        final subtotal = widget.store.cartSubtotal;
        final deliveryFee = widget.store.deliveryFee;
        final total = widget.store.totalPayable;

        return DraggableScrollableSheet(
          initialChildSize: 0.88,
          minChildSize: 0.5,
          maxChildSize: 0.96,
          expand: false,
          builder: (context, scrollController) {
            return Container(
              decoration: const BoxDecoration(
                color: AppTheme.scaffoldBg,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.border,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 12, 8),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Your Hostel Cart',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.ink,
                            ),
                          ),
                        ),
                        if (items.isNotEmpty)
                          TextButton(
                            onPressed: widget.store.clearCart,
                            child: const Text('Clear'),
                          ),
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, color: AppTheme.border),
                  Expanded(
                    child: items.isEmpty
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.all(24),
                              child: Text(
                                'Your cart is empty.\nAdd snacks or Maggi to order!',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 15,
                                  color: AppTheme.muted,
                                ),
                              ),
                            ),
                          )
                        : ListView(
                            controller: scrollController,
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                            children: [
                              ...items.map(
                                (item) => Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: MartCard(
                                    padding: const EdgeInsets.all(12),
                                    child: Row(
                                        children: [
                                          Text(
                                            item.product.emoji,
                                            style: const TextStyle(fontSize: 26),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  item.product.name,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 14,
                                                    color: AppTheme.ink,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Wrap(
                                                  spacing: 6,
                                                  crossAxisAlignment:
                                                      WrapCrossAlignment.center,
                                                  children: [
                                                    Text(
                                                      '${item.product.packLabel} • ${AppConfig.formatInr(item.product.sellPrice)}',
                                                      style: const TextStyle(
                                                        fontSize: 12.5,
                                                        color: AppTheme.muted,
                                                      ),
                                                    ),
                                                    if (item.isMidWeekRestock)
                                                      Container(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                          horizontal: 6,
                                                          vertical: 2,
                                                        ),
                                                        decoration:
                                                            BoxDecoration(
                                                          color: AppTheme
                                                              .midWeekAmberBg,
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(6),
                                                        ),
                                                        child: const Text(
                                                          'MID-WEEK RESTOCK',
                                                          style: TextStyle(
                                                            fontSize: 10,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                            color: AppTheme
                                                                .midWeekAmber,
                                                          ),
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.end,
                                            children: [
                                              _QtyStepper(
                                                quantity: item.quantity,
                                                onDecrement: () => widget.store
                                                    .decrementFromCart(
                                                  item.product.id,
                                                ),
                                                onIncrement: () => widget.store
                                                    .addToCart(item.product),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                AppConfig.formatInr(
                                                  item.lineTotal,
                                                ),
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 13.5,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              MartCard(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                    children: [
                                      _BillRow(
                                        label: 'Subtotal',
                                        value: AppConfig.formatInr(subtotal),
                                      ),
                                      const SizedBox(height: 6),
                                      _BillRow(
                                        label: deliveryFee == 0
                                            ? 'Delivery Fee (₹99+ Free!)'
                                            : 'Delivery Fee (Free at ₹99+)',
                                        value: deliveryFee == 0
                                            ? 'FREE'
                                            : AppConfig.formatInr(deliveryFee),
                                        valueColor: deliveryFee == 0
                                            ? AppTheme.readyGreen
                                            : AppTheme.ink,
                                      ),
                                      const Divider(
                                        height: 18,
                                        color: AppTheme.border,
                                      ),
                                      _BillRow(
                                        label: 'Total Payable',
                                        value: AppConfig.formatInr(total),
                                        isBold: true,
                                      ),
                                    ],
                                  ),
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                'Room Delivery Details',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.ink,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Form(
                                key: _formKey,
                                child: Column(
                                  children: [
                                    TextFormField(
                                      controller: _nameController,
                                      textCapitalization:
                                          TextCapitalization.words,
                                      decoration: const InputDecoration(
                                        labelText: 'Student Name *',
                                        hintText: 'e.g., Aarav Sharma',
                                        prefixIcon: Icon(Icons.person_outline),
                                      ),
                                      validator: (value) {
                                        if (value == null ||
                                            value.trim().isEmpty) {
                                          return 'Please enter your name';
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 12),
                                    DropdownButtonFormField<String>(
                                      initialValue: _selectedBlock,
                                      isExpanded: true,
                                      decoration: const InputDecoration(
                                        labelText: 'Hostel Block *',
                                        prefixIcon:
                                            Icon(Icons.apartment_rounded),
                                      ),
                                      items: AppConfig.hostelBlocks
                                          .map(
                                            (block) => DropdownMenuItem(
                                              value: block,
                                              child: Text(
                                                block,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          )
                                          .toList(),
                                      onChanged: (value) {
                                        if (value != null) {
                                          setState(
                                            () => _selectedBlock = value,
                                          );
                                        }
                                      },
                                      validator: (value) {
                                        if (value == null || value.isEmpty) {
                                          return 'Please select your hostel block';
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 12),
                                    TextFormField(
                                      controller: _roomController,
                                      decoration: const InputDecoration(
                                        labelText: 'Room Number *',
                                        hintText: 'e.g., 201',
                                        prefixIcon: Icon(Icons.door_front_door_outlined),
                                      ),
                                      validator: (value) {
                                        if (value == null ||
                                            value.trim().isEmpty) {
                                          return 'Please enter your room number';
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 12),
                                    TextFormField(
                                      controller: _noteController,
                                      maxLines: 2,
                                      decoration: const InputDecoration(
                                        labelText: 'Optional Note',
                                        hintText:
                                            'e.g., Call when outside gate / Deliver after 9 PM',
                                        prefixIcon: Icon(Icons.note_alt_outlined),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 18),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: _isSubmitting ? null : _submitOrder,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF16A34A),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 15,
                                    ),
                                  ),
                                  icon: _isSubmitting
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Icon(Icons.chat_rounded),
                                  label: Text(
                                    _isSubmitting
                                        ? 'Placing Order...'
                                        : 'Place Order via WhatsApp • ${AppConfig.formatInr(total)}',
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _QtyStepper extends StatelessWidget {
  const _QtyStepper({
    required this.quantity,
    required this.onDecrement,
    required this.onIncrement,
  });

  final int quantity;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.primarySoft,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.primary.withAlpha(90)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: onDecrement,
            borderRadius: BorderRadius.circular(8),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              child: Icon(Icons.remove, size: 16, color: AppTheme.primaryDark),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              '$quantity',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13.5,
                color: AppTheme.primaryDark,
              ),
            ),
          ),
          InkWell(
            onTap: onIncrement,
            borderRadius: BorderRadius.circular(8),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              child: Icon(Icons.add, size: 16, color: AppTheme.primaryDark),
            ),
          ),
        ],
      ),
    );
  }
}

class _BillRow extends StatelessWidget {
  const _BillRow({
    required this.label,
    required this.value,
    this.isBold = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool isBold;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isBold ? 15 : 13.5,
            fontWeight: isBold ? FontWeight.w800 : FontWeight.w500,
            color: isBold ? AppTheme.ink : AppTheme.muted,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: isBold ? 16 : 13.5,
            fontWeight: isBold ? FontWeight.w800 : FontWeight.w700,
            color: valueColor ?? AppTheme.ink,
          ),
        ),
      ],
    );
  }
}
