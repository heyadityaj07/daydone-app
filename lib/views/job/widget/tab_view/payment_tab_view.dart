import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/app_style.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/job_details_controller.dart';
import 'package:day_done/extenstion/size_box.dart';
import 'package:day_done/routes/routes.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class PaymentTabView extends StatelessWidget {
  const PaymentTabView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.find<JobDetailsController>();
    final theme = ThemeConfig(context);

    return Obx(() {
      final job = c.jobData.value;
      if (job == null) return const SizedBox.shrink();

      final bool hasQuoteEnabled =
          job.hasQuote || (job.quoteMode != 'none' && job.quoteMode.isNotEmpty);
      if (job.totalAmount == 0 && !hasQuoteEnabled) {
        return _buildUnavailablePlaceholder(context, theme);
      }

      final vatMeta = c.getJobVatMeta();
      final vatCalculation = c.calculateJobVATBreakdown();

      return SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Pending Payment Verification Card (if customer submitted payment)
            if (c.pendingPayments.isNotEmpty) ...[
              _buildPendingPaymentsCard(context, c),
              16.height,
            ],

            // 2. Invoice Status Card
            _buildInvoiceStatusCard(context, c),
            16.height,

            // 3. Payment Actions Card
            _buildPaymentActionsCard(context, c),
            16.height,

            // 4. Allowed Payment Methods Card
            _buildAllowedPaymentMethodsCard(context, c),
            16.height,

            // 5. Financial Summary Card
            _buildFinancialSummaryCard(context, c, vatMeta, vatCalculation),
            16.height,

            // 6. Payment History Card
            if (job.paymentRecords != null && job.paymentRecords!.isNotEmpty)
              _buildPaymentHistoryCard(context, c),

            20.height,
          ],
        ),
      );
    });
  }

  // ── 1. Pending Payment Verification Card ───────────────────────────
  Widget _buildPendingPaymentsCard(
    BuildContext context,
    JobDetailsController c,
  ) {
    final theme = ThemeConfig(context);
    final pendingList = c.pendingPayments;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.notifications_active_outlined,
                  size: 18,
                  color: Colors.amber.shade700,
                ),
              ),
              10.width,
              Expanded(
                child: Text(
                  'Pending Payment Verification (${pendingList.length})',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: theme.MprimaryText,
                  ),
                ),
              ),
            ],
          ),
          14.height,

          // Pending Items
          ...pendingList.map((payment) {
            final double amount = (payment['amount'] as num? ?? 0).toDouble();
            final String rawMethod = payment['paymentMethod']?.toString() ?? '';
            final String method = c.getPaymentMethodLabel(rawMethod);
            final String invoiceType =
                (payment['invoiceAllocation'] is Map
                    ? payment['invoiceAllocation']['invoiceType']?.toString()
                    : null) ??
                payment['invoiceType']?.toString() ??
                'payment';
            final String notes = payment['notes']?.toString() ?? '';

            DateTime? notifiedDate;
            if (payment['createdAt'] is Timestamp) {
              notifiedDate = (payment['createdAt'] as Timestamp).toDate();
            } else if (payment['createdAt'] != null) {
              notifiedDate = DateTime.tryParse(payment['createdAt'].toString());
            }

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: theme.isDarkMode
                    ? const Color(0xFF27272A)
                    : const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: theme.isDarkMode
                      ? Colors.amber.withValues(alpha: 0.4)
                      : const Color(0xFFFDE68A),
                  width: 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Amount + Awaiting Verification Badge
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '£${amount.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: theme.isDarkMode
                              ? Colors.amber.shade300
                              : const Color(0xFF78350F),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.amber.withValues(
                            alpha: theme.isDarkMode ? 0.25 : 0.9,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.amber.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Text(
                          'Awaiting Verification',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: theme.isDarkMode
                                ? Colors.amber.shade200
                                : const Color(0xFF78350F),
                          ),
                        ),
                      ),
                    ],
                  ),
                  12.height,

                  // Details Grid
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: theme.isDarkMode
                          ? Colors.black.withValues(alpha: 0.2)
                          : Colors.amber.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Method',
                              style: TextStyle(
                                fontSize: 12,
                                color: theme.MsecondaryText,
                              ),
                            ),
                            Text(
                              method,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: theme.MprimaryText,
                              ),
                            ),
                          ],
                        ),
                        6.height,
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Type',
                              style: TextStyle(
                                fontSize: 12,
                                color: theme.MsecondaryText,
                              ),
                            ),
                            Text(
                              '${invoiceType[0].toUpperCase()}${invoiceType.substring(1)} payment',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: theme.MprimaryText,
                              ),
                            ),
                          ],
                        ),
                        if (notifiedDate != null) ...[
                          6.height,
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Notified',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: theme.MsecondaryText,
                                ),
                              ),
                              Text(
                                DateFormat(
                                  'd MMM yyyy, HH:mm',
                                ).format(notifiedDate),
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: theme.MprimaryText,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),

                  if (notes.isNotEmpty) ...[
                    10.height,
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: theme.isDarkMode
                            ? Colors.black.withValues(alpha: 0.3)
                            : Colors.white.withValues(alpha: 0.8),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '"$notes"',
                        style: TextStyle(
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                          color: theme.isDarkMode
                              ? Colors.amber.shade200
                              : const Color(0xFFB45309),
                        ),
                      ),
                    ),
                  ],
                  12.height,

                  // Review & Verify Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: c.isJobFullyPaidAndCompleted
                          ? null
                          : () => _showVerificationSheet(context, c, payment),
                      icon: const Icon(
                        Icons.check_circle_outline,
                        size: 16,
                        color: Colors.white,
                      ),
                      label: const Text(
                        'Review & Verify',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFD97706), // Amber 600
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),

          // Blue Notice Banner
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.isDarkMode
                  ? Colors.blue.withValues(alpha: 0.15)
                  : const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: theme.isDarkMode
                    ? Colors.blue.withValues(alpha: 0.3)
                    : const Color(0xFFBFDBFE),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 16,
                  color: theme.isDarkMode
                      ? Colors.blue.shade300
                      : const Color(0xFF1E3A8A),
                ),
                8.width,
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: 'Action Required: ',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: theme.isDarkMode
                                ? Colors.blue.shade300
                                : const Color(0xFF1E3A8A),
                          ),
                        ),
                        TextSpan(
                          text:
                              'Customer has notified you of completed payment(s). Please verify and accept or reject each notification.',
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.isDarkMode
                                ? Colors.blue.shade200
                                : const Color(0xFF1E40AF),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showVerificationSheet(
    BuildContext context,
    JobDetailsController c,
    Map<String, dynamic> payment,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => FractionallySizedBox(
        heightFactor: 0.85,
        child: _PaymentVerificationSheet(controller: c, payment: payment),
      ),
    );
  }

  // ── 2. Invoice Status Card ──────────────────────────────────────────
  Widget _buildInvoiceStatusCard(BuildContext context, JobDetailsController c) {
    final theme = ThemeConfig(context);
    final job = c.jobData.value!;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: theme.MsecondaryBackground,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              Icons.receipt_long_outlined,
              color: theme.MprimaryText,
              size: 18,
            ),
          ),
          14.width,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Invoice Status',
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.MsecondaryText,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                6.height,
                _statusChip(
                  job.displayPaymentStatus,
                  c.getPaymentStatusColor(job.paymentStatus),
                ),
              ],
            ),
          ),
          OutlinedButton.icon(
            onPressed: () => Get.toNamed(
              Routes.invoiceHub,
              arguments: {'jobId': job.id, 'customerId': job.customerId},
            ),
            icon: const Icon(Icons.open_in_new_rounded, size: 15),
            label: const Text(
              'Open Invoice Hub',
              style: TextStyle(fontSize: 12),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: theme.MprimaryText,
              side: BorderSide(color: theme.MstrokeColor),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── 3. Payment Actions Card ─────────────────────────────────────────
  Widget _buildPaymentActionsCard(
    BuildContext context,
    JobDetailsController c,
  ) {
    final theme = ThemeConfig(context);
    final isLocked = c.isJobFullyPaidAndCompleted;

    return Container(
      width: double.infinity,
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
            children: [
              Icon(
                Icons.credit_card_outlined,
                size: 18,
                color: theme.MprimaryText,
              ),
              10.width,
              Text(
                'Payment Actions',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: theme.MprimaryText,
                ),
              ),
            ],
          ),
          16.height,
          GestureDetector(
            onTap: isLocked
                ? null
                : () async {
                    await c.refreshJobData();
                    // ignore: use_build_context_synchronously
                    _showRecordPaymentSheet(context, c, c.remainingAmount);
                  },
            child: Opacity(
              opacity: isLocked ? 0.4 : 1.0,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.account_balance_wallet_outlined,
                      color: Colors.green,
                      size: 22,
                    ),
                  ),
                  8.height,
                  Text(
                    'Change\nPayment\nStatus',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      color: theme.MprimaryText,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
          14.height,
          Text(
            '*Connect Stripe to include payment links in Invoice and reminders.',
            style: TextStyle(
              color: Colors.orange.shade800,
              fontSize: 11.5,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  // ── 4. Allowed Payment Methods Card ────────────────────────────────
  Widget _buildAllowedPaymentMethodsCard(
    BuildContext context,
    JobDetailsController c,
  ) {
    final theme = ThemeConfig(context);
    final allowed = c.jobData.value?.allowedPaymentMethods ?? [];

    return Container(
      width: double.infinity,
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
            children: [
              Icon(
                Icons.credit_card_outlined,
                size: 18,
                color: theme.MprimaryText,
              ),
              10.width,
              Text(
                'Allowed Payment Methods',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: theme.MprimaryText,
                ),
              ),
            ],
          ),
          if (allowed.isNotEmpty) ...[
            14.height,
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: allowed.map((m) {
                final label = c.getPaymentMethodLabel(m.toString());
                IconData icon = Icons.check_circle_outline;
                if (label.toLowerCase().contains('cash')) {
                  icon = Icons.payments_outlined;
                }
                if (label.toLowerCase().contains('bank')) {
                  icon = Icons.account_balance_outlined;
                }
                if (label.toLowerCase().contains('online')) {
                  icon = Icons.credit_card_outlined;
                }

                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.green.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 14, color: Colors.green.shade700),
                      6.width,
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.green.shade700,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ] else ...[
            14.height,
            Text(
              'No payment methods configured.',
              style: TextStyle(fontSize: 13, color: theme.MsecondaryText),
            ),
          ],
        ],
      ),
    );
  }

  // ── 5. Financial Summary Card ────────────────────────────────────────
  Widget _buildFinancialSummaryCard(
    BuildContext context,
    JobDetailsController c,
    Map<String, dynamic> vatMeta,
    Map<String, dynamic>? vatCalc,
  ) {
    final theme = ThemeConfig(context);
    final job = c.jobData.value!;
    final rAmnt = c.remainingAmount;
    final hasVat = vatMeta['vatEnabled'] == true;

    double tasksSum = 0.0;
    final activeTasks = c.activeQuoteTasks;
    for (var t in activeTasks) {
      final price = t['price'] is num
          ? (t['price'] as num).toDouble()
          : double.tryParse(t['price']?.toString() ?? '') ?? 0.0;
      final qty = t['quantity'] is num
          ? (t['quantity'] as num).toDouble()
          : double.tryParse(t['quantity']?.toString() ?? '') ?? 1.0;
      tasksSum += (price * qty);
    }

    final subtotalToDisplay =
        (vatCalc?['rawNet'] as num?)?.toDouble() ??
        (activeTasks.isNotEmpty
            ? tasksSum
            : (job.totalAmount > 0 ? job.totalAmount : tasksSum));

    double discountAmount = _calculateDiscount(job, vatCalc, subtotalToDisplay);
    final finalTotal = c.totalAmount;

    return Container(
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
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              children: [
                Icon(
                  Icons.receipt_outlined,
                  size: 18,
                  color: theme.MprimaryText,
                ),
                10.width,
                Text(
                  'Financial Summary',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: theme.MprimaryText,
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: theme.MstrokeColor),
          _summaryRow(
            theme,
            'Payment Terms',
            c.getPaymentTermLabel(job.paymentTerms),
          ),
          Divider(height: 1, color: theme.MstrokeColor),
          _summaryRow(
            theme,
            hasVat ? 'Subtotal (ex VAT)' : 'Subtotal',
            '£${subtotalToDisplay.toStringAsFixed(2)}',
          ),
          if (discountAmount > 0) ...[
            Divider(height: 1, color: theme.MstrokeColor),
            _summaryRow(
              theme,
              'Overall Discount (${job.discountType == 'percentage' || job.discountType == 'percent' ? '${job.discountValue?.toStringAsFixed(job.discountValue! % 1 == 0 ? 0 : 2)}%' : 'Fixed'})',
              '-£${discountAmount.toStringAsFixed(2)}',
              valueColor: Colors.red,
            ),
          ],
          if (hasVat) ...[
            Divider(height: 1, color: theme.MstrokeColor),
            _summaryRow(
              theme,
              'VAT (${vatCalc?['rateLabel'] ?? '0%'})',
              '£${(vatCalc?['vat'] ?? 0).toStringAsFixed(2)}',
              valueColor: Colors.green,
            ),
          ],
          Divider(height: 1, color: theme.MstrokeColor),
          _summaryRow(
            theme,
            'Total Amount',
            '£${finalTotal.toStringAsFixed(2)}',
          ),
          Divider(height: 1, color: theme.MstrokeColor),
          _summaryRow(
            theme,
            'Amount Paid',
            '£${c.amountPaid.toStringAsFixed(2)}',
            valueColor: Colors.green,
          ),
          Divider(height: 1, color: theme.MstrokeColor),
          _summaryRow(
            theme,
            'Outstanding Balance',
            '£${rAmnt.toStringAsFixed(2)}',
            valueColor: rAmnt > 0 ? Colors.red : Colors.green,
          ),
          if (vatMeta['vatNumber'].toString().isNotEmpty) ...[
            Divider(height: 1, color: theme.MstrokeColor),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Center(
                child: Text(
                  'VAT Reg No: ${vatMeta['vatNumber']}',
                  style: TextStyle(fontSize: 10, color: theme.MsecondaryText),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  double _calculateDiscount(dynamic job, Map<String, dynamic>? vatCalc, double subtotal) {
    if (vatCalc != null && vatCalc.containsKey('discountAmount')) {
      return (vatCalc['discountAmount'] as num).toDouble();
    }
    double discountValue = job.discountValue ?? 0.0;
    if (discountValue <= 0) return 0.0;
    if (job.discountType == 'percentage' || job.discountType == 'percent') {
      return subtotal * (discountValue / 100);
    }
    return discountValue;
  }

  Widget _summaryRow(
    ThemeConfig theme,
    String label,
    String value, {
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 13, color: theme.MsecondaryText),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              color: valueColor ?? theme.MprimaryText,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // ── 6. Payment History Card ──────────────────────────────────────────
  Widget _buildPaymentHistoryCard(
    BuildContext context,
    JobDetailsController c,
  ) {
    final theme = ThemeConfig(context);
    final records = c.jobData.value?.paymentRecords ?? [];

    return Container(
      width: double.infinity,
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
            children: [
              Icon(Icons.history_rounded, size: 18, color: theme.MprimaryText),
              10.width,
              Text(
                'Payment History',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: theme.MprimaryText,
                ),
              ),
            ],
          ),
          14.height,
          ...records.reversed.map((recordRaw) {
            final record = Map<String, dynamic>.from(recordRaw);
            final amount = (record['amount'] as num? ?? 0).toDouble();
            final status = record['status']?.toString() ?? 'unknown';
            final receiptNumber = (record['receiptNumber'] ?? record['id'] ?? '').toString();
            final rawMethodLabel = c.getPaymentMethodLabel(record['paymentMethod']?.toString() ?? '');
            String methodLabel = rawMethodLabel;
            if (methodLabel.toLowerCase() == 'cash') {
              methodLabel = 'Cash Payment';
            }
            final rejectionReason = record['rejectionReason']?.toString() ?? '';
            final allocType = record['invoiceAllocation'] is Map
                ? record['invoiceAllocation']['invoiceType']?.toString()
                : null;
            final invoiceType = allocType ?? record['invoiceType']?.toString();
            final providerMeta = record['providerMetadata'] is Map
                ? Map<String, dynamic>.from(record['providerMetadata'])
                : null;
            final xeroSyncStatus = providerMeta?['xeroSyncStatus']?.toString();

            DateTime? date;
            if (record['createdAt'] is Timestamp) {
              date = (record['createdAt'] as Timestamp).toDate();
            } else if (record['createdAt'] != null) {
              date = DateTime.tryParse(record['createdAt'].toString());
            }

            DateTime? verifiedDate;
            if (record['verifiedAt'] is Timestamp) {
              verifiedDate = (record['verifiedAt'] as Timestamp).toDate();
            } else if (record['verifiedAt'] != null) {
              verifiedDate = DateTime.tryParse(record['verifiedAt'].toString());
            } else if (status == 'verified') {
              verifiedDate = date;
            }

            final String formattedPaidDate = date != null
                ? DateFormat("dd MMMM yyyy 'at' HH:mm").format(date)
                : 'N/A';
            final String? formattedVerifiedDate =
                (status == 'verified' && (verifiedDate != null || date != null))
                    ? DateFormat("dd MMMM yyyy 'at' HH:mm")
                        .format(verifiedDate ?? date!)
                    : null;

            final bool canResendReceipt = (status == 'verified' || status == 'succeeded') && receiptNumber.isNotEmpty;

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: theme.MprimaryBackground,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: theme.MstrokeColor),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '£${amount.toStringAsFixed(2)}',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: theme.MprimaryText,
                                ),
                              ),
                              4.height,
                              Text(
                                'Paid on $formattedPaidDate',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: theme.MsecondaryText,
                                ),
                              ),
                              if (formattedVerifiedDate != null) ...[
                                2.height,
                                Text(
                                  'Verified on $formattedVerifiedDate',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: theme.MsecondaryText,
                                  ),
                                ),
                              ],
                              if (methodLabel.isNotEmpty) ...[
                                2.height,
                                Text(
                                  'via $methodLabel',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: theme.MsecondaryText,
                                  ),
                                ),
                              ],
                              if (invoiceType != null && invoiceType.isNotEmpty) ...[
                                2.height,
                                Text(
                                  'Invoice: ${invoiceType[0].toUpperCase()}${invoiceType.substring(1)}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: theme.MsecondaryText,
                                  ),
                                ),
                              ],
                              if (rejectionReason.isNotEmpty) ...[
                                4.height,
                                Text(
                                  'Rejection Reason: $rejectionReason',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.red,
                                  ),
                                ),
                              ],
                              if (receiptNumber.isNotEmpty) ...[
                                6.height,
                                Row(
                                  children: [
                                    Icon(
                                      Icons.receipt_outlined,
                                      size: 13,
                                      color: Colors.blue.shade400,
                                    ),
                                    4.width,
                                    Text(
                                      'Receipt: $receiptNumber',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.blue.shade400,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            _statusChip(
                              c.getStatusLabel(status),
                              c.getPaymentStatusColor(status),
                            ),
                            if (xeroSyncStatus != null &&
                                xeroSyncStatus.isNotEmpty) ...[
                              4.height,
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: (xeroSyncStatus == 'synced'
                                          ? Colors.green
                                          : (xeroSyncStatus == 'failed'
                                              ? Colors.red
                                              : Colors.blue))
                                      .withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: (xeroSyncStatus == 'synced'
                                            ? Colors.green
                                            : (xeroSyncStatus == 'failed'
                                                ? Colors.red
                                                : Colors.blue))
                                        .withValues(alpha: 0.3),
                                    width: 0.8,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      xeroSyncStatus == 'synced'
                                          ? Icons.check_circle_outline
                                          : (xeroSyncStatus == 'failed'
                                              ? Icons.error_outline
                                              : Icons.sync),
                                      size: 10,
                                      color: xeroSyncStatus == 'synced'
                                          ? Colors.green
                                          : (xeroSyncStatus == 'failed'
                                              ? Colors.red
                                              : Colors.blue),
                                    ),
                                    4.width,
                                    Text(
                                      xeroSyncStatus == 'synced'
                                          ? 'Xero Synced'
                                          : (xeroSyncStatus == 'failed'
                                              ? 'Xero Failed'
                                              : 'Xero Syncing'),
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: xeroSyncStatus == 'synced'
                                            ? Colors.green
                                            : (xeroSyncStatus == 'failed'
                                                ? Colors.red
                                                : Colors.blue),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                    if (canResendReceipt) ...[
                      12.height,
                      const Divider(height: 1),
                      10.height,
                      Obx(() {
                        final isResendingThis = c.isResendingReceipt.value && c.resendingReceiptId.value == receiptNumber;
                        return SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: isResendingThis
                                ? null
                                : () async {
                                    final confirm = await Get.dialog<bool>(
                                      AlertDialog(
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(14),
                                        ),
                                        backgroundColor: theme.McardBackground,
                                        title: Text(
                                          'Resend Receipt',
                                          style: TextStyle(
                                            color: theme.MprimaryText,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                          ),
                                        ),
                                        content: Text(
                                          'Are you sure you want to resend this receipt to the customer?',
                                          style: TextStyle(
                                            color: theme.MsecondaryText,
                                            fontSize: 14,
                                          ),
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Get.back(result: false),
                                            child: Text(
                                              'Cancel',
                                              style: TextStyle(
                                                color: theme.MsecondaryText,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                          ElevatedButton(
                                            onPressed: () => Get.back(result: true),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: Colors.blue.shade600,
                                              foregroundColor: Colors.white,
                                              elevation: 0,
                                              shape: RoundedRectangleBorder(
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                            ),
                                            child: const Text(
                                              'OK',
                                              style: TextStyle(fontWeight: FontWeight.bold),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (confirm == true) {
                                      c.resendReceiptEmail(receiptNumber);
                                    }
                                  },
                            icon: isResendingThis
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.blue,
                                    ),
                                  )
                                : const Icon(Icons.send_rounded, size: 14),
                            label: Text(
                              isResendingThis ? 'Sending...' : 'Email Receipt to Customer',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.blue.shade700,
                              backgroundColor: Colors.blue.withValues(alpha: 0.05),
                              side: BorderSide(color: Colors.blue.shade300),
                              padding: const EdgeInsets.symmetric(vertical: 9),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  // ── Shared Helpers ─────────────────────────────────────────────────
  Widget _statusChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  void _showRecordPaymentSheet(
    BuildContext context,
    JobDetailsController c,
    num rAmnt,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => FractionallySizedBox(
        heightFactor: 0.8,
        child: _RecordPaymentSheet(
          controller: c,
          remainingAmount: rAmnt.toDouble(),
          totalAmount: c.totalAmount,
          alreadyPaid: c.amountPaid,
        ),
      ),
    );
  }

  Widget _buildUnavailablePlaceholder(BuildContext context, ThemeConfig theme) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(20),
      child: DottedBorder(
        options: RoundedRectDottedBorderOptions(
          color: theme.MstrokeColor,
          strokeWidth: 1,
          dashPattern: const [6, 4],
          radius: const Radius.circular(12),
          padding: EdgeInsets.zero,
        ),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 20),
          decoration: BoxDecoration(
            color: theme.McardBackground,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.credit_card_outlined,
                  color: primary,
                  size: 32,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Payments Unavailable',
                style: AppStyle.tx14W4001111.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: theme.MprimaryText,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Create a quote to enable payment tracking and invoicing.',
                textAlign: TextAlign.center,
                style: AppStyle.tx14W4001111.copyWith(
                  color: theme.MsecondaryText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecordPaymentSheet extends StatefulWidget {
  final JobDetailsController controller;
  final double remainingAmount;
  final double totalAmount;
  final double alreadyPaid;

  const _RecordPaymentSheet({
    required this.controller,
    required this.remainingAmount,
    required this.totalAmount,
    required this.alreadyPaid,
  });

  @override
  State<_RecordPaymentSheet> createState() => _RecordPaymentSheetState();
}

class _RecordPaymentSheetState extends State<_RecordPaymentSheet> {
  late TextEditingController amountCtrl;
  late TextEditingController notesCtrl;
  late TextEditingController referenceCtrl;
  String selectedMethod = 'Cash Payment';
  DateTime selectedDate = DateTime.now();
  bool isSubmitting = false;

  @override
  void initState() {
    super.initState();
    amountCtrl = TextEditingController(
      text: widget.remainingAmount > 0
          ? widget.remainingAmount.toStringAsFixed(2)
          : '',
    );
    notesCtrl = TextEditingController();
    referenceCtrl = TextEditingController();

    final allowed = widget.controller.jobData.value?.allowedPaymentMethods;
    if (allowed != null && allowed.isNotEmpty) {
      String m = allowed.first.toString().toLowerCase();
      if (m.contains('cash')) selectedMethod = 'Cash Payment';
      if (m.contains('bank')) selectedMethod = 'Bank Transfer';
      if (m.contains('online')) selectedMethod = 'Online Payment';
    }
  }

  @override
  void dispose() {
    amountCtrl.dispose();
    notesCtrl.dispose();
    referenceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final allowed =
        widget.controller.jobData.value?.allowedPaymentMethods ?? [];

    return Container(
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 24,
        bottom:
            MediaQuery.of(context).viewInsets.bottom +
            MediaQuery.of(context).padding.bottom +
            20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.account_balance_wallet_outlined,
                            color: Colors.green,
                            size: 24,
                          ),
                          8.width,
                          Text(
                            'Record Manual Payment',
                            style: TextStyle(
                              color: theme.MprimaryText,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      4.height,
                      Text(
                        'Remaining Balance: £${widget.remainingAmount.toStringAsFixed(2)}',
                        style: TextStyle(
                          color: theme.MsecondaryText,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Icon(
                    Icons.close,
                    color: theme.MsecondaryText,
                    size: 20,
                  ),
                ),
              ],
            ),
            16.height,

            // Allowed Methods Chips (Informational)
            if (allowed.isNotEmpty) ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: allowed.map((m) {
                  String lbl = widget.controller.getPaymentMethodLabel(
                    m.toString(),
                  );
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.05),
                      border: Border.all(
                        color: Colors.green.withValues(alpha: 0.3),
                      ),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          lbl.toLowerCase().contains('cash')
                              ? Icons.payments_outlined
                              : lbl.toLowerCase().contains('bank')
                              ? Icons.account_balance_outlined
                              : Icons.credit_card,
                          size: 14,
                          color: Colors.green,
                        ),
                        4.width,
                        Text(
                          lbl,
                          style: const TextStyle(
                            color: Colors.green,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
              16.height,
            ],

            // Info Box
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.05),
                border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.email_outlined,
                    color: Colors.blue,
                    size: 18,
                  ),
                  8.width,
                  Expanded(
                    child: Text(
                      'A payment receipt will be automatically sent to the customer via email when you submit this payment.',
                      style: TextStyle(
                        color: Colors.blue.shade700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            20.height,

            // Amount Input
            Text(
              'Payment Amount *',
              style: TextStyle(color: theme.MsecondaryText, fontSize: 12),
            ),
            8.height,
            TextField(
              controller: amountCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              style: TextStyle(color: theme.MprimaryText),
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                prefixIcon: Container(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    '£',
                    style: TextStyle(fontSize: 18, color: theme.MsecondaryText),
                  ),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: theme.MstrokeColor),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: theme.MstrokeColor),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: theme.MstrokeColor),
                ),
              ),
            ),
            4.height,
            Text(
              'Maximum: £${widget.remainingAmount.toStringAsFixed(2)}',
              style: TextStyle(color: theme.MsecondaryText, fontSize: 10),
            ),
            20.height,

            // Payment Method Radios
            Text(
              'Payment Method *',
              style: TextStyle(color: theme.MsecondaryText, fontSize: 12),
            ),
            8.height,
            ...['Cash Payment', 'Bank Transfer', 'Online Payment']
                .where((m) {
                  if (allowed.isEmpty) return true;
                  return allowed.any((a) {
                    String lbl = widget.controller
                        .getPaymentMethodLabel(a.toString())
                        .toLowerCase();
                    return m.toLowerCase().contains(lbl.split(' ').first);
                  });
                })
                .map(
                  (m) => GestureDetector(
                    onTap: () => setState(() => selectedMethod = m),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: selectedMethod == m
                            ? Colors.green.withValues(alpha: 0.05)
                            : Colors.transparent,
                        border: Border.all(
                          color: selectedMethod == m
                              ? Colors.green
                              : theme.MstrokeColor,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            selectedMethod == m
                                ? Icons.radio_button_checked
                                : Icons.radio_button_off,
                            color: selectedMethod == m
                                ? Colors.green
                                : theme.MsecondaryText,
                            size: 20,
                          ),
                          12.width,
                          Icon(
                            m.contains('Cash')
                                ? Icons.payments_outlined
                                : m.contains('Bank')
                                ? Icons.account_balance_outlined
                                : Icons.credit_card,
                            size: 18,
                            color: theme.MprimaryText,
                          ),
                          8.width,
                          Text(
                            m,
                            style: TextStyle(
                              color: theme.MprimaryText,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            12.height,

            // Payment Date
            Text(
              'Payment Date *',
              style: TextStyle(color: theme.MsecondaryText, fontSize: 12),
            ),
            8.height,
            GestureDetector(
              onTap: () async {
                final now = DateTime.now();
                final date = await showDatePicker(
                  context: context,
                  initialDate: selectedDate.isAfter(now) ? now : selectedDate,
                  firstDate: DateTime(2000),
                  lastDate: now,
                  builder: (context, child) {
                    return Theme(
                      data: Theme.of(context).copyWith(
                        colorScheme: theme.isDarkMode
                            ? ColorScheme.dark(primary: Colors.green)
                            : ColorScheme.light(primary: Colors.green),
                      ),
                      child: child!,
                    );
                  },
                );
                if (date != null) setState(() => selectedDate = date);
              },
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(color: theme.MstrokeColor),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.calendar_today_outlined,
                          color: theme.MsecondaryText,
                          size: 18,
                        ),
                        12.width,
                        Text(
                          DateFormat('MM/dd/yyyy').format(selectedDate),
                          style: TextStyle(color: theme.MprimaryText),
                        ),
                      ],
                    ),
                    Icon(Icons.arrow_drop_down, color: theme.MsecondaryText),
                  ],
                ),
              ),
            ),
            20.height,

            // Reference Number
            if (selectedMethod.contains('Bank')) ...[
              Text(
                'Reference Number (Optional)',
                style: TextStyle(color: theme.MsecondaryText, fontSize: 12),
              ),
              8.height,
              TextField(
                controller: referenceCtrl,
                style: TextStyle(color: theme.MprimaryText),
                decoration: InputDecoration(
                  prefixIcon: Icon(
                    Icons.numbers,
                    color: theme.MsecondaryText,
                    size: 18,
                  ),
                  hintText: 'Transaction reference number',
                  hintStyle: TextStyle(
                    color: theme.MsecondaryText,
                    fontSize: 14,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: theme.MstrokeColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: theme.MstrokeColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: theme.MstrokeColor),
                  ),
                ),
              ),
              20.height,
            ],

            // Notes
            Text(
              'Notes (Optional)',
              style: TextStyle(color: theme.MsecondaryText, fontSize: 12),
            ),
            8.height,
            TextField(
              controller: notesCtrl,
              maxLines: 3,
              style: TextStyle(color: theme.MprimaryText),
              decoration: InputDecoration(
                hintText: 'Add any additional notes...',
                hintStyle: TextStyle(color: theme.MsecondaryText, fontSize: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: theme.MstrokeColor),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: theme.MstrokeColor),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: theme.MstrokeColor),
                ),
              ),
            ),
            20.height,

            // Summary
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.MsecondaryBackground,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Job Total:',
                        style: TextStyle(
                          color: theme.MsecondaryText,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        '£${widget.totalAmount.toStringAsFixed(2)}',
                        style: TextStyle(
                          color: theme.MprimaryText,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                  8.height,
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Already Paid:',
                        style: TextStyle(
                          color: theme.MsecondaryText,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        '£${widget.alreadyPaid.toStringAsFixed(2)}',
                        style: TextStyle(color: Colors.green, fontSize: 13),
                      ),
                    ],
                  ),
                  8.height,
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'This Payment:',
                        style: TextStyle(
                          color: theme.MsecondaryText,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        '£${(double.tryParse(amountCtrl.text) ?? 0).toStringAsFixed(2)}',
                        style: TextStyle(
                          color: Colors.blue.shade700,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'New Balance:',
                        style: TextStyle(
                          color: theme.MprimaryText,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '£${(widget.remainingAmount - (double.tryParse(amountCtrl.text) ?? 0)).clamp(0, double.infinity).toStringAsFixed(2)}',
                        style: TextStyle(
                          color: theme.MprimaryText,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            24.height,

            // Buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: BorderSide(color: theme.MstrokeColor),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      'Cancel',
                      style: TextStyle(color: theme.MprimaryText),
                    ),
                  ),
                ),
                16.width,
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: isSubmitting
                        ? null
                        : () async {
                            final amountStr = amountCtrl.text.trim();
                            if (amountStr.isEmpty) {
                              AppSnackbar().show(
                                title: 'Validation Error',
                                message: 'Please enter a payment amount',
                                type: SnackType.error,
                              );
                              return;
                            }

                            final amt = double.tryParse(amountStr) ?? 0;
                            if (amt <= 0) {
                              AppSnackbar().show(
                                title: 'Validation Error',
                                message:
                                    'Please enter a valid amount greater than 0',
                                type: SnackType.error,
                              );
                              return;
                            }

                            if (amt > widget.remainingAmount + 0.01) {
                              AppSnackbar().show(
                                title: 'Validation Error',
                                message:
                                    'Payment amount cannot exceed remaining balance of £${widget.remainingAmount.toStringAsFixed(2)}',
                                type: SnackType.error,
                              );
                              return;
                            }

                            if (selectedMethod.isEmpty) {
                              AppSnackbar().show(
                                title: 'Validation Error',
                                message: 'Please select a payment method',
                                type: SnackType.error,
                              );
                              return;
                            }

                            final nowTime = DateTime.now();
                            final todayEnd = DateTime(
                              nowTime.year,
                              nowTime.month,
                              nowTime.day,
                              23,
                              59,
                              59,
                            );
                            if (selectedDate.isAfter(todayEnd)) {
                              AppSnackbar().show(
                                title: 'Validation Error',
                                message: 'Payment date cannot be in the future',
                                type: SnackType.error,
                              );
                              return;
                            }

                            setState(() {
                              isSubmitting = true;
                            });

                            // Convert display label to database key
                            String methodKey = 'cash';
                            if (selectedMethod.contains('Bank')) {
                              methodKey = 'bank_transfer';
                            } else if (selectedMethod.contains('Online')) {
                              methodKey = 'online_payment';
                            }

                            if (Navigator.canPop(context)) {
                              Navigator.pop(context);
                            }

                            await widget.controller.recordManualPayment(
                              amount: amt,
                              method: methodKey,
                              paymentDate: selectedDate,
                              notes: notesCtrl.text.trim(),
                              referenceNumber: referenceCtrl.text.trim(),
                            );
                          },
                    icon: isSubmitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(
                            Icons.check_circle_outline,
                            color: Colors.white,
                            size: 18,
                          ),
                    label: Text(
                      isSubmitting ? 'Submitting...' : 'Submit Payment',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      disabledBackgroundColor: Colors.green.withValues(
                        alpha: 0.6,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 0,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PaymentVerificationSheet extends StatefulWidget {
  final JobDetailsController controller;
  final Map<String, dynamic> payment;

  const _PaymentVerificationSheet({
    required this.controller,
    required this.payment,
  });

  @override
  State<_PaymentVerificationSheet> createState() =>
      _PaymentVerificationSheetState();
}

class _PaymentVerificationSheetState extends State<_PaymentVerificationSheet> {
  bool _isProcessing = false;
  bool _showRejectForm = false;
  final TextEditingController _reasonController = TextEditingController();

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _handleVerify(bool approve) async {
    if (!approve && _reasonController.text.trim().isEmpty) {
      AppSnackbar().show(
        title: "Validation Error",
        message: "Please provide a reason for rejection.",
        type: SnackType.warning,
      );
      return;
    }

    setState(() => _isProcessing = true);
    try {
      final recordToUpdate = Map<String, dynamic>.from(widget.payment);
      if (!approve && _reasonController.text.trim().isNotEmpty) {
        recordToUpdate['rejectionReason'] = _reasonController.text.trim();
      }
      await widget.controller.verifyPayment(recordToUpdate, approve);
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  IconData _getPaymentMethodIcon(String methodKey) {
    switch (methodKey.toLowerCase()) {
      case 'cash':
        return Icons.payments_outlined;
      case 'bank_transfer':
      case 'bank':
        return Icons.account_balance_outlined;
      case 'online_payment':
      case 'online':
        return Icons.credit_card_outlined;
      default:
        return Icons.credit_card_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final payment = widget.payment;
    final job = widget.controller.jobData.value;

    final double amount = (payment['amount'] as num? ?? 0).toDouble();
    final String rawMethod = payment['paymentMethod']?.toString() ?? '';
    final String methodLabel = widget.controller.getPaymentMethodLabel(
      rawMethod,
    );
    final String invoiceType =
        (payment['invoiceAllocation'] is Map
            ? payment['invoiceAllocation']['invoiceType']?.toString()
            : null) ??
        payment['invoiceType']?.toString() ??
        'payment';
    final String notes = payment['notes']?.toString() ?? '';
    final String customerName = job?.customerName ?? 'Customer';

    DateTime? notificationDate;
    if (payment['createdAt'] is Timestamp) {
      notificationDate = (payment['createdAt'] as Timestamp).toDate();
    } else if (payment['createdAt'] != null) {
      notificationDate = DateTime.tryParse(payment['createdAt'].toString());
    }

    return Container(
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: 20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Drag Handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: theme.MstrokeColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // Header Section (Clock Icon + Title + Subtitle + Close Button)
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.amber.shade100,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.access_time_rounded,
                    color: Colors.amber.shade800,
                    size: 24,
                  ),
                ),
                12.width,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Verify Payment',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: theme.MprimaryText,
                        ),
                      ),
                      2.height,
                      Text(
                        'Review customer payment notification',
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.MsecondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(
                    Icons.close_rounded,
                    color: theme.MsecondaryText,
                    size: 20,
                  ),
                  padding: EdgeInsets.zero,
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            16.height,

            // Main Content Area
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Payment Details Grid/Box
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: theme.MsecondaryBackground,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: theme.MstrokeColor),
                      ),
                      child: Column(
                        children: [
                          // Amount Row
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Amount',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: theme.MsecondaryText,
                                ),
                              ),
                              Text(
                                '£${amount.toStringAsFixed(2)}',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: theme.MprimaryText,
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 16),

                          // Payment Method Row
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Payment Method',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: theme.MsecondaryText,
                                ),
                              ),
                              Row(
                                children: [
                                  Icon(
                                    _getPaymentMethodIcon(rawMethod),
                                    size: 16,
                                    color: theme.MprimaryText,
                                  ),
                                  6.width,
                                  Text(
                                    methodLabel,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: theme.MprimaryText,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const Divider(height: 16),

                          // Invoice Type Row
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Invoice Type',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: theme.MsecondaryText,
                                ),
                              ),
                              Text(
                                '${invoiceType[0].toUpperCase()}${invoiceType.substring(1)}',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: theme.MprimaryText,
                                ),
                              ),
                            ],
                          ),

                          // Notification Date Row
                          if (notificationDate != null) ...[
                            const Divider(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Notification Date',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: theme.MsecondaryText,
                                  ),
                                ),
                                Text(
                                  DateFormat(
                                    'd MMM yyyy, HH:mm',
                                  ).format(notificationDate),
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: theme.MprimaryText,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    12.height,

                    // 2. Customer Notification Info Box (Blue)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF), // Blue 50
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFBFDBFE)),
                      ),
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: '$customerName ',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1E3A8A),
                              ),
                            ),
                            const TextSpan(
                              text:
                                  "has notified you that they've completed this payment.",
                              style: TextStyle(
                                fontSize: 13,
                                color: Color(0xFF1E40AF),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    12.height,

                    // 3. Notes Box (if present)
                    if (notes.isNotEmpty) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: theme.MsecondaryBackground,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: theme.MstrokeColor),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Notes:',
                              style: TextStyle(
                                fontSize: 11,
                                color: theme.MsecondaryText,
                              ),
                            ),
                            4.height,
                            Text(
                              '"$notes"',
                              style: TextStyle(
                                fontSize: 13,
                                color: theme.MprimaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      12.height,
                    ],

                    // 4. Warning Alert Box
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB), // Amber 50
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFFDE68A)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.warning_amber_rounded,
                            size: 18,
                            color: Color(0xFFD97706),
                          ),
                          8.width,
                          const Expanded(
                            child: Text(
                              "Please verify that you have received this payment before accepting. Accepting will update the job's payment status.",
                              style: TextStyle(
                                fontSize: 12,
                                color: Color(0xFF92400E),
                                height: 1.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // 5. Rejection Reason Text Area (when showRejectForm is true)
                    if (_showRejectForm) ...[
                      16.height,
                      Row(
                        children: [
                          Text(
                            'Reason for rejection',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: theme.MprimaryText,
                            ),
                          ),
                          const Text(
                            ' *',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.red,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      8.height,
                      TextField(
                        controller: _reasonController,
                        maxLines: 3,
                        style: TextStyle(
                          color: theme.MprimaryText,
                          fontSize: 13,
                        ),
                        decoration: InputDecoration(
                          hintText:
                              'e.g., Payment not received in bank account...',
                          hintStyle: TextStyle(
                            color: theme.MsecondaryText,
                            fontSize: 13,
                          ),
                          filled: true,
                          fillColor: theme.MsecondaryBackground,
                          contentPadding: const EdgeInsets.all(12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: theme.MstrokeColor),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(color: Colors.red),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            16.height,

            // Bottom Action Buttons
            if (_isProcessing)
              const Center(child: CircularProgressIndicator())
            else if (!_showRejectForm) ...[
              // Accept & Verify Payment Button (Solid Green)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _handleVerify(true),
                  icon: const Icon(
                    Icons.check_circle_outline,
                    size: 18,
                    color: Colors.white,
                  ),
                  label: const Text(
                    'Accept & Verify Payment',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF16A34A), // Green 600
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
              10.height,

              // Reject Payment Button (Light Pink Background / Red Text)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => setState(() => _showRejectForm = true),
                  icon: const Icon(
                    Icons.highlight_off_rounded,
                    size: 18,
                    color: Color(0xFFDC2626),
                  ),
                  label: const Text(
                    'Reject Payment',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFDC2626),
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFEF2F2), // Red 50
                    foregroundColor: const Color(0xFFDC2626), // Red 600
                    elevation: 0,
                    side: const BorderSide(color: Color(0xFFFCA5A5)), // Red 300
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
              10.height,

              // Review Later Button (Outlined Gray)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.MprimaryText,
                    side: BorderSide(color: theme.MstrokeColor),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Review Later',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ] else ...[
              // Confirm Rejection Button (Solid Red)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _handleVerify(false),
                  icon: const Icon(
                    Icons.highlight_off_rounded,
                    size: 18,
                    color: Colors.white,
                  ),
                  label: const Text(
                    'Confirm Rejection',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFDC2626), // Red 600
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
              10.height,

              // Cancel Button (Outlined Gray)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () {
                    setState(() {
                      _showRejectForm = false;
                      _reasonController.clear();
                    });
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.MprimaryText,
                    side: BorderSide(color: theme.MstrokeColor),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
