import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/finance/ProfitLossController.dart';
import 'package:day_done/extenstion/size_box.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class ProfitLossScreen extends GetView<ProfitLossController> {
  const ProfitLossScreen({super.key});

  String _formatCurrency(double val) {
    return "£${val.toStringAsFixed(2)}";
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return '';
    return DateFormat('dd MMM yyyy').format(dt);
  }

  Future<void> _selectDateRange(BuildContext context, bool isFrom) async {
    final now = DateTime.now();
    DateTime initial = now;
    DateTime first = DateTime(2000);
    DateTime last = DateTime(2100);

    if (isFrom) {
      if (controller.customEnd.value != null) {
        last = controller.customEnd.value!;
      }
      if (controller.customStart.value != null) {
        initial = controller.customStart.value!;
      }
      if (initial.isAfter(last)) {
        initial = last;
      }
    } else {
      if (controller.customStart.value != null) {
        first = controller.customStart.value!;
      }
      if (controller.customEnd.value != null) {
        initial = controller.customEnd.value!;
      }
      if (initial.isBefore(first)) {
        initial = first;
      }
    }

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
      builder: (context, child) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: isDark
                ? const ColorScheme.dark(
                    primary: primary,
                    onPrimary: Colors.white,
                    surface: Colors.black87,
                    onSurface: Colors.white,
                  )
                : const ColorScheme.light(
                    primary: primary,
                    onPrimary: Colors.white,
                    surface: Colors.white,
                    onSurface: Colors.black,
                  ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      if (isFrom) {
        controller.customStart.value = picked;
      } else {
        controller.customEnd.value = picked;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    return Scaffold(
      backgroundColor: theme.MprimaryBackground,
      appBar: AppBar(
        backgroundColor: theme.MprimaryBackground,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: theme.MprimaryText),
          onPressed: () => Get.back(),
        ),
        title: Text(
          "Profit & Loss",
          style: outfitBold(fontSize: 20, color: theme.MprimaryText),
        ),
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        final s = controller.summary;
        final b = controller.breakdown;
        final t = controller.monthlyTrend;
        final tot = controller.totalMonthly;

        final hasData =
            s['income']! > 0 ||
            s['jobExpenses']! > 0 ||
            s['businessExpenses']! > 0;

        final profitColor = s['netProfit']! >= 0
            ? Colors.green.shade700
            : Colors.red.shade700;

        return LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth > 768;

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 70),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title and Subtitle Block
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 16,
                    runSpacing: 16,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Profit & Loss Statement",
                            style: outfitBold(
                              fontSize: 24,
                              color: theme.MprimaryText,
                            ),
                          ),
                          4.height,
                          Text(
                            "View your business profit and loss over time.",
                            style: outfitTextStyle(
                              fontSize: 14,
                              color: theme.MsecondaryText,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Export PDF
                          OutlinedButton.icon(
                            onPressed: !hasData
                                ? null
                                : () => controller.exportPDF(),
                            icon: controller.exportingPdf.value
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation(
                                        Colors.grey,
                                      ),
                                    ),
                                  )
                                : Icon(
                                    Icons.file_download_outlined,
                                    size: 16,
                                    color: theme.MprimaryText,
                                  ),
                            label: Text(
                              controller.exportingPdf.value
                                  ? "Exporting..."
                                  : "Export PDF",
                              style: outfitTextStyle(
                                fontSize: 13,
                                color: theme.MprimaryText,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: theme.McardBackground,
                              side: BorderSide(color: theme.MstrokeColor),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                          8.width,
                          // Export CSV
                          OutlinedButton.icon(
                            onPressed: !hasData
                                ? null
                                : () => controller.exportCSV(),
                            icon: controller.exportingCsv.value
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation(
                                        Colors.grey,
                                      ),
                                    ),
                                  )
                                : Icon(
                                    Icons.file_download_outlined,
                                    size: 16,
                                    color: theme.MprimaryText,
                                  ),
                            label: Text(
                              controller.exportingCsv.value
                                  ? "Exporting..."
                                  : "Export CSV",
                              style: outfitTextStyle(
                                fontSize: 13,
                                color: theme.MprimaryText,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: theme.McardBackground,
                              side: BorderSide(color: theme.MstrokeColor),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  20.height,

                  // Preset Filter Bar
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildPresetButton("today", "Today"),
                        8.width,
                        _buildPresetButton("thisWeek", "This Week"),
                        8.width,
                        _buildPresetButton("thisMonth", "This Month"),
                        8.width,
                        _buildPresetButton("lastMonth", "Last Month"),
                        8.width,
                        _buildPresetButton("thisYear", "This Year"),
                        8.width,
                        _buildPresetButton("custom", "Custom Range"),
                      ],
                    ),
                  ),

                  // Custom date ranges if preset is custom
                  if (controller.preset.value == 'custom') ...[
                    16.height,
                    Wrap(
                      spacing: 16,
                      runSpacing: 12,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        GestureDetector(
                          onTap: () => _selectDateRange(context, true),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: theme.McardBackground,
                              border: Border.all(color: theme.MstrokeColor),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.calendar_today_outlined,
                                  size: 16,
                                  color: theme.MsecondaryText,
                                ),
                                8.width,
                                Text(
                                  controller.customStart.value != null
                                      ? _formatDate(
                                          controller.customStart.value,
                                        )
                                      : "Start Date",
                                  style: outfitTextStyle(
                                    fontSize: 14,
                                    color: theme.MprimaryText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Text(
                          "to",
                          style: outfitTextStyle(
                            fontSize: 14,
                            color: theme.MsecondaryText,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => _selectDateRange(context, false),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: theme.McardBackground,
                              border: Border.all(color: theme.MstrokeColor),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.calendar_today_outlined,
                                  size: 16,
                                  color: theme.MsecondaryText,
                                ),
                                8.width,
                                Text(
                                  controller.customEnd.value != null
                                      ? _formatDate(controller.customEnd.value)
                                      : "End Date",
                                  style: outfitTextStyle(
                                    fontSize: 14,
                                    color: theme.MprimaryText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  20.height,

                  // Summary Metric Cards Grid
                  GridView.count(
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: isWide ? 4 : 2,
                    childAspectRatio: isWide ? 2.0 : 1.6,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    children: [
                      // Income card
                      _buildMetricCard(
                        theme,
                        "Income",
                        _formatCurrency(s['income']!),
                        const Icon(
                          Icons.currency_pound,
                          color: Colors.green,
                          size: 20,
                        ),
                        bgAccent: Colors.green.withOpacity(0.05),
                      ),
                      // Job Expenses card
                      _buildMetricCard(
                        theme,
                        "Job Expenses",
                        _formatCurrency(s['jobExpenses']!),
                        const Icon(
                          Icons.business_center_outlined,
                          color: Colors.blue,
                          size: 20,
                        ),
                        bgAccent: Colors.blue.withOpacity(0.05),
                        textColor:
                            Theme.of(context).brightness == Brightness.dark
                            ? Colors.blue.shade300
                            : Colors.blue.shade700,
                      ),
                      // Business Expenses card
                      _buildMetricCard(
                        theme,
                        "Business Expenses",
                        _formatCurrency(s['businessExpenses']!),
                        const Icon(
                          Icons.apartment_outlined,
                          color: Colors.amber,
                          size: 20,
                        ),
                        bgAccent: Colors.amber.withOpacity(0.05),
                        textColor:
                            Theme.of(context).brightness == Brightness.dark
                            ? Colors.amber.shade300
                            : Colors.amber.shade700,
                      ),
                      // Net Profit card
                      _buildMetricCard(
                        theme,
                        "Net Profit",
                        _formatCurrency(s['netProfit']!),
                        Icon(
                          s['netProfit']! >= 0
                              ? Icons.trending_up
                              : Icons.trending_down,
                          color: s['netProfit']! >= 0
                              ? Colors.green
                              : Colors.red,
                          size: 20,
                        ),
                        bgAccent: s['netProfit']! >= 0
                            ? Colors.green.withOpacity(0.05)
                            : Colors.red.withOpacity(0.05),
                        textColor: profitColor,
                      ),
                    ],
                  ),
                  24.height,

                  // Profit & Loss Statement Card
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: theme.McardBackground,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: theme.MstrokeColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            "Profit & Loss Statement",
                            style: outfitBold(
                              fontSize: 16,
                              color: theme.MprimaryText,
                            ),
                          ),
                        ),
                        const Divider(height: 1),
                        if (!hasData)
                          Padding(
                            padding: const EdgeInsets.all(32),
                            child: Center(
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.trending_up,
                                    size: 48,
                                    color: theme.MsecondaryText.withOpacity(
                                      0.4,
                                    ),
                                  ),
                                  12.height,
                                  Text(
                                    "No financial data for this period.",
                                    style: outfitTextStyle(
                                      fontSize: 14,
                                      color: theme.MsecondaryText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        else
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildStatementHeading("Income"),
                                _buildStatementRow(
                                  "Paid Invoices",
                                  _formatCurrency(s['income']!),
                                  isHeader: false,
                                ),
                                const Divider(height: 24),
                                _buildStatementHeading("Expenses"),
                                _buildStatementRow(
                                  "Job Expenses",
                                  _formatCurrency(s['jobExpenses']!),
                                  isHeader: false,
                                  amtColor:
                                      Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? Colors.blue.shade300
                                      : Colors.blue.shade700,
                                ),
                                8.height,
                                _buildStatementRow(
                                  "Business Expenses",
                                  _formatCurrency(s['businessExpenses']!),
                                  isHeader: false,
                                  amtColor:
                                      Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? Colors.amber.shade300
                                      : Colors.amber.shade700,
                                ),
                                const Divider(height: 24),
                                _buildStatementRow(
                                  "Total Expenses",
                                  _formatCurrency(
                                    s['jobExpenses']! + s['businessExpenses']!,
                                  ),
                                  isHeader: true,
                                ),
                                const Divider(height: 32, thickness: 1.5),
                                _buildStatementRow(
                                  "Net Profit",
                                  _formatCurrency(s['netProfit']!),
                                  isHeader: true,
                                  amtColor: profitColor,
                                  fontSize: 18,
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  24.height,

                  // Expense Breakdown Blocks (Left / Right Column or vertical list)
                  if (hasData) ...[
                    Builder(
                      builder: (context) {
                        final isDark =
                            Theme.of(context).brightness == Brightness.dark;
                        final Color jobBg = isDark
                            ? Colors.blue.shade300.withOpacity(0.15)
                            : Colors.blue.withOpacity(0.05);
                        final Color jobColor = isDark
                            ? Colors.blue.shade300
                            : Colors.blue.shade700;
                        final Color bizBg = isDark
                            ? Colors.amber.shade300.withOpacity(0.15)
                            : Colors.amber.withOpacity(0.05);
                        final Color bizColor = isDark
                            ? Colors.amber.shade300
                            : Colors.amber.shade700;

                        if (isWide) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _buildBreakdownBlock(
                                  theme,
                                  "Job Expenses",
                                  b['jobCategories']!,
                                  jobBg,
                                  jobColor,
                                ),
                              ),
                              16.width,
                              Expanded(
                                child: _buildBreakdownBlock(
                                  theme,
                                  "Business Expenses",
                                  b['businessCategories']!,
                                  bizBg,
                                  bizColor,
                                ),
                              ),
                            ],
                          );
                        } else {
                          return Column(
                            children: [
                              _buildBreakdownBlock(
                                theme,
                                "Job Expenses",
                                b['jobCategories']!,
                                jobBg,
                                jobColor,
                              ),
                              16.height,
                              _buildBreakdownBlock(
                                theme,
                                "Business Expenses",
                                b['businessCategories']!,
                                bizBg,
                                bizColor,
                              ),
                            ],
                          );
                        }
                      },
                    ),
                    24.height,
                  ],

                  // Monthly Performance Table Card
                  if (t.isNotEmpty)
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: theme.McardBackground,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: theme.MstrokeColor),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              "Monthly Performance",
                              style: outfitBold(
                                fontSize: 16,
                                color: theme.MprimaryText,
                              ),
                            ),
                          ),
                          const Divider(height: 1),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: DataTable(
                              dataRowMinHeight: 48,
                              dataRowMaxHeight: 60,
                              headingRowColor: WidgetStateProperty.all(
                                theme.MsecondaryBackground.withOpacity(0.5),
                              ),
                              columns: [
                                DataColumn(
                                  label: Text(
                                    "Month",
                                    style: outfitBold(
                                      fontSize: 13,
                                      color: theme.MprimaryText,
                                    ),
                                  ),
                                ),
                                DataColumn(
                                  numeric: true,
                                  label: Text(
                                    "Income",
                                    style: outfitBold(
                                      fontSize: 13,
                                      color: theme.MprimaryText,
                                    ),
                                  ),
                                ),
                                DataColumn(
                                  numeric: true,
                                  label: Text(
                                    "Expenses",
                                    style: outfitBold(
                                      fontSize: 13,
                                      color: theme.MprimaryText,
                                    ),
                                  ),
                                ),
                                DataColumn(
                                  numeric: true,
                                  label: Text(
                                    "Profit",
                                    style: outfitBold(
                                      fontSize: 13,
                                      color: theme.MprimaryText,
                                    ),
                                  ),
                                ),
                              ],
                              rows: [
                                ...t.map((m) {
                                  final double prof = m['profit'] ?? 0.0;
                                  return DataRow(
                                    cells: [
                                      DataCell(
                                        Text(
                                          m['label'] ?? '',
                                          style: outfitMedium(
                                            fontSize: 13,
                                            color: theme.MprimaryText,
                                          ),
                                        ),
                                      ),
                                      DataCell(
                                        Text(
                                          _formatCurrency(m['income'] ?? 0.0),
                                          style: outfitTextStyle(
                                            fontSize: 13,
                                            color: theme.MprimaryText,
                                          ),
                                        ),
                                      ),
                                      DataCell(
                                        Text(
                                          _formatCurrency(m['expenses'] ?? 0.0),
                                          style: outfitTextStyle(
                                            fontSize: 13,
                                            color: theme.MprimaryText,
                                          ),
                                        ),
                                      ),
                                      DataCell(
                                        Text(
                                          _formatCurrency(prof),
                                          style: outfitBold(
                                            fontSize: 13,
                                            color: prof >= 0
                                                ? Colors.green.shade700
                                                : Colors.red.shade700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                }),
                                if (tot != null)
                                  DataRow(
                                    selected: true,
                                    cells: [
                                      DataCell(
                                        Text(
                                          "Total",
                                          style: outfitBold(
                                            fontSize: 13,
                                            color: theme.MprimaryText,
                                          ),
                                        ),
                                      ),
                                      DataCell(
                                        Text(
                                          _formatCurrency(tot['income']!),
                                          style: outfitBold(
                                            fontSize: 13,
                                            color: theme.MprimaryText,
                                          ),
                                        ),
                                      ),
                                      DataCell(
                                        Text(
                                          _formatCurrency(tot['expenses']!),
                                          style: outfitBold(
                                            fontSize: 13,
                                            color: theme.MprimaryText,
                                          ),
                                        ),
                                      ),
                                      DataCell(
                                        Text(
                                          _formatCurrency(tot['profit']!),
                                          style: outfitBold(
                                            fontSize: 13,
                                            color: tot['profit']! >= 0
                                                ? Colors.green.shade700
                                                : Colors.red.shade700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Global Empty State
                  if (!hasData && t.isEmpty) ...[
                    24.height,
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(32),
                      decoration: BoxDecoration(
                        color: theme.McardBackground,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: theme.MstrokeColor),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: theme.MsecondaryBackground.withOpacity(
                                0.5,
                              ),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.trending_up,
                              size: 40,
                              color: theme.MsecondaryText.withOpacity(0.5),
                            ),
                          ),
                          16.height,
                          Text(
                            "No Financial Data Yet",
                            style: outfitBold(
                              fontSize: 18,
                              color: theme.MprimaryText,
                            ),
                          ),
                          8.height,
                          Text(
                            "Once invoices are paid and expenses are recorded, your Profit & Loss report will appear here.",
                            textAlign: TextAlign.center,
                            style: outfitTextStyle(
                              fontSize: 14,
                              color: theme.MsecondaryText,
                            ),
                          ),
                          12.height,
                          Text(
                            "Try selecting a different date range to see existing data.",
                            textAlign: TextAlign.center,
                            style: outfitTextStyle(
                              fontSize: 12,
                              color: theme.MsecondaryText.withOpacity(0.8),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      }),
    );
  }

  Widget _buildPresetButton(String val, String label) {
    final theme = ThemeConfig(Get.context!);
    final active = controller.preset.value == val;

    return GestureDetector(
      onTap: () {
        controller.preset.value = val;
        if (val != 'custom') {
          controller.customStart.value = null;
          controller.customEnd.value = null;
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: active ? primary : theme.McardBackground,
          border: Border.all(color: active ? primary : theme.MstrokeColor),
          borderRadius: BorderRadius.circular(8),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: primary.withOpacity(0.2),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: outfitMedium(
            fontSize: 13,
            color: active ? Colors.white : theme.MsecondaryText,
          ),
        ),
      ),
    );
  }

  Widget _buildMetricCard(
    ThemeConfig theme,
    String label,
    String value,
    Widget icon, {
    Color? bgAccent,
    Color? textColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: outfitMedium(
                    fontSize: 13,
                    color: theme.MsecondaryText,
                  ),
                ),
              ),
              if (bgAccent != null)
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: bgAccent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: icon,
                )
              else
                icon,
            ],
          ),
          8.height,
          Text(
            value,
            style: outfitBold(
              fontSize: 18,
              color: textColor ?? theme.MprimaryText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatementHeading(String title) {
    final theme = ThemeConfig(Get.context!);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Text(
        title.toUpperCase(),
        style: outfitBold(
          fontSize: 11,
          color: theme.MsecondaryText,
          letterSpacing: 1.0,
        ),
      ),
    );
  }

  Widget _buildStatementRow(
    String title,
    String amt, {
    required bool isHeader,
    Color? amtColor,
    double fontSize = 14,
  }) {
    final theme = ThemeConfig(Get.context!);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: isHeader
              ? outfitBold(fontSize: fontSize, color: theme.MprimaryText)
              : outfitTextStyle(
                  fontSize: fontSize,
                  color: theme.MprimaryText.withOpacity(0.8),
                ),
        ),
        Text(
          amt,
          style: outfitBold(
            fontSize: fontSize,
            color: amtColor ?? theme.MprimaryText,
          ),
        ),
      ],
    );
  }

  Widget _buildBreakdownBlock(
    ThemeConfig theme,
    String title,
    List<Map<String, dynamic>> items,
    Color totalBg,
    Color totalText,
  ) {
    final double total = items.fold(
      0.0,
      (sum, item) =>
          sum + (double.tryParse(item['amount']?.toString() ?? '0') ?? 0.0),
    );

    return Container(
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: outfitBold(fontSize: 16, color: theme.MprimaryText),
                ),
                Text(
                  "Grouped by category",
                  style: outfitTextStyle(
                    fontSize: 11,
                    color: theme.MsecondaryText,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
              child: Center(
                child: Text(
                  "No category breakdown",
                  style: outfitTextStyle(
                    fontSize: 13,
                    color: theme.MsecondaryText,
                  ),
                ),
              ),
            )
          else ...[
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, idx) {
                final cat = items[idx];
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        cat['categoryName'] ?? '',
                        style: outfitMedium(
                          fontSize: 13,
                          color: theme.MprimaryText,
                        ),
                      ),
                      Text(
                        _formatCurrency(cat['amount'] ?? 0.0),
                        style: outfitBold(fontSize: 13, color: totalText),
                      ),
                    ],
                  ),
                );
              },
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: totalBg,
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(12),
                ),
                border: Border(top: BorderSide(color: theme.MstrokeColor)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Total $title",
                    style: outfitBold(fontSize: 13, color: theme.MprimaryText),
                  ),
                  Text(
                    _formatCurrency(total),
                    style: outfitBold(fontSize: 13, color: totalText),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
