import 'package:flutter/material.dart';

import '../../models/product.dart';
import '../theme/app_theme.dart';

class StockStatusBadge extends StatelessWidget {
  const StockStatusBadge({
    super.key,
    required this.status,
    this.compact = false,
  });

  final StockStatus status;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final (Color fg, Color bg, IconData icon) = switch (status) {
      StockStatus.inStock => (
          AppTheme.readyGreen,
          AppTheme.readyGreenBg,
          Icons.bolt_rounded,
        ),
      StockStatus.midWeek => (
          AppTheme.midWeekAmber,
          AppTheme.midWeekAmberBg,
          Icons.schedule_rounded,
        ),
      StockStatus.soldOut => (
          AppTheme.soldOutGrey,
          AppTheme.soldOutGreyBg,
          Icons.block_rounded,
        ),
    };

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 9,
        vertical: compact ? 3 : 4,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 12 : 13, color: fg),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              status.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: fg,
                fontSize: compact ? 11 : 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
