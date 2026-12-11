import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/app_style.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/job_details_controller.dart';
import 'package:day_done/controller/owner/settings/settings_controller.dart';
import 'package:day_done/extenstion/size_box.dart';
import 'package:day_done/model/home_job_model.dart';
import 'package:day_done/model/payment_setup.dart';
import 'package:day_done/widget/payment_setup_note.dart';
import 'package:day_done/views/job/widget/tab_view/inline_quote_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class QuoteTabView extends StatelessWidget {
  const QuoteTabView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.find<JobDetailsController>();

    return Obx(() {
      final job = c.jobData.value;
      if (job == null) return const SizedBox.shrink();

      final showQuoteUI =
          job.hasQuote == true ||
          job.quoteMode == 'send' ||
          c.jobTasks.isNotEmpty ||
          (job.hasQuote != false && job.status != 'created');
      final isLocked = c.isJobLocked;

      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!showQuoteUI)
              _buildNoQuotePlaceholder(context, c, isLocked)
            else ...[
              // ─── 1. Line Items Section ─────────────────────────────
              _buildLineItemsSection(context, c, isLocked),
              16.height,

              // ─── 2. Quote Settings / Status Section ─────────────────
              _buildQuoteSettingsSection(context, c),
              16.height,

              // ─── 3. Payment Terms & Methods ─────────────────────────
              _buildPaymentTermsAndMethods(context, c),
              16.height,

              // ─── 4. Overall Job Discount ─────────────────────────
              Obx(() => _buildOverallDiscountSection(context, c)),
              16.height,

              // ─── 5. Estimated Total Section ─────────────────────────
              // Wrapped in its own Obx so it reacts to tenantData arriving
              // asynchronously (needed for vatEnabled / vatSettings lookup).
              Obx(() => _buildEstimatedTotal(context, c)),
              20.height,

              // ─── 6. Payment History Section ─────────────────────────
              if (job.paymentRecords != null &&
                  job.paymentRecords!.isNotEmpty) ...[
                _buildPaymentHistoryCard(context, c),
                20.height,
              ],
            ],
          ],
        ),
      );
    });
  }

  Widget _buildNoQuotePlaceholder(
    BuildContext context,
    JobDetailsController c,
    bool isLocked,
  ) {
    final theme = ThemeConfig(context);
    final isDark = theme.isDarkMode;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.description_outlined,
              color: isDark ? Colors.grey.shade400 : const Color(0xFF64748B),
              size: 40,
            ),
          ),
          20.height,
          Text(
            'No Quote Created',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: theme.MprimaryText,
            ),
          ),
          8.height,
          Text(
            'Create a quote to add line items, payment terms, and send to your customer.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: theme.MsecondaryText,
              height: 1.5,
            ),
          ),
          if (!isLocked) ...[
            24.height,
            ElevatedButton(
              onPressed: () => c.enableQuoteMode(),
              style: ElevatedButton.styleFrom(
                backgroundColor: c.jobData.value?.isSiteVisit == true
                    ? const Color(0xFF9333EA)
                    : primary,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'Create Quote',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLineItemsSection(
    BuildContext context,
    JobDetailsController c,
    bool isLocked,
  ) {
    return InlineQuoteEditor(controller: c, isLocked: isLocked);
  }

  Widget _buildQuoteSettingsSection(
    BuildContext context,
    JobDetailsController c,
  ) {
    final theme = ThemeConfig(context);
    final isDark = theme.isDarkMode;
    final isSiteVisit = c.jobData.value?.isSiteVisit == true;
    final quotePrimaryColor = isSiteVisit ? const Color(0xFF9333EA) : primary;

    if (c.jobData.value?.isSiteVisit == true) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF2E1065) : const Color(0xFFFAF5FF),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark ? const Color(0xFF581C87) : const Color(0xFFE9D5FF),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.info_outline, color: Color(0xFF9333EA), size: 22),
            12.width,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Draft Quote Prep (Site Visit Mode)',
                    style: TextStyle(
                      color: isDark
                          ? const Color(0xFFE9D5FF)
                          : const Color(0xFF7E22CE),
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  6.height,
                  Text(
                    'Line items entered here serve as a draft quote preparation for this site visit. Quotes cannot be sent to the customer until this card is converted to a standard Job Card.',
                    style: TextStyle(
                      color: isDark
                          ? const Color(0xFFD8B4FE)
                          : const Color(0xFF9333EA),
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (c.isRecurringInstance) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF2C1C0F) : const Color(0xFFFFF7ED),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark ? const Color(0xFF432C1B) : const Color(0xFFFED7AA),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              color: Color(0xFFEA580C),
              size: 22,
            ),
            12.width,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Quotation Sending Disabled',
                    style: TextStyle(
                      color: isDark
                          ? const Color(0xFFFED7AA)
                          : const Color(0xFFC2410C),
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  6.height,
                  Text(
                    'This job is part of a recurring series. Individual instances cannot send separate quotations to prevent duplicate series creation.',
                    style: TextStyle(
                      color: isDark
                          ? const Color(0xFFFDBA74)
                          : const Color(0xFFEA580C),
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // Determine Status Text & Color
    String statusText = 'No Quote Sent';
    Color statusColor = isDark
        ? const Color(0xFF60A5FA)
        : const Color(0xFF2563EB);
    final job = c.jobData.value!;
    if (job.rejectionReason.isNotEmpty) {
      statusText = 'Quote Declined';
      statusColor = isDark ? const Color(0xFFF87171) : Colors.red;
    } else if (job.acceptedByClient == true) {
      statusText = 'Quote Accepted';
      statusColor = isDark ? const Color(0xFF4ADE80) : Colors.green;
    } else if (job.status == 'waiting') {
      statusText = 'Waiting For Customer Response';
      statusColor = isDark ? const Color(0xFFFBBF24) : Colors.orange;
    }

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.McardBackground,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: theme.MstrokeColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.settings_outlined,
                    size: 18,
                    color: theme.MprimaryText,
                  ),
                  8.width,
                  Text(
                    'Quote Settings',
                    style: AppStyle.tx14W4001111.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: theme.MprimaryText,
                    ),
                  ),
                ],
              ),
              14.height,
              if (c.vatRefreshAvailable) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: theme.MstrokeColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Business VAT",
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: theme.MprimaryText,
                                  ),
                                ),
                                4.height,
                                Text(
                                  "A newer VAT configuration is available.",
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: theme.MsecondaryText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      12.height,
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: c.handleUseLatestVatSettings,
                          icon: const Icon(Icons.refresh, size: 16),
                          label: const Text(
                            'Refresh from Business Settings',
                            style: TextStyle(fontSize: 12),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: theme.MprimaryText,
                            side: BorderSide(color: theme.MstrokeColor),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                14.height,
              ],
              if (c.isRecurringInstance)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF450A0A)
                        : const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isDark
                          ? const Color(0xFF7F1D1D)
                          : const Color(0xFFFECACA),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(
                          color: Color(0xFFFEE2E2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.mail_outline_rounded,
                          size: 16,
                          color: Color(0xFFEF4444),
                        ),
                      ),
                      12.width,
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Quotation Sending Disabled",
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: isDark
                                    ? const Color(0xFFFCA5A5)
                                    : const Color(0xFF7F1D1D),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              "This job is part of a recurring series. Individual instances cannot send separate quotations to prevent duplicate series creation.",
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark
                                    ? const Color(0xFFF87171)
                                    : const Color(0xFFB91C1C),
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
              else if (job.status.toLowerCase() == 'created')
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark
                        ? (isSiteVisit
                              ? const Color(0xFF2E1065)
                              : const Color(0xFF1E3A8A).withValues(alpha: 0.15))
                        : (isSiteVisit
                              ? const Color(0xFFFAF5FF)
                              : const Color(0xFFEFF6FF)),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isDark
                          ? (isSiteVisit
                                ? const Color(0xFF581C87)
                                : const Color(
                                    0xFF3B82F6,
                                  ).withValues(alpha: 0.3))
                          : (isSiteVisit
                                ? const Color(0xFFE9D5FF)
                                : const Color(0xFFBFDBFE)),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            color: quotePrimaryColor,
                            size: 20,
                          ),
                          12.width,
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Quotation Sending",
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: theme.MprimaryText,
                                  ),
                                ),
                                6.height,
                                RichText(
                                  text: TextSpan(
                                    text: "When your quotation is ready, use ",
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: theme.MsecondaryText,
                                      height: 1.4,
                                    ),
                                    children: [
                                      TextSpan(
                                        text: "Job Actions -> Send Quotation",
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: theme.MprimaryText,
                                        ),
                                      ),
                                      const TextSpan(
                                        text:
                                            " to send it to your customer, or download a PDF copy for your own email.",
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      16.height,
                      Obx(() {
                        final downloadDisabled =
                            c.isDownloadingQuote.value ||
                            c.hasUnsavedChanges.value ||
                            c.jobTasks.isEmpty;
                        final sendDisabled =
                            c.isSendingQuote.value ||
                            c.isSavingChanges.value ||
                            c.jobTasks.isEmpty ||
                            c.jobData.value?.status == 'completed' ||
                            c.jobData.value?.status == 'cancelled';

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ElevatedButton.icon(
                              onPressed: sendDisabled
                                  ? null
                                  : () => c.sendQuotation(),
                              icon: c.isSendingQuote.value
                                  ? const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.send_rounded,
                                      size: 16,
                                      color: Colors.white,
                                    ),
                              label: Text(
                                c.isSendingQuote.value
                                    ? 'Sending Quote...'
                                    : 'Send Quote to Customer',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF2563EB),
                                disabledBackgroundColor: const Color(
                                  0xFF2563EB,
                                ).withValues(alpha: 0.5),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                elevation: 0,
                              ),
                            ),
                            10.height,
                            OutlinedButton.icon(
                              onPressed: downloadDisabled
                                  ? null
                                  : () {
                                      c.generateQuotePDF();
                                    },
                              icon: c.isDownloadingQuote.value
                                  ? SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: quotePrimaryColor,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.download_outlined,
                                      size: 18,
                                    ),
                              label: Text(
                                'Download Quote PDF',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: downloadDisabled
                                      ? (isDark
                                            ? const Color(0xFF64748B)
                                            : Colors.grey)
                                      : quotePrimaryColor,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: quotePrimaryColor,
                                disabledForegroundColor: isDark
                                    ? const Color(0xFF64748B)
                                    : Colors.grey,
                                side: BorderSide(
                                  color: downloadDisabled
                                      ? (isDark
                                            ? const Color(0xFF334155)
                                            : Colors.grey)
                                      : quotePrimaryColor,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                backgroundColor: isDark
                                    ? const Color(
                                        0xFF0F172A,
                                      ).withValues(alpha: 0.5)
                                    : Colors.white,
                              ),
                            ),
                            if (c.hasUnsavedChanges.value) ...[
                              6.height,
                              const Text(
                                "Save quotation changes before downloading.",
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.red,
                                ),
                              ),
                            ],
                          ],
                        );
                      }),
                    ],
                  ),
                )
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF1E293B)
                        : (isSiteVisit
                              ? const Color(0xFFFAF5FF)
                              : const Color(0xFFEFF6FF)),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isDark
                          ? const Color(0xFF334155)
                          : (isSiteVisit
                                ? const Color(0xFFE9D5FF)
                                : const Color(0xFFDBEAFE)),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LayoutBuilder(
                        builder: (context, constraints) {
                          // Resend only once sent; hasQuote just means a
                          // quotation exists.
                          final isWaiting =
                              job.status.toLowerCase() == 'waiting' ||
                              c.quotationSent.value;

                          // If NOT waiting (single button) and enough width available, show side-by-side like Web!
                          // If waiting (two buttons) or narrow screen, stack vertically with Wrap to prevent any overflow.
                          if (!isWaiting && constraints.maxWidth >= 280) {
                            return Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: _buildQuoteStatusText(
                                    theme,
                                    statusText,
                                    statusColor,
                                    job,
                                  ),
                                ),
                                8.width,
                                _buildDownloadQuoteButton(
                                  c,
                                  quotePrimaryColor,
                                  isDark,
                                ),
                              ],
                            );
                          }

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildQuoteStatusText(
                                theme,
                                statusText,
                                statusColor,
                                job,
                              ),
                              12.height,
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  _buildDownloadQuoteButton(
                                    c,
                                    quotePrimaryColor,
                                    isDark,
                                  ),
                                  if (isWaiting)
                                    _buildResendQuoteButton(c, job),
                                ],
                              ),
                            ],
                          );
                        },
                      ),
                      Obx(() {
                        if (c.hasUnsavedChanges.value &&
                            !c.isSendingQuote.value &&
                            job.status.toLowerCase() == 'waiting') {
                          return Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.warning_amber_rounded,
                                  size: 14,
                                  color: Color(0xFFD97706),
                                ),
                                6.width,
                                Expanded(
                                  child: Text(
                                    "Save your quotation changes before resending it to the customer.",
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: isDark
                                          ? const Color(0xFFFBBF24)
                                          : const Color(0xFFB45309),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      }),
                      if (job.rejectionReason.isNotEmpty) ...[
                        12.height,
                        const Divider(height: 1),
                        12.height,
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? (isSiteVisit
                                      ? const Color(0xFF2E1065)
                                      : const Color(
                                          0xFF1E3A8A,
                                        ).withValues(alpha: 0.15))
                                : (isSiteVisit
                                      ? const Color(0xFFFAF5FF)
                                      : const Color(0xFFEFF6FF)),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: isDark
                                  ? (isSiteVisit
                                        ? const Color(0xFF581C87)
                                        : const Color(
                                            0xFF3B82F6,
                                          ).withValues(alpha: 0.3))
                                  : (isSiteVisit
                                        ? const Color(0xFFE9D5FF)
                                        : const Color(0xFFBFDBFE)),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.info_outline_rounded,
                                color: quotePrimaryColor,
                                size: 18,
                              ),
                              8.width,
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "Next Step",
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: theme.MprimaryText,
                                      ),
                                    ),
                                    4.height,
                                    Text(
                                      "The customer has declined this quotation. Review their feedback above, update the quotation if required, then enable \"Send Updated Quote To Customer\" before saving your changes.",
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: theme.MsecondaryText,
                                        height: 1.4,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        12.height,
                        const Divider(height: 1),
                        12.height,
                      ],
                      Obx(() {
                        final currentJob = c.jobData.value;
                        if (currentJob == null) return const SizedBox.shrink();

                        final showCheckbox =
                            !c.isJobLocked &&
                            !c.isJobFullyPaidAndCompleted &&
                            (currentJob.status.toLowerCase() == 'scheduled' ||
                                currentJob.rejectionReason.isNotEmpty);

                        if (!showCheckbox) return const SizedBox.shrink();

                        final isChecked = currentJob.sendQuote == true;
                        final labelText =
                            (currentJob.acceptedByClient == true ||
                                currentJob.rejectionReason.isNotEmpty)
                            ? "Send Updated Quote To Customer"
                            : "Send Quote To Customer";

                        return GestureDetector(
                          onTap: () {
                            if (c.jobTasks.isEmpty) {
                              AppSnackbar().show(
                                title: "Warning",
                                message:
                                    "Please add line items before sending the quote",
                                type: SnackType.warning,
                              );
                              return;
                            }
                            c.markUnsavedChange(
                              'sendQuote',
                              isChecked ? null : true,
                            );
                          },
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 20,
                                height: 20,
                                child: Checkbox(
                                  value: isChecked,
                                  onChanged: (val) {
                                    if (c.jobTasks.isEmpty) {
                                      AppSnackbar().show(
                                        title: "Warning",
                                        message:
                                            "Please add line items before sending the quote",
                                        type: SnackType.warning,
                                      );
                                      return;
                                    }
                                    c.markUnsavedChange(
                                      'sendQuote',
                                      (val == true) ? true : null,
                                    );
                                  },
                                  activeColor: primary,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              ),
                              10.width,
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      labelText,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: theme.MprimaryText,
                                      ),
                                    ),
                                    2.height,
                                    Text(
                                      "If enabled, saving changes will send a new quotation to the customer and move the job back to Waiting status.",
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: theme.MsecondaryText,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              16.height,
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildQuoteStatusText(
    ThemeConfig theme,
    String statusText,
    Color statusColor,
    HomeJobModel job,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quote Status',
          style: TextStyle(
            fontSize: 12,
            color: theme.MsecondaryText,
            fontWeight: FontWeight.bold,
          ),
        ),
        4.height,
        Text(
          statusText,
          style: TextStyle(
            fontSize: 13,
            color: statusColor,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (job.rejectionReason.isNotEmpty) ...[
          8.height,
          Text(
            'Reason: ${job.rejectionReason}',
            style: const TextStyle(
              fontSize: 12,
              color: Colors.red,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildDownloadQuoteButton(
    JobDetailsController c,
    Color quotePrimaryColor,
    bool isDark,
  ) {
    return Obx(() {
      final disabled = c.isDownloadingQuote.value;
      return OutlinedButton.icon(
        onPressed: disabled
            ? null
            : () {
                c.generateQuotePDF();
              },
        icon: disabled
            ? SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: quotePrimaryColor,
                ),
              )
            : Icon(Icons.download_outlined, size: 14, color: quotePrimaryColor),
        label: Text(
          'Download Quote PDF',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: quotePrimaryColor,
          ),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: quotePrimaryColor,
          disabledForegroundColor: quotePrimaryColor,
          side: BorderSide(
            color: quotePrimaryColor.withValues(alpha: disabled ? 0.6 : 1.0),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          backgroundColor: isDark
              ? const Color(0xFF0F172A).withValues(alpha: 0.7)
              : Colors.white,
          disabledBackgroundColor: isDark
              ? const Color(0xFF0F172A).withValues(alpha: 0.7)
              : Colors.white,
        ),
      );
    });
  }

  Widget _buildResendQuoteButton(JobDetailsController c, HomeJobModel job) {
    return Obx(() {
      return ElevatedButton.icon(
        onPressed:
            (c.isSendingQuote.value ||
                c.isSavingChanges.value ||
                job.status == 'completed' ||
                job.status == 'cancelled')
            ? null
            : () => c.resendQuotation(),
        icon: c.isSendingQuote.value
            ? const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.send_rounded, size: 14, color: Colors.white),
        label: Text(
          c.isSendingQuote.value ? 'Sending...' : 'Resend Quote',
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Colors.white,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF2563EB),
          disabledBackgroundColor: const Color(
            0xFF2563EB,
          ).withValues(alpha: 0.6),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          elevation: 0,
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      );
    });
  }

  Widget _buildPaymentTermsAndMethods(
    BuildContext context,
    JobDetailsController c,
  ) {
    final theme = ThemeConfig(context);
    final isDark = theme.isDarkMode;
    final job = c.jobData.value!;
    final isSiteVisit = job.isSiteVisit == true;
    final quotePrimaryColor = isSiteVisit ? const Color(0xFF9333EA) : primary;
    final paymentTerm = c.getPaymentTermLabel(job.paymentTerms);
    final allowedMethods =
        (job.allowedPaymentMethods != null &&
            job.allowedPaymentMethods!.isNotEmpty)
        ? job.allowedPaymentMethods!
              .map(
                (e) => e.toString() == 'card_payment'
                    ? 'online_payment'
                    : e.toString(),
              )
              .toList()
        : ['cash', 'bank_transfer', 'online_payment'];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.payment_outlined,
                    size: 18,
                    color: theme.MprimaryText,
                  ),
                  8.width,
                  Text(
                    'Payment Terms & Methods',
                    style: AppStyle.tx14W4001111.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: theme.MprimaryText,
                    ),
                  ),
                ],
              ),
              if (!c.isJobLocked)
                GestureDetector(
                  onTap: () => _showEditPaymentSettingsDialog(context, c),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: quotePrimaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.edit_outlined,
                          size: 14,
                          color: quotePrimaryColor,
                        ),
                        4.width,
                        Text(
                          'Edit',
                          style: AppStyle.tx14W4001111.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: quotePrimaryColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          16.height,
          Text(
            'Payment Terms',
            style: TextStyle(
              fontSize: 12,
              color: theme.MsecondaryText,
              fontWeight: FontWeight.w500,
            ),
          ),
          6.height,
          Text(
            paymentTerm,
            style: TextStyle(
              fontSize: 14,
              color: theme.MprimaryText,
              fontWeight: FontWeight.w600,
            ),
          ),
          16.height,
          Text(
            'Allowed Payment Methods',
            style: TextStyle(
              fontSize: 12,
              color: theme.MsecondaryText,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (needsPaymentSetup(c.tenantData)) ...[
            6.height,
            PaymentSetupNote(onReturn: c.reloadTenant),
          ],
          8.height,
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: allowedMethods
                .where((method) {
                  return isPaymentMethodAvailable(c.tenantData, method);
                })
                .map((method) {
                  final label = c.getPaymentMethodLabel(method);
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: (isDark ? const Color(0xFF22C55E) : Colors.green)
                          .withValues(alpha: isDark ? 0.15 : 0.05),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: (isDark ? const Color(0xFF22C55E) : Colors.green)
                            .withValues(alpha: isDark ? 0.35 : 0.2),
                      ),
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark ? const Color(0xFF4ADE80) : Colors.green,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  );
                })
                .toList(),
          ),
        ],
      ),
    );
  }

  void _showEditPaymentSettingsDialog(
    BuildContext context,
    JobDetailsController c,
  ) {
    final theme = ThemeConfig(context);
    final job = c.jobData.value;
    if (job == null) return;
    final isSiteVisit = job.isSiteVisit == true;
    final quotePrimaryColor = isSiteVisit ? const Color(0xFF9333EA) : primary;

    int getDepositPercentage(String termsString) {
      if (termsString == 'total' ||
          termsString == 'due_on_completion' ||
          termsString == 'on_completion')
        return 0;
      if (termsString.startsWith('deposit_')) {
        final valStr = termsString.replaceAll('deposit_', '');
        return int.tryParse(valStr) ?? 0;
      }
      return 0;
    }

    String paymentTermsFromDepositPercent(int percent) {
      if (percent == 0) return 'total';
      return 'deposit_$percent';
    }

    int percent = getDepositPercentage(job.paymentTerms);
    bool isStoredCustom = (percent > 0 && percent != 10 && percent != 50);

    String selectedTerm = 'total';
    if (isStoredCustom) {
      selectedTerm = 'custom';
    } else if (percent == 10) {
      selectedTerm = 'deposit_10';
    } else if (percent == 50) {
      selectedTerm = 'deposit_50';
    }

    int customDeposit = percent > 0 ? percent : 25;

    final selectedMethods = <String>{
      ...(job.allowedPaymentMethods != null
          ? job.allowedPaymentMethods!.map(
              (e) => e.toString() == 'card_payment'
                  ? 'online_payment'
                  : e.toString(),
            )
          : ['cash', 'bank_transfer', 'online_payment']),
    };

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return Dialog(
            insetPadding: const EdgeInsets.all(16),
            backgroundColor: theme.McardBackground,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Edit Payment Settings',
                        style: AppStyle.tx16W500White.copyWith(
                          color: theme.MprimaryText,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: Icon(Icons.close, color: theme.MsecondaryText),
                      ),
                    ],
                  ),
                  16.height,

                  Text(
                    'Payment Terms',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: theme.MprimaryText,
                    ),
                  ),
                  8.height,
                  DropdownButtonFormField<String>(
                    initialValue: selectedTerm,
                    isExpanded: true,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: theme.MstrokeColor),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: theme.MstrokeColor),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      filled: true,
                      fillColor: theme.MprimaryBackground,
                    ),
                    dropdownColor: theme.McardBackground,
                    style: AppStyle.tx14W4001111.copyWith(
                      color: theme.MprimaryText,
                    ),
                    items: [
                      DropdownMenuItem(
                        value: 'total',
                        child: Text(
                          'Due on Completion',
                          style: TextStyle(color: theme.MprimaryText),
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'deposit_10',
                        child: Text(
                          '10% Advance / 90% on Completion',
                          style: TextStyle(color: theme.MprimaryText),
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'deposit_50',
                        child: Text(
                          '50% Advance / 50% on Completion',
                          style: TextStyle(color: theme.MprimaryText),
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'custom',
                        child: Text(
                          'Custom',
                          style: TextStyle(color: theme.MprimaryText),
                        ),
                      ),
                    ],
                    onChanged: job.status.toLowerCase() == 'created'
                        ? (val) {
                            if (val != null) {
                              setDialogState(() => selectedTerm = val);
                            }
                          }
                        : null,
                  ),
                  if (selectedTerm == 'custom') ...[
                    16.height,
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Deposit $customDeposit%',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: theme.MprimaryText,
                          ),
                        ),
                        Text(
                          'Outstanding ${100 - customDeposit}%',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: theme.MprimaryText,
                          ),
                        ),
                      ],
                    ),
                    SliderTheme(
                      data: SliderThemeData(
                        trackHeight: 4,
                        activeTrackColor: quotePrimaryColor,
                        inactiveTrackColor: theme.MstrokeColor,
                        thumbColor: quotePrimaryColor,
                      ),
                      child: Slider(
                        value: customDeposit.toDouble(),
                        min: 0,
                        max: 100,
                        divisions: 20,
                        onChanged: job.status.toLowerCase() == 'created'
                            ? (val) {
                                setDialogState(
                                  () => customDeposit = val.toInt(),
                                );
                              }
                            : null,
                      ),
                    ),
                    Text(
                      customDeposit == 0
                          ? 'Due on completion'
                          : '$customDeposit% deposit, ${100 - customDeposit}% due on completion',
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.MsecondaryText,
                      ),
                    ),
                  ],
                  if (job.status.toLowerCase() != 'created') ...[
                    6.height,
                    Text(
                      'Payment terms cannot be changed after job creation.',
                      style: TextStyle(
                        fontSize: 11,
                        color: theme.MsecondaryText,
                      ),
                    ),
                  ],
                  20.height,

                  Text(
                    'Allowed Payment Methods',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: theme.MprimaryText,
                    ),
                  ),
                  8.height,
                  ...[
                    {'id': 'bank_transfer', 'label': 'Bank Transfer'},
                    {'id': 'cash', 'label': 'Cash Payment'},
                    {'id': 'online_payment', 'label': 'Online Payment'},
                  ].map((method) {
                    final methodId = method['id']!;
                    final isChecked = selectedMethods.contains(methodId);
                    final isAvailable = isPaymentMethodAvailable(
                      c.tenantData,
                      methodId,
                    );
                    return CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        method['label']!,
                        style: TextStyle(
                          fontSize: 14,
                          color: isAvailable
                              ? theme.MprimaryText
                              : theme.MsecondaryText,
                        ),
                      ),
                      subtitle: isAvailable
                          ? null
                          : Text(
                              'Not set up',
                              style: TextStyle(
                                fontSize: 11,
                                color: theme.MsecondaryText,
                              ),
                            ),
                      value: isChecked,
                      activeColor: quotePrimaryColor,
                      onChanged: !isAvailable
                          ? null
                          : (val) {
                              setDialogState(() {
                                if (val == true) {
                                  selectedMethods.add(methodId);
                                } else {
                                  selectedMethods.remove(methodId);
                                }
                              });
                            },
                    );
                  }),
                  20.height,

                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: Text(
                          'Cancel',
                          style: TextStyle(color: theme.MsecondaryText),
                        ),
                      ),
                      12.width,
                      ElevatedButton(
                        onPressed: () async {
                          Navigator.pop(ctx);
                          final termToSave = selectedTerm == 'custom'
                              ? paymentTermsFromDepositPercent(customDeposit)
                              : selectedTerm;
                          await c.updatePaymentSettings(
                            paymentTerms: termToSave,
                            allowedPaymentMethods: selectedMethods.toList(),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: quotePrimaryColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text('Save Changes'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildOverallDiscountSection(
    BuildContext context,
    JobDetailsController c,
  ) {
    final theme = ThemeConfig(context);
    final job = c.jobData.value!;

    final vatData = c.calculateJobVATBreakdown();
    double tasksSum = 0.0;
    final activeTasks = c.activeQuoteTasks;
    for (var t in activeTasks) {
      final price = t['price'] is String
          ? (double.tryParse(t['price']) ?? 0.0)
          : (t['price'] as num? ?? 0).toDouble();
      final qty = t['quantity'] is String
          ? (double.tryParse(t['quantity']) ?? 1.0)
          : (t['quantity'] as num? ?? 1).toDouble();
      tasksSum += (price * qty);
    }
    double rawTotal =
        (vatData?['rawNet'] as num?)?.toDouble() ??
        (activeTasks.isNotEmpty
            ? tasksSum
            : (job.totalAmount > 0 ? job.totalAmount : tasksSum));

    String currentType = job.discountType == 'fixed' ? 'fixed' : 'percent';
    // A fixed discount comes off the prices as entered, so that is its limit.
    double maxLimit = currentType == 'percent'
        ? 100.0
        : (activeTasks.isNotEmpty ? tasksSum : rawTotal);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Overall Job Discount',
            style: AppStyle.tx14W4001111.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: theme.MprimaryText,
            ),
          ),
          14.height,
          Row(
            children: [
              Expanded(
                flex: 4,
                child: Container(
                  height: 44,
                  decoration: BoxDecoration(
                    color: theme.MprimaryBackground,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: theme.MstrokeColor),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: currentType,
                      isExpanded: true,
                      dropdownColor: theme.McardBackground,
                      icon: Icon(
                        Icons.keyboard_arrow_down,
                        color: theme.MsecondaryText,
                      ),
                      items: [
                        DropdownMenuItem(
                          value: 'percent',
                          child: Text(
                            'Percentage (%)',
                            style: TextStyle(
                              fontSize: 14,
                              color: theme.MprimaryText,
                            ),
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'fixed',
                          child: Text(
                            'Fixed Amount (£)',
                            style: TextStyle(
                              fontSize: 14,
                              color: theme.MprimaryText,
                            ),
                          ),
                        ),
                      ],
                      onChanged: (val) {
                        c.updateOverallDiscount(val, job.discountValue);
                      },
                    ),
                  ),
                ),
              ),
              12.width,
              Expanded(
                flex: 3,
                child: Container(
                  height: 44,
                  decoration: BoxDecoration(
                    color: theme.MprimaryBackground,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: theme.MstrokeColor),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  alignment: Alignment.centerLeft,
                  child: _DiscountAmountField(
                    initialValue: job.discountValue ?? 0.0,
                    theme: theme,
                    maxLimit: maxLimit,
                    onChanged: (val) {
                      c.updateOverallDiscount(currentType, val);
                    },
                  ),
                ),
              ),
              if ((job.discountValue ?? 0.0) > 0) ...[
                12.width,
                TextButton(
                  onPressed: () {
                    c.updateOverallDiscount(currentType, 0.0);
                  },
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: const BorderSide(color: Color(0xFFFCA5A5)),
                    ),
                  ),
                  child: const Text(
                    'Clear',
                    style: TextStyle(
                      color: Colors.red,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEstimatedTotal(BuildContext context, JobDetailsController c) {
    final theme = ThemeConfig(context);
    final isDark = theme.isDarkMode;
    final job = c.jobData.value!;
    final activeTasks = c.activeQuoteTasks;
    final vatData = c.calculateJobVATBreakdown(tasks: activeTasks);

    final tasksSum = activeTasks.fold<double>(0.0, (sum, item) {
      final price = item['price'] is String
          ? (double.tryParse(item['price']) ?? 0.0)
          : (item['price'] as num? ?? 0).toDouble();
      final qty = item['quantity'] is String
          ? (double.tryParse(item['quantity']) ?? 1.0)
          : (item['quantity'] as num? ?? 1).toDouble();
      return sum + (price * qty);
    });

    double subtotalNet = 0.0;
    double discountAmount = 0.0;
    double vatAmount = 0.0;
    double totalValue = 0.0;
    double discountValue = job.discountValue ?? 0.0;
    String discountType = job.discountType == 'fixed' ? 'fixed' : 'percent';

    if (vatData != null) {
      subtotalNet = (vatData['rawNet'] as num).toDouble();
      discountAmount = (vatData['discountAmount'] as num).toDouble();
      vatAmount = (vatData['vat'] as num).toDouble();
      totalValue = (vatData['gross'] as num).toDouble();
    } else {
      subtotalNet = activeTasks.isNotEmpty
          ? tasksSum
          : (job.totalAmount > 0 ? job.totalAmount : tasksSum);

      if (discountValue > 0) {
        if (discountType == 'percent' || discountType == 'percentage') {
          discountAmount = subtotalNet * (discountValue / 100);
        } else {
          discountAmount = discountValue;
        }
      }
      totalValue = (subtotalNet - discountAmount).clamp(0.0, double.infinity);
    }
    totalValue = c.totalAmount;

    // Deposit Calculations
    int depositPct = 0;
    if (job.paymentTerms.startsWith('deposit_')) {
      final pctStr = job.paymentTerms.replaceAll('deposit_', '');
      depositPct = int.tryParse(pctStr) ?? 0;
    }
    double depositAmount = totalValue * (depositPct / 100.0);
    double remainingAmount = totalValue - depositAmount;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Estimated Total',
            style: AppStyle.tx14W4001111.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: theme.MprimaryText,
            ),
          ),
          14.height,
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.MprimaryBackground,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: theme.MstrokeColor),
            ),
            child: Column(
              children: [
                if (job.paymentTerms != 'total' &&
                    job.paymentTerms != 'due_on_completion' &&
                    totalValue > 0) ...[
                  _PriceRow(
                    label: 'Deposit Required',
                    value: '£${depositAmount.toStringAsFixed(2)}',
                  ),
                  8.height,
                  _PriceRow(
                    label: 'Remaining Balance',
                    value: '£${remainingAmount.toStringAsFixed(2)}',
                  ),
                  const Divider(height: 16),
                ],
                _PriceRow(
                  label: vatData != null ? 'Subtotal (ex VAT)' : 'Subtotal',
                  value: '£${subtotalNet.toStringAsFixed(2)}',
                ),
                if (discountAmount > 0) ...[
                  8.height,
                  _PriceRow(
                    label:
                        'Overall Discount (${discountType == 'percent' ? '${discountValue.toStringAsFixed(discountValue % 1 == 0 ? 0 : 2)}%' : 'Fixed'})',
                    value: '-£${discountAmount.toStringAsFixed(2)}',
                    color: Colors.red,
                  ),
                ],
                if (vatData != null && vatAmount > 0) ...[
                  8.height,
                  _PriceRow(
                    label: 'VAT (${vatData['rateLabel']})',
                    value: '£${vatAmount.toStringAsFixed(2)}',
                    color: Colors.green,
                  ),
                ],
                const Divider(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total',
                      style: AppStyle.tx14W4001111.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: theme.MprimaryText,
                      ),
                    ),
                    Text(
                      '£${totalValue.toStringAsFixed(2)}',
                      style: AppStyle.tx16W500White.copyWith(
                        color: c.jobData.value?.isSiteVisit == true
                            ? const Color(0xFF9333EA)
                            : primary,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                if (c.amountPaid > 0) ...[
                  const Divider(height: 18),
                  _PriceRow(
                    label: 'Amount Paid',
                    value: '£${c.amountPaid.toStringAsFixed(2)}',
                    color: Colors.green,
                  ),
                  8.height,
                  _PriceRow(
                    label: 'Outstanding Balance',
                    value:
                        '£${(totalValue - c.amountPaid).clamp(0.0, double.infinity).toStringAsFixed(2)}',
                    color: (totalValue - c.amountPaid) > 0.01
                        ? Colors.red
                        : Colors.green,
                  ),
                ],
              ],
            ),
          ),

          // ─── 5. Terms & Conditions Card ─────────────────────────
          if (job.includeTerms) ...[
            20.height,
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: theme.McardBackground,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: theme.MstrokeColor),
              ),
              child: Theme(
                data: Theme.of(
                  context,
                ).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  initiallyExpanded: true,
                  iconColor: isDark
                      ? const Color(0xFF60A5FA)
                      : const Color(0xFF1E40AF),
                  collapsedIconColor: theme.MsecondaryText,
                  title: Row(
                    children: [
                      Icon(
                        Icons.description_outlined,
                        size: 18,
                        color: theme.MprimaryText,
                      ),
                      8.width,
                      Text(
                        "Terms & Conditions",
                        style: AppStyle.tx14W4001111.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: theme.MprimaryText,
                        ),
                      ),
                    ],
                  ),
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(color: theme.MstrokeColor),
                        ),
                      ),
                      child: GetBuilder<SettingsController>(
                        init: SettingsController(),
                        builder: (settings) {
                          final termsContent = settings.getTermsContentById(
                            job.termsVersionId,
                          );
                          return Text(
                            termsContent,
                            style: AppStyle.tx14W4001111.copyWith(
                              fontSize: 13,
                              height: 1.5,
                              color: theme.MsecondaryText,
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ─── 6. Payment History Card ──────────────────────────────────────
  Widget _buildPaymentHistoryCard(
    BuildContext context,
    JobDetailsController c,
  ) {
    final theme = ThemeConfig(context);
    final isDark = theme.isDarkMode;
    final records = c.jobData.value?.paymentRecords ?? [];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(14),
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
            final receiptNumber =
                (record['receiptNumber'] ?? record['id'] ?? '').toString();
            final rawMethodLabel = c.getPaymentMethodLabel(
              record['paymentMethod']?.toString() ?? '',
            );
            String methodLabel = rawMethodLabel;
            if (methodLabel.toLowerCase() == 'cash') {
              methodLabel = 'Cash Payment';
            }
            final rejectionReason = record['rejectionReason']?.toString() ?? '';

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
                ? DateFormat(
                    "dd MMMM yyyy 'at' HH:mm",
                  ).format(verifiedDate ?? date!)
                : null;

            // The backend finds the payment by its real receipt number, which
            // it writes once the receipt has been sent.
            final bool canResendReceipt =
                (status == 'verified' || status == 'succeeded') &&
                (record['receiptNumber']?.toString().isNotEmpty ?? false);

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
                        _statusChip(
                          c.getStatusLabel(status),
                          c.getPaymentStatusColor(status),
                        ),
                      ],
                    ),
                    if (canResendReceipt) ...[
                      12.height,
                      const Divider(height: 1),
                      10.height,
                      Obx(() {
                        final isResendingThis =
                            c.isResendingReceipt.value &&
                            c.resendingReceiptId.value == receiptNumber;
                        return SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: isResendingThis
                                ? null
                                : () async {
                                    final confirm = await Get.dialog<bool>(
                                      AlertDialog(
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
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
                                            onPressed: () =>
                                                Get.back(result: false),
                                            child: Text(
                                              'Cancel',
                                              style: TextStyle(
                                                color: theme.MsecondaryText,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                          ElevatedButton(
                                            onPressed: () =>
                                                Get.back(result: true),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor:
                                                  Colors.blue.shade600,
                                              foregroundColor: Colors.white,
                                              elevation: 0,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                            ),
                                            child: const Text(
                                              'OK',
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                              ),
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
                              isResendingThis
                                  ? 'Sending...'
                                  : 'Email Receipt to Customer',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: isDark
                                  ? const Color(0xFF60A5FA)
                                  : Colors.blue.shade700,
                              backgroundColor:
                                  (isDark
                                          ? const Color(0xFF3B82F6)
                                          : Colors.blue)
                                      .withValues(alpha: isDark ? 0.15 : 0.05),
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
}

class _PriceRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;

  const _PriceRow({required this.label, required this.value, this.color});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: AppStyle.tx14W4001111.copyWith(
            color: theme.MsecondaryText,
            fontSize: 13,
          ),
        ),
        Text(
          value,
          style: AppStyle.tx14W4001111.copyWith(
            color: color ?? theme.MprimaryText,
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _DiscountAmountField extends StatefulWidget {
  final double initialValue;
  final ThemeConfig theme;
  final ValueChanged<double> onChanged;
  final double maxLimit;

  const _DiscountAmountField({
    required this.initialValue,
    required this.theme,
    required this.onChanged,
    required this.maxLimit,
  });

  @override
  State<_DiscountAmountField> createState() => _DiscountAmountFieldState();
}

class _DiscountAmountFieldState extends State<_DiscountAmountField> {
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.initialValue == 0
          ? ''
          : widget.initialValue.toStringAsFixed(2),
    );
  }

  @override
  void didUpdateWidget(covariant _DiscountAmountField oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Only update if it's vastly different to prevent jumping cursor
    if (widget.initialValue == 0 && _controller.text.isNotEmpty) {
      _controller.text = '';
    } else {
      final currentParsed = double.tryParse(_controller.text) ?? 0.0;
      if (currentParsed > widget.maxLimit) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final text = widget.maxLimit
              .toStringAsFixed(2)
              .replaceAll(RegExp(r'\.00$'), '');
          _controller.value = TextEditingValue(
            text: text,
            selection: TextSelection.collapsed(offset: text.length),
          );
          widget.onChanged(widget.maxLimit);
        });
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: _controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: TextStyle(color: widget.theme.MprimaryText, fontSize: 14),
      inputFormatters: [
        // Only allow digits and a single decimal point
        FilteringTextInputFormatter.allow(RegExp('[0-9.]')),
        // Limit to max 2 decimal places (no regex — avoids escaping issues)
        TextInputFormatter.withFunction((oldValue, newValue) {
          final text = newValue.text;
          if (text.isEmpty) return newValue;
          // Block more than one decimal point
          if (text.split('.').length > 2) return oldValue;
          // Block more than 2 digits after the decimal point
          final dotIndex = text.indexOf('.');
          if (dotIndex != -1 && (text.length - dotIndex - 1) > 2) {
            return oldValue;
          }
          return newValue;
        }),
      ],
      decoration: InputDecoration(
        border: InputBorder.none,
        isDense: true,
        contentPadding: EdgeInsets.zero,
        hintText: '0.00',
        hintStyle: TextStyle(color: widget.theme.MsecondaryText),
      ),
      onChanged: (val) {
        double parsed = double.tryParse(val) ?? 0.0;
        if (parsed > widget.maxLimit) {
          parsed = widget.maxLimit;
          // Defer state update so cursor does not jump wildly while typing
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final text = parsed
                .toStringAsFixed(2)
                .replaceAll(RegExp(r'\.00$'), '');
            _controller.value = TextEditingValue(
              text: text,
              selection: TextSelection.collapsed(offset: text.length),
            );
          });
        }
        widget.onChanged(parsed);
      },
    );
  }
}
