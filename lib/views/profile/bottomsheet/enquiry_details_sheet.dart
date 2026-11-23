import "package:day_done/configure/color.dart";
import "package:day_done/configure/delete_dialog.dart";
import "package:day_done/configure/frontfamily.dart";
import "package:day_done/configure/theme_helper.dart";
import "package:day_done/controller/owner/settings/enquiries_controller.dart";
import "package:day_done/model/enquiry_model.dart";
import "package:flutter/material.dart";
import "package:get/get.dart";
import "package:intl/intl.dart";

class EnquiryDetailsSheet extends GetView<EnquiriesController> {
  final EnquiryModel enquiry;
  const EnquiryDetailsSheet({super.key, required this.enquiry});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Obx(() {
      final currentEnquiry = controller.enquiries.firstWhere(
        (e) => e.id == enquiry.id,
        orElse: () => enquiry,
      );

      String timeString = "";
      if (currentEnquiry.createdAt != null) {
        timeString = DateFormat(
          "dd MMM yyyy, HH:mm",
        ).format(currentEnquiry.createdAt!);
      }

      String displayName = currentEnquiry.name;
      if (displayName.isEmpty) {
        displayName = "${currentEnquiry.firstName} ${currentEnquiry.lastName}"
            .trim();
      }
      if (displayName.isEmpty) displayName = "Unknown";

      return Container(
        decoration: BoxDecoration(
          color: theme.McardBackground,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(32),
            topRight: Radius.circular(32),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: theme.MstrokeColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        style: outfitBold(
                          fontSize: 18,
                          color: theme.MprimaryText,
                        ),
                      ),
                      Text(
                        timeString.isEmpty ? "N/A" : timeString,
                        style: outfitRegular(
                          fontSize: 12,
                          color: theme.MsecondaryText,
                        ),
                      ),
                    ],
                  ),
                  GestureDetector(
                    onTap: () => Get.back(),
                    child: Container(
                      height: 30,
                      width: 30,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: theme.McardBackground,
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(color: theme.MstrokeColor),
                      ),
                      child: Icon(
                        Icons.close,
                        color: theme.MprimaryText,
                        size: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Status
                    _buildSectionTitle("Status", context),
                    const SizedBox(height: 8),
                    _buildStatusDropdown(context, currentEnquiry),
                    const SizedBox(height: 24),

                    // Contact Information
                    _buildSectionTitle("Contact Information", context),
                    const SizedBox(height: 12),
                    _buildContactInfo(context, currentEnquiry),
                    const SizedBox(height: 24),

                    // Message
                    _buildSectionTitle("Message", context),
                    const SizedBox(height: 12),
                    _buildMessageContent(context, currentEnquiry),

                    if (currentEnquiry
                        .additionalInfoFromCustomer
                        .isNotEmpty) ...[
                      const SizedBox(height: 24),
                      _buildSectionTitle("Additional Info", context),
                      const SizedBox(height: 12),
                      _buildAdditionalInfoContent(
                        context,
                        currentEnquiry.additionalInfoFromCustomer,
                      ),
                    ],
                    if (currentEnquiry.customerPhotos.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      _buildSectionTitle("Photos", context),
                      const SizedBox(height: 12),
                      _buildPhotosContent(
                        context,
                        currentEnquiry.customerPhotos,
                      ),
                    ],
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),

            // ── Sticky bottom buttons (always visible, never clipped) ──────
            Container(
              decoration: BoxDecoration(
                color: theme.McardBackground,
                border: Border(
                  top: BorderSide(color: theme.MstrokeColor, width: 0.8),
                ),
              ),
              padding: EdgeInsets.fromLTRB(
                24,
                16,
                24,
                MediaQuery.of(context).padding.bottom + 16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Row 1: Email + Call
                  _buildEmailCallRow(context, currentEnquiry),
                  const SizedBox(height: 12),
                  // Row 2: Create Job + Request Info + Delete
                  _buildActionsRow(context, currentEnquiry),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  // ── Section title ─────────────────────────────────────────────────────────
  Widget _buildSectionTitle(String title, BuildContext context) {
    final theme = ThemeConfig(context);
    return Text(
      title,
      style: outfitBold(fontSize: 15, color: theme.MprimaryText),
    );
  }

  // ── Status dropdown ───────────────────────────────────────────────────────
  Widget _buildStatusDropdown(BuildContext context, EnquiryModel enq) {
    final theme = ThemeConfig(context);

    // Determine current display status (same logic as web getLifecycleStage)
    String currentValue;
    if (enq.status.toLowerCase() == 'converted') {
      currentValue = 'converted';
    } else if (enq.infoRequest.isNotEmpty && enq.infoRequest != 'none') {
      currentValue = 'info_requested';
    } else if (enq.status.toLowerCase() == 'contacted') {
      currentValue = 'contacted';
    } else {
      currentValue = 'new';
    }

    const statusOptions = [
      {'value': 'new', 'label': 'New'},
      {'value': 'contacted', 'label': 'Contacted'},
      {'value': 'info_requested', 'label': 'Info Requested'},
      {'value': 'converted', 'label': 'Converted'},
    ];

    return PopupMenuButton<String>(
      onSelected: (String value) {
        controller.updateStatus(enq.id, value);
      },
      offset: const Offset(0, 50),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      itemBuilder: (BuildContext ctx) => statusOptions
          .map(
            (opt) => PopupMenuItem<String>(
              value: opt['value'],
              child: Row(
                children: [
                  if (opt['value'] == currentValue)
                    Icon(Icons.check, size: 16, color: primary)
                  else
                    const SizedBox(width: 16),
                  const SizedBox(width: 8),
                  Text(
                    opt['label']!,
                    style: outfitRegular(
                      fontSize: 14,
                      color: theme.MprimaryText,
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: theme.McardBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.MstrokeColor),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              statusOptions.firstWhere(
                    (o) => o['value'] == currentValue,
                    orElse: () => {'label': 'New'},
                  )['label'] ??
                  'New',
              style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
            ),
            Icon(
              Icons.keyboard_arrow_down,
              color: theme.MsecondaryText,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  // ── Contact Information (labeled rows matching web) ────────────────────────
  Widget _buildContactInfo(BuildContext context, EnquiryModel enq) {
    final theme = ThemeConfig(context);
    final String preferred = enq.preferredContact.isNotEmpty
        ? (enq.preferredContact[0].toUpperCase() +
            enq.preferredContact.substring(1))
        : "Not specified";

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        children: [
          _buildLabeledInfoRow(
            icon: Icons.mail_outline,
            label: "Email",
            value: enq.email.isEmpty ? "N/A" : enq.email,
            context: context,
            onTap: enq.email.isNotEmpty
                ? () => controller.emailCustomerDirectly(enq.email)
                : null,
          ),
          Divider(height: 24, color: theme.MstrokeColor),
          _buildLabeledInfoRow(
            icon: Icons.phone_outlined,
            label: "Phone",
            value: enq.phone.isEmpty ? "N/A" : enq.phone,
            context: context,
            onTap: enq.phone.isNotEmpty
                ? () => controller.callCustomerDirectly(enq.phone)
                : null,
          ),
          if (enq.address.isNotEmpty) ...[
            Divider(height: 24, color: theme.MstrokeColor),
            _buildLabeledInfoRow(
              icon: Icons.location_on_outlined,
              label: "Address",
              value: enq.address,
              context: context,
            ),
          ],
          Divider(height: 24, color: theme.MstrokeColor),
          _buildLabeledInfoRow(
            icon: Icons.calendar_today_outlined,
            label: "Preferred Contact",
            value: preferred,
            context: context,
          ),
        ],
      ),
    );
  }

  Widget _buildLabeledInfoRow({
    required IconData icon,
    required String label,
    required String value,
    required BuildContext context,
    VoidCallback? onTap,
  }) {
    final theme = ThemeConfig(context);
    return GestureDetector(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: outfitRegular(
                    fontSize: 11,
                    color: theme.MsecondaryText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Customer Response (message) ───────────────────────────────────────────
  Widget _buildMessageContent(BuildContext context, EnquiryModel enq) {
    final theme = ThemeConfig(context);
    final bool hasMessage = enq.message.isNotEmpty;
    final bool isAwaiting = !hasMessage;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isAwaiting
            ? Colors.green.withValues(alpha: 0.08)
            : theme.McardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isAwaiting
              ? Colors.green.withValues(alpha: 0.3)
              : theme.MstrokeColor,
        ),
      ),
      child: Text(
        hasMessage ? enq.message : "Awaiting customer response.",
        style: outfitRegular(
          fontSize: 14,
          color: isAwaiting ? Colors.green.shade600 : theme.MsecondaryText,
        ),
      ),
    );
  }

  Widget _buildAdditionalInfoContent(
    BuildContext context,
    String additionalInfo,
  ) {
    final theme = ThemeConfig(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Text(
        additionalInfo,
        style: outfitRegular(fontSize: 14, color: theme.MsecondaryText),
      ),
    );
  }

  Widget _buildPhotosContent(BuildContext context, List<String> photos) {
    return SizedBox(
      height: 120,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: photos.length,
        separatorBuilder: (context, index) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final url = photos[index];
          return ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.network(
              url,
              width: 120,
              height: 120,
              fit: BoxFit.cover,
            ),
          );
        },
      ),
    );
  }

  // ── Row 1: Email + Call (matching web outline buttons) ────────────────────
  Widget _buildEmailCallRow(BuildContext context, EnquiryModel enq) {
    final hasPhone = enq.phone.isNotEmpty;

    return Row(
      children: [
        Expanded(
          child: _buildOutlineButton(
            context: context,
            label: "Email",
            icon: Icons.mail_outline,
            onTap: () => controller.emailCustomerDirectly(enq.email),
          ),
        ),
        if (hasPhone) ...[
          const SizedBox(width: 12),
          Expanded(
            child: _buildOutlineButton(
              context: context,
              label: "Call",
              icon: Icons.phone_outlined,
              onTap: () => controller.callCustomerDirectly(enq.phone),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildOutlineButton({
    required BuildContext context,
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final theme = ThemeConfig(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: theme.isDarkMode ? darkSecondaryBackground : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: theme.isDarkMode ? darkStrokeColor : const Color(0xFFE5E7EB),
          ),
        ),
        child: Center(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: theme.MprimaryText,
                size: 16,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: outfitMedium(
                  fontSize: 14,
                  color: theme.MprimaryText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Row 2 & 3: Conversion CTAs + Secondary actions ─────────────────────────
  Widget _buildActionsRow(BuildContext context, EnquiryModel enq) {
    final theme = ThemeConfig(context);
    final isConverted = enq.status.toLowerCase() == "converted";

    return Column(
      children: [
        if (!isConverted) ...[
          // Primary CTAs: Create Job (purple) + Convert to Site Visit (indigo)
          Row(
            children: [
              Expanded(
                child: Obx(() {
                  final isLoading = controller.isCreatingJob.value;
                  return GestureDetector(
                    onTap: isLoading
                        ? null
                        : () => controller.createJobFromEnquiry(enq),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        color: isLoading
                            ? Colors.grey.shade400
                            : const Color(0xFF9333EA),
                      ),
                      child: Center(
                        child: isLoading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.add,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    "Create Job",
                                    style: outfitMedium(
                                      fontSize: 14,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Obx(() {
                  final isConverting =
                      controller.convertingVisitIds.contains(enq.id);
                  return GestureDetector(
                    onTap: isConverting
                        ? null
                        : () => controller.convertToSiteVisit(enq),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        color: isConverting
                            ? Colors.grey.shade400
                            : const Color(0xFF4F46E5),
                      ),
                      child: Center(
                        child: isConverting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.assignment_outlined,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    "Convert to Site Visit",
                                    style: outfitMedium(
                                      fontSize: 13,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ] else ...[
          // Converted state: View Customer (full width purple button matching web)
          GestureDetector(
            onTap: () => controller.viewCustomer(enq),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                color: const Color(0xFF9333EA),
              ),
              child: Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.person_outline,
                      color: Colors.white,
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      "View Customer",
                      style: outfitMedium(
                        fontSize: 14,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 10),
        // Secondary actions (for both converted and unconverted): Request Info/Photos + Delete
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () => controller.copyInfoRequestLink(enq),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  decoration: BoxDecoration(
                    color: theme.isDarkMode
                        ? const Color(0xFF312E81).withValues(alpha: 0.35)
                        : const Color(0xFFEEF2FF),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: theme.isDarkMode
                          ? const Color(0xFF4338CA).withValues(alpha: 0.5)
                          : const Color(0xFFC7D2FE),
                    ),
                  ),
                  child: Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.visibility_outlined,
                          color: theme.isDarkMode
                              ? const Color(0xFF818CF8)
                              : const Color(0xFF4F46E5),
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          "Request Info/Photos",
                          style: outfitMedium(
                            fontSize: 13,
                            color: theme.isDarkMode
                                ? const Color(0xFF818CF8)
                                : const Color(0xFF4F46E5),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GestureDetector(
                onTap: () {
                  Get.dialog(
                    DeleteDialog(
                      title: "Alert",
                      description:
                          "Are you sure you want to delete this enquiry?",
                      onDelete: () => controller.deleteEnquiry(enq.id),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  decoration: BoxDecoration(
                    color: theme.isDarkMode
                        ? const Color(0xFF7F1D1D).withValues(alpha: 0.25)
                        : const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: theme.isDarkMode
                          ? const Color(0xFF991B1B).withValues(alpha: 0.4)
                          : const Color(0xFFFECACA),
                    ),
                  ),
                  child: Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.delete_outline,
                          color: theme.isDarkMode
                              ? const Color(0xFFF87171)
                              : const Color(0xFFDC2626),
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          "Delete",
                          style: outfitMedium(
                            fontSize: 13,
                            color: theme.isDarkMode
                                ? const Color(0xFFF87171)
                                : const Color(0xFFDC2626),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
