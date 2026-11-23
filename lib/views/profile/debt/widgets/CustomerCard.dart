import 'package:day_done/model/DebtModel.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/settings/DebtController.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'InvoiceTile.dart';

class CustomerCard extends GetView<DebtController> {
  final DebtModel debt;
  final int index;

  const CustomerCard({super.key, required this.debt, required this.index});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Obx(() {
      final expanded = controller.expandedIndex.value == index;

      Color badgeColor = theme.MsecondaryText;
      Color badgeBg = theme.MsecondaryBackground;

      if (debt.status.toLowerCase().contains("overdue")) {
        badgeColor = theme.errorText;
        badgeBg = theme.errorBg;
      } else if (debt.status.toLowerCase().contains("due")) {
        badgeColor = theme.warningText;
        badgeBg = theme.warningBg;
      }

      return Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: theme.McardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.MstrokeColor.withOpacity(0.5)),
        ),
        child: Column(
          children: [
            GestureDetector(
              onTap: () => controller.toggleExpand(index),
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 18,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            debt.name,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                              color: theme.MprimaryText,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "${debt.invoices.length} unpaid invoices",
                            style: TextStyle(
                              fontSize: 12,
                              color: theme.MsecondaryText,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            debt.formattedAmount,
                            style: const TextStyle(
                              color: Color(0xFF2E6FE4),
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: badgeBg.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(100),
                            border: Border.all(
                              color: badgeColor.withOpacity(0.1),
                            ),
                          ),
                          child: Text(
                            debt.status,
                            style: TextStyle(
                              color: badgeColor,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          expanded
                              ? Icons.keyboard_arrow_up
                              : Icons.keyboard_arrow_down,
                          color: theme.MsecondaryText.withOpacity(0.6),
                          size: 22,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            /// Expanded invoices
            if (expanded) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Column(
                  children: debt.invoices
                      .map((i) => InvoiceTile(invoice: i, customer: debt))
                      .toList(),
                ),
              ),
            ],
          ],
        ),
      );
    });
  }
}
