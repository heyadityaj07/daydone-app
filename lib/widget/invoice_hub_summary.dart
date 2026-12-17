import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

const _purple = Color(0xFF9333EA);

/// The pending total beside the sort control, with a strip underneath when the
/// Hub was opened for one customer.
class InvoiceHubSummary extends StatelessWidget {
  const InvoiceHubSummary({
    super.key,
    required this.amount,
    required this.sort,
    required this.onShowAll,
    this.customerName,
  });

  final double amount;
  final Widget sort;
  final VoidCallback onShowAll;

  /// Set when only this customer is listed.
  final String? customerName;

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    // On a narrow phone or with large text the amount needs the icon's room.
    final roomy =
        MediaQuery.sizeOf(context).width /
            MediaQuery.textScalerOf(context).scale(1) >=
        340;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Both cards take the height of the taller one.
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _total(theme, showIcon: roomy)),
              const SizedBox(width: 12),
              sort,
            ],
          ),
        ),
        if (customerName != null) _filterStrip(theme),
      ],
    );
  }

  Widget _total(ThemeConfig theme, {required bool showIcon}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    decoration: BoxDecoration(
      color: theme.cardBg,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: theme.dividerColor, width: 0.8),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.04),
          blurRadius: 16,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: Row(
      children: [
        if (showIcon) ...[
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: theme.isDarkMode
                  ? _purple.withValues(alpha: 0.2)
                  : const Color(0xFFF3E8FF),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.currency_pound_rounded,
              color: _purple,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _oneLine(
                customerName == null ? 'TOTAL PENDING' : 'PENDING',
                outfitTextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: theme.subtitleColor,
                ).copyWith(letterSpacing: 1),
              ),
              const SizedBox(height: 2),
              _oneLine(
                NumberFormat.currency(
                  locale: 'en_GB',
                  symbol: '£',
                ).format(amount),
                outfitTextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: theme.titleColor,
                ).copyWith(letterSpacing: -0.5),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  // Shrinks instead of wrapping on narrow phones and large text.
  Widget _oneLine(String text, TextStyle style) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: Text(text, style: style, maxLines: 1),
  );

  Widget _filterStrip(ThemeConfig theme) => Container(
    margin: const EdgeInsets.only(top: 10),
    padding: const EdgeInsets.only(left: 14, right: 4),
    decoration: BoxDecoration(
      color: _purple.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        const Icon(Icons.filter_alt_rounded, size: 16, color: _purple),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'Showing $customerName only',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: outfitTextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: theme.titleColor,
            ),
          ),
        ),
        TextButton(
          onPressed: onShowAll,
          child: Text(
            'Show all',
            style: outfitTextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: _purple,
            ),
          ),
        ),
      ],
    ),
  );
}
