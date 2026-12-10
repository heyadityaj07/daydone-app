import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/settings/settings_controller.dart';
import 'package:day_done/model/payment_setup.dart';
import 'package:day_done/widget/payment_setup_note.dart';
import 'package:day_done/views/profile/widget/terms_settings_widget.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SettingsScreen extends GetView<SettingsController> {
  const SettingsScreen({super.key});

  // Matches the web reminder-message call-to-action colour.
  static const Color _reminderPrimary = Color(0xFF2563EB);

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    return Scaffold(
      backgroundColor: theme.currentBgColor,
      appBar: AppBar(
        backgroundColor: theme.currentBgColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: theme.titleColor),
          onPressed: () => Get.back(),
        ),
        title: Text(
          "Settings",
          style: TextStyle(
            fontFamily: 'Outfit',
            fontWeight: FontWeight.bold,
            color: theme.titleColor,
          ),
        ),
        actions: [
          Obx(() {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: ElevatedButton.icon(
                onPressed: controller.isSaving.value
                    ? null
                    : () => controller.saveSettings(),
                icon: controller.isSaving.value
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.settings, size: 18, color: Colors.white),
                label: Text(
                  controller.isSaving.value ? "Saving..." : "Save Settings",
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue[600],
                  disabledBackgroundColor: Colors.blue[600]?.withOpacity(0.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                ),
              ),
            );
          }),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              "Manage your business settings",
              style: TextStyle(color: theme.subtitleColor, fontSize: 14),
            ),
            const SizedBox(height: 24),

            // Waste Management Section
            if (controller.tenantData['features']?['wasteManagementEnabled'] ==
                true) ...[
              _buildSectionHeader(
                context,
                "Waste Management",
                Icons.delete_outline,
                Colors.green,
              ),
              _buildCard(
                context,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Skip Number",
                      style: TextStyle(
                        color: theme.labelColor,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildTextField(
                      theme,
                      context,
                      initialValue: controller.wasteManagementSkipNumber.value,
                      hint: "Enter skip number",
                      onChanged: (v) =>
                          controller.wasteManagementSkipNumber.value = v,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "This skip number will be used as the default for waste management jobs.",
                      style: TextStyle(
                        color: theme.subtitleColor,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Divider(color: theme.dividerColor),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Require Waste Management by default?",
                                style: TextStyle(
                                  color: theme.labelColor,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "New jobs will have Waste Management enabled by default. You can still change this for individual jobs.",
                                style: TextStyle(
                                  color: theme.subtitleColor,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch.adaptive(
                          value:
                              controller.requireWasteManagementByDefault.value,
                          onChanged: (v) =>
                              controller.requireWasteManagementByDefault.value =
                                  v,
                          activeColor: theme.secondaryActionText,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],

            // Job Settings Section
            _buildSectionHeader(
              context,
              "Job Settings",
              Icons.assignment_outlined,
              Colors.blue,
            ),
            _buildCard(
              context,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          "Do your jobs require Work Order Numbers?",
                          style: TextStyle(
                            color: theme.labelColor,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Switch.adaptive(
                        value: controller.jobsRequireWorkOrderNumbers.value,
                        onChanged: (v) =>
                            controller.jobsRequireWorkOrderNumbers.value = v,
                        activeColor: theme.secondaryActionText,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "When enabled, the Work Order Number field will show on job forms.",
                    style: TextStyle(color: theme.subtitleColor, fontSize: 12),
                  ),
                  const SizedBox(height: 16),
                  Divider(color: theme.dividerColor),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          "Use custom Job Reference numbers?",
                          style: TextStyle(
                            color: theme.labelColor,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Switch.adaptive(
                        value: controller.customJobReferencesEnabled.value,
                        onChanged: (v) =>
                            controller.customJobReferencesEnabled.value = v,
                        activeColor: theme.secondaryActionText,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    controller.customJobReferencesEnabled.value
                        ? "When enabled, every customer uses the same business-wide Job Reference sequence."
                        : "When disabled, references are generated automatically per customer sequence.",
                    style: TextStyle(color: theme.subtitleColor, fontSize: 12),
                  ),
                  if (controller.customJobReferencesEnabled.value) ...[
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Letters",
                                style: TextStyle(
                                  color: theme.labelColor,
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              _buildTextField(
                                theme,
                                context,
                                initialValue:
                                    controller.customJobReferencePrefix.value,
                                hint: "DD",
                                maxLength: 8,
                                textCapitalization:
                                    TextCapitalization.characters,
                                onChanged: (v) =>
                                    controller.customJobReferencePrefix.value =
                                        v.toUpperCase().replaceAll(
                                          RegExp(r'[^A-Z]'),
                                          '',
                                        ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(
                            left: 12,
                            right: 12,
                            bottom: 14,
                          ),
                          child: Text(
                            "-",
                            style: TextStyle(
                              color: theme.subtitleColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Next number",
                                style: TextStyle(
                                  color: theme.labelColor,
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              _buildTextField(
                                theme,
                                context,
                                initialValue: controller
                                    .customJobReferenceNextNumber
                                    .value,
                                hint: "155",
                                maxLength: 8,
                                keyboardType: TextInputType.number,
                                onChanged: (v) =>
                                    controller
                                        .customJobReferenceNextNumber
                                        .value = v.replaceAll(
                                      RegExp(r'\D'),
                                      '',
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Obx(() {
                      final prefix = controller.customJobReferencePrefix.value
                          .trim()
                          .toUpperCase()
                          .replaceAll(RegExp(r'[^A-Z]'), '');
                      final nextNum = controller
                          .customJobReferenceNextNumber
                          .value
                          .trim()
                          .replaceAll(RegExp(r'\D'), '');
                      String preview = "DD-155";
                      if (prefix.isNotEmpty && nextNum.isNotEmpty) {
                        preview = "$prefix-$nextNum";
                      } else if (prefix.isNotEmpty) {
                        preview = "$prefix-";
                      } else if (nextNum.isNotEmpty) {
                        preview = nextNum;
                      }

                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: theme.inputBgColor,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: theme.MprimaryText.withOpacity(0.15),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Next job reference will be numbered",
                              style: TextStyle(
                                color: theme.subtitleColor,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              preview,
                              style: TextStyle(
                                color: theme.titleColor,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ] else ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: theme.inputBgColor,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: theme.MprimaryText.withOpacity(0.12),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            size: 18,
                            color: theme.secondaryActionText,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              "Customer-based mode active: each customer uses an individual sequence (e.g. SMITH-001).",
                              style: TextStyle(
                                color: theme.subtitleColor,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Divider(color: theme.dividerColor),
                  const SizedBox(height: 16),

                  // Invoice Numbering Section
                  Row(
                    children: [
                      Text(
                        "# ",
                        style: TextStyle(
                          color: theme.secondaryActionText,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        "Invoice Numbering",
                        style: TextStyle(
                          color: theme.labelColor,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Choose the reference your invoices are numbered with. Changes apply to future invoices only — invoices already issued keep the number they were given.",
                    style: TextStyle(color: theme.subtitleColor, fontSize: 12),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Prefix",
                              style: TextStyle(
                                color: theme.labelColor,
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            _buildTextField(
                              theme,
                              context,
                              textController:
                                  controller.invoicePrefixController,
                              hint: "INV",
                              maxLength: 8,
                              textCapitalization: TextCapitalization.characters,
                              onChanged: (v) => controller.invoicePrefix.value =
                                  SettingsController.normalizeInvoicePrefix(v),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(
                          left: 12,
                          right: 12,
                          bottom: 14,
                        ),
                        child: Text(
                          "-",
                          style: TextStyle(
                            color: theme.subtitleColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Next invoice number",
                              style: TextStyle(
                                color: theme.labelColor,
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            _buildTextField(
                              theme,
                              context,
                              focusNode: controller.invoiceNextNumberFocusNode,
                              textController:
                                  controller.invoiceNextNumberController,
                              hint: "001",
                              maxLength: 8,
                              keyboardType: TextInputType.number,
                              onChanged: (v) {
                                final digitsOnly = v.replaceAll(
                                  RegExp(r'\D'),
                                  '',
                                );
                                controller.invoiceNextNumber.value = digitsOnly;
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Obx(() {
                    final preview = SettingsController.formatInvoiceNumber(
                      controller.invoicePrefix.value,
                      controller.invoiceNextNumber.value,
                    );

                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: theme.inputBgColor,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: theme.MprimaryText.withOpacity(0.15),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Next invoice will be numbered",
                            style: TextStyle(
                              color: theme.subtitleColor,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            preview,
                            style: TextStyle(
                              color: theme.titleColor,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 16),
                  Divider(color: theme.dividerColor),
                  const SizedBox(height: 16),
                  Text(
                    "Allowed Payment methods",
                    style: TextStyle(
                      color: theme.labelColor,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "New jobs will start with these payment options selected. You can still change them for individual jobs.",
                    style: TextStyle(color: theme.subtitleColor, fontSize: 12),
                  ),
                  const SizedBox(height: 12),
                  _buildPaymentMethodToggle(
                    context,
                    label: "Cash",
                    value: "cash",
                  ),
                  _buildPaymentMethodToggle(
                    context,
                    label: "Bank Transfer",
                    value: "bank_transfer",
                  ),
                  _buildPaymentMethodToggle(
                    context,
                    label: "Online Payment",
                    value: "online_payment",
                  ),
                  if (needsPaymentSetup(controller.tenantData))
                    PaymentSetupNote(onReturn: controller.reloadTenant),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Security Section
            _buildSectionHeader(
              context,
              "Security",
              Icons.security,
              Colors.redAccent,
            ),
            _buildCard(
              context,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          "Enable Biometric Lock (Face ID / Fingerprint)",
                          style: TextStyle(
                            color: theme.labelColor,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Switch.adaptive(
                        value: controller.isBiometricsEnabled.value,
                        onChanged: (v) =>
                            controller.isBiometricsEnabled.value = v,
                        activeColor: theme.secondaryActionText,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "When enabled, DayDone will ask for Face ID or Fingerprint each time you open the app for quick and secure access.",
                    style: TextStyle(color: theme.subtitleColor, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Working Hours Section
            _buildSectionHeader(
              context,
              "Working Hours",
              Icons.access_time,
              Colors.orange,
            ),
            _buildCard(
              context,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Set your business working hours. Site visit calendar will only show available slots during these hours.",
                    style: TextStyle(color: theme.subtitleColor, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  ...controller.days.map(
                    (day) => _buildDayRow(context, day['key']!, day['label']!),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Terms & Conditions Section
            TermsSettingsWidget(controller: controller),

            const SizedBox(height: 24),

            _buildReminderMessagesSection(context),

            const SizedBox(height: 40),
          ],
        );
      }),
    );
  }

  Widget _buildReminderMessagesSection(BuildContext context) {
    final theme = ThemeConfig(context);

    return Obx(() {
      final templates = controller.reminderTemplates;
      final loading = controller.reminderTemplatesLoading.value;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(
                  Icons.chat_bubble_outline,
                  color: _reminderPrimary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Reminder messages',
                      style: TextStyle(
                        color: theme.titleColor,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Outfit',
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Create reusable messages for your maintenance reminders. You can choose one when setting up automatic reminders for a job.',
                      style: TextStyle(
                        color: theme.subtitleColor,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Changes to a message only affect future reminders. Reminders already scheduled keep their existing wording.',
                      style: TextStyle(
                        color: theme.subtitleColor,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _showReminderMessageEditor(context),
              icon: const Icon(Icons.add, color: Colors.white, size: 18),
              label: const Text(
                'New reminder message',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _reminderPrimary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.isDarkMode ? theme.cardBg : const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: theme.dividerColor),
            ),
            child: loading
                ? const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  )
                : templates.isEmpty
                ? _buildEmptyReminderMessages(context, theme)
                : Column(
                    children: templates
                        .map(
                          (template) => _buildReminderMessageTile(
                            context,
                            theme,
                            template,
                          ),
                        )
                        .toList(),
                  ),
          ),
        ],
      );
    });
  }

  Widget _buildEmptyReminderMessages(BuildContext context, ThemeConfig theme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        children: [
          Icon(
            Icons.chat_bubble_outline,
            color: theme.hintColor.withValues(alpha: 0.5),
            size: 44,
          ),
          const SizedBox(height: 14),
          Text(
            'No reminder messages yet',
            style: TextStyle(
              color: theme.titleColor,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Text(
              'Create a reusable message for customers who need recurring maintenance or servicing. You need at least one message before automatic maintenance reminders can be set up on a job.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: theme.subtitleColor,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () => _showReminderMessageEditor(context),
            icon: const Icon(Icons.add, color: Colors.white, size: 18),
            label: const Text(
              'Create reminder message',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: _reminderPrimary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatReminderDate(dynamic value) {
    if (value == null) return '';
    DateTime? d;
    if (value is DateTime) {
      d = value;
    } else if (value.runtimeType.toString() == 'Timestamp' ||
        value.toString().contains('Timestamp')) {
      try {
        d = (value as dynamic).toDate();
      } catch (_) {}
    } else if (value is int) {
      d = DateTime.fromMillisecondsSinceEpoch(value);
    }
    if (d != null) {
      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      return '${d.day} ${months[d.month - 1]} ${d.year}';
    }
    return '';
  }

  Widget _buildReminderMessageTile(
    BuildContext context,
    ThemeConfig theme,
    Map<String, dynamic> template,
  ) {
    final id = (template['id'] ?? '').toString();
    final usage = controller.reminderTemplatesUsage[id] ?? 0;
    final rawMessage = (template['message'] ?? '').toString();
    final collapsed = rawMessage.replaceAll(RegExp(r'\s+'), ' ').trim();
    final excerpt = collapsed.length > 140
        ? '${collapsed.substring(0, 140).trimRight()}…'
        : collapsed;
    final updated = _formatReminderDate(
      template['updatedAt'] ?? template['createdAt'],
    );

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  (template['name'] ?? '').toString(),
                  style: TextStyle(
                    color: theme.titleColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: usage > 0
                      ? const Color(0xFFDBEAFE)
                      : (theme.isDarkMode
                            ? Colors.grey[800]
                            : const Color(0xFFF3F4F6)),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  usage > 0
                      ? 'In use · $usage job${usage == 1 ? '' : 's'}'
                      : 'Not used yet',
                  style: TextStyle(
                    color: usage > 0
                        ? const Color(0xFF1E40AF)
                        : (theme.isDarkMode
                              ? Colors.grey[300]
                              : const Color(0xFF4B5563)),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            excerpt,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: theme.subtitleColor,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          if (updated.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Updated $updated',
              style: TextStyle(color: theme.hintColor, fontSize: 11),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _reminderActionButton(
                theme: theme,
                icon: Icons.visibility_outlined,
                label: 'Preview',
                bgColor: theme.isDarkMode
                    ? Colors.grey[800]!
                    : const Color(0xFFF3F4F6),
                textColor: theme.isDarkMode
                    ? Colors.grey[200]!
                    : const Color(0xFF374151),
                onPressed: () => _showReminderMessagePreview(context, template),
              ),
              _reminderActionButton(
                theme: theme,
                icon: Icons.edit_outlined,
                label: 'Edit',
                bgColor: const Color(0xFFEFF6FF),
                textColor: const Color(0xFF1D4ED8),
                onPressed: () =>
                    _showReminderMessageEditor(context, template: template),
              ),
              _reminderActionButton(
                theme: theme,
                icon: Icons.delete_outline,
                label: 'Delete',
                bgColor: const Color(0xFFFEF2F2),
                textColor: const Color(0xFFB91C1C),
                onPressed: () =>
                    _confirmReminderMessageDelete(context, template),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _reminderActionButton({
    required ThemeConfig theme,
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    required Color bgColor,
    required Color textColor,
  }) {
    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: textColor),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: textColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _reminderInputDecoration(
    ThemeConfig theme, {
    required String hint,
    bool alignLabelWithHint = false,
  }) {
    final borderRadius = BorderRadius.circular(8);
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: theme.hintColor),
      counterStyle: TextStyle(color: theme.subtitleColor),
      filled: true,
      fillColor: theme.inputBgColor,
      alignLabelWithHint: alignLabelWithHint,
      border: OutlineInputBorder(
        borderRadius: borderRadius,
        borderSide: BorderSide(color: theme.inputBorderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: borderRadius,
        borderSide: BorderSide(color: theme.inputBorderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: borderRadius,
        borderSide: BorderSide(color: theme.activeColor, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    );
  }

  Future<void> _showReminderMessageEditor(
    BuildContext context, {
    Map<String, dynamic>? template,
  }) async {
    final nameController = TextEditingController(
      text: (template?['name'] ?? '').toString(),
    );
    final messageController = TextEditingController(
      text: (template?['message'] ?? '').toString(),
    );
    final isEditing = template != null;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SafeArea(
        child: StatefulBuilder(
          builder: (dialogCtx, setSheetState) {
            final theme = ThemeConfig(dialogCtx);
            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(dialogCtx).height * 0.9,
              ),
              padding: EdgeInsets.fromLTRB(
                20,
                12,
                20,
                20 + MediaQuery.viewInsetsOf(dialogCtx).bottom,
              ),
              decoration: BoxDecoration(
                color: theme.cardBg,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: theme.dividerColor,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            isEditing
                                ? 'Edit reminder message'
                                : 'New reminder message',
                            style: TextStyle(
                              color: theme.titleColor,
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(sheetContext).pop(),
                          icon: Icon(Icons.close, color: theme.subtitleColor),
                          tooltip: 'Close',
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      isEditing
                          ? 'Changes only affect future reminders. Reminders already scheduled keep their existing wording.'
                          : 'This message appears on the customer reminder page.',
                      style: TextStyle(
                        color: theme.subtitleColor,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Name *',
                      style: TextStyle(
                        color: theme.labelColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: nameController,
                      textCapitalization: TextCapitalization.sentences,
                      maxLength:
                          SettingsController.reminderTemplateNameMaxLength,
                      onChanged: (_) => setSheetState(() {}),
                      style: TextStyle(color: theme.titleColor),
                      cursorColor: theme.activeColor,
                      decoration: _reminderInputDecoration(
                        theme,
                        hint: 'e.g. Annual Alarm Service',
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Message *',
                      style: TextStyle(
                        color: theme.labelColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: messageController,
                      minLines: 5,
                      maxLines: 8,
                      maxLength:
                          SettingsController.reminderTemplateMessageMaxLength,
                      textCapitalization: TextCapitalization.sentences,
                      onChanged: (_) => setSheetState(() {}),
                      style: TextStyle(color: theme.titleColor),
                      cursorColor: theme.activeColor,
                      decoration: _reminderInputDecoration(
                        theme,
                        hint:
                            'Hi,\n\nIt is nearly time for your annual service.\n\nKind regards',
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: controller.reminderTemplatesSaving.value
                                ? null
                                : () => Navigator.of(sheetContext).pop(),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              foregroundColor: theme.secondaryActionText,
                              side: BorderSide(color: theme.inputBorderColor),
                            ),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: Obx(
                            () => ElevatedButton(
                              onPressed:
                                  controller.reminderTemplatesSaving.value ||
                                      nameController.text.trim().isEmpty ||
                                      messageController.text.trim().isEmpty
                                  ? null
                                  : () async {
                                      FocusScope.of(dialogCtx).unfocus();
                                      final nav = Navigator.of(sheetContext);
                                      final success = isEditing
                                          ? await controller
                                                .updateReminderTemplate(
                                                  id: template['id'] as String,
                                                  name: nameController.text,
                                                  message:
                                                      messageController.text,
                                                )
                                          : await controller
                                                .createReminderTemplate(
                                                  name: nameController.text,
                                                  message:
                                                      messageController.text,
                                                );
                                      if (success) {
                                        if (nav.canPop()) {
                                          nav.pop();
                                        } else if (sheetContext.mounted &&
                                            Navigator.of(
                                              sheetContext,
                                            ).canPop()) {
                                          Navigator.of(sheetContext).pop();
                                        } else if (context.mounted &&
                                            Navigator.of(context).canPop()) {
                                          Navigator.of(context).pop();
                                        } else {
                                          Get.back();
                                        }
                                      }
                                    },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: theme.activeColor,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 13,
                                ),
                              ),
                              child: controller.reminderTemplatesSaving.value
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Text(
                                      isEditing
                                          ? 'Save changes'
                                          : 'Create message',
                                      style: const TextStyle(
                                        color: Colors.white,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
    // `showModalBottomSheet` completes as soon as its route starts closing,
    // while the text fields can still be mounted for the exit animation.
    // Disposing here causes a "TextEditingController was used after being
    // disposed" assertion. These short-lived, locally owned controllers are
    // released with the dismissed route instead.
  }

  Future<void> _showReminderMessagePreview(
    BuildContext context,
    Map<String, dynamic> template,
  ) {
    final theme = ThemeConfig(context);
    return showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: theme.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          (template['name'] ?? 'Message preview').toString(),
          style: TextStyle(
            color: theme.titleColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'What the customer will read on their reminder page.',
                style: TextStyle(color: theme.subtitleColor, fontSize: 12),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theme.inputBgColor,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: theme.dividerColor),
                ),
                child: Text(
                  (template['message'] ?? '').toString(),
                  style: TextStyle(
                    color: theme.titleColor,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'DayDone controls the surrounding reminder page layout. The logo, service due date, job reference and booking button are added automatically.',
                style: TextStyle(color: theme.hintColor, fontSize: 11),
              ),
            ],
          ),
        ),
        actions: [
          OutlinedButton(
            onPressed: () {
              Navigator.of(dialogCtx).pop();
              _showReminderMessageEditor(context, template: template);
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: theme.secondaryActionText,
              side: BorderSide(color: theme.inputBorderColor),
            ),
            child: const Text('Edit message'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            style: ElevatedButton.styleFrom(backgroundColor: _reminderPrimary),
            child: const Text('Done', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmReminderMessageDelete(
    BuildContext context,
    Map<String, dynamic> template,
  ) async {
    final theme = ThemeConfig(context);
    final id = (template['id'] ?? '').toString();
    await controller.fetchReminderTemplateUsage();
    final usage = controller.reminderTemplatesUsage[id] ?? 0;
    final programmes = controller.reminderTemplatesProgrammes[id] ?? [];

    if (usage > 0) {
      if (!context.mounted) return;
      await showDialog(
        context: context,
        builder: (dialogCtx) => Dialog(
          backgroundColor: theme.cardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: theme.dividerColor),
          ),
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 24,
          ),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 480),
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: const BoxDecoration(
                        color: Color(0xFFFEE2E2),
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.warning_amber_rounded,
                          color: Color(0xFFDC2626),
                          size: 22,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          'Can’t delete this message yet',
                          style: TextStyle(
                            color: theme.titleColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 17,
                            fontFamily: 'Outfit',
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(dialogCtx).pop(),
                      icon: Icon(
                        Icons.close,
                        color: theme.subtitleColor,
                        size: 20,
                      ),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      tooltip: 'Close',
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  '“${template['name']}” is currently being used by $usage maintenance programme${usage == 1 ? '' : 's'}. Remove it from the programme before deleting this message.',
                  style: TextStyle(
                    color: theme.subtitleColor,
                    fontSize: 14,
                    height: 1.45,
                  ),
                ),
                if (programmes.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    'USED BY',
                    style: TextStyle(
                      color: theme.subtitleColor,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 180),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: programmes.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final p = programmes[index];
                        final pName = (p['name'] ?? 'Maintenance Programme')
                            .toString();
                        final cName = (p['customerName'] ?? '').toString();
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: theme.inputBgColor,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: theme.dividerColor),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                pName,
                                style: TextStyle(
                                  color: theme.titleColor,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                              if (cName.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  cName,
                                  style: TextStyle(
                                    color: theme.subtitleColor,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                Align(
                  alignment: Alignment.centerRight,
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(dialogCtx).pop(),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 11,
                      ),
                      side: BorderSide(color: theme.inputBorderColor),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      foregroundColor: theme.titleColor,
                    ),
                    child: const Text(
                      'Close',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      return;
    }

    if (!context.mounted) return;
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => Dialog(
        backgroundColor: theme.cardBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: theme.dividerColor),
        ),
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 460),
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: const BoxDecoration(
                      color: Color(0xFFFEE2E2),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.warning_amber_rounded,
                        color: Color(0xFFDC2626),
                        size: 22,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        'Delete reminder message?',
                        style: TextStyle(
                          color: theme.titleColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                          fontFamily: 'Outfit',
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(dialogCtx).pop(false),
                    icon: Icon(
                      Icons.close,
                      color: theme.subtitleColor,
                      size: 20,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    tooltip: 'Close',
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                '“${template['name']}” isn’t currently being used by any maintenance schedules. Reminders already scheduled keep their existing wording.',
                style: TextStyle(
                  color: theme.subtitleColor,
                  fontSize: 14,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(dialogCtx).pop(false),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: BorderSide(color: theme.inputBorderColor),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        foregroundColor: theme.titleColor,
                      ),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(dialogCtx).pop(true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFDC2626),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        'Delete message',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (shouldDelete == true) {
      await controller.deleteReminderTemplate(id);
    }
  }

  Widget _buildSectionHeader(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
  ) {
    final theme = ThemeConfig(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Text(
            title,
            style: TextStyle(
              color: theme.titleColor,
              fontSize: 16,
              fontWeight: FontWeight.bold,
              fontFamily: 'Outfit',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard(BuildContext context, {required Widget child}) {
    final theme = ThemeConfig(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.dividerColor),
        boxShadow: [
          if (!theme.isDarkMode)
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildTextField(
    ThemeConfig theme,
    BuildContext context, {
    String? initialValue,
    TextEditingController? textController,
    FocusNode? focusNode,
    required String hint,
    required Function(String) onChanged,
    int? maxLength,
    TextInputType? keyboardType,
    TextCapitalization textCapitalization = TextCapitalization.none,
    int maxLines = 1,
  }) {
    final theme = ThemeConfig(context);
    return TextFormField(
      controller: textController,
      focusNode: focusNode,
      initialValue: textController == null ? initialValue : null,
      onChanged: onChanged,
      maxLength: maxLength,
      maxLines: maxLines,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      style: TextStyle(color: theme.titleColor),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: theme.hintColor),
        filled: true,
        fillColor: theme.inputBgColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: theme.MprimaryText.withOpacity(0.2)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: theme.MprimaryText.withOpacity(0.2)),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        counterText: '', // Hide character counter
      ),
    );
  }

  Widget _buildPaymentMethodToggle(
    BuildContext context, {
    required String label,
    required String value,
  }) {
    final theme = ThemeConfig(context);
    final isAvailable = isPaymentMethodAvailable(controller.tenantData, value);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            isAvailable ? label : '$label (Not set up)',
            style: TextStyle(
              color: isAvailable ? theme.labelColor : theme.subtitleColor,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          Switch.adaptive(
            value: controller.defaultAllowedPaymentMethods.contains(value),
            onChanged: isAvailable
                ? (_) => controller.toggleDefaultPaymentMethod(value)
                : null,
            activeColor: theme.secondaryActionText,
          ),
        ],
      ),
    );
  }

  Widget _buildDayRow(BuildContext context, String dayKey, String dayLabel) {
    final theme = ThemeConfig(context);
    final pattern = controller.workingPattern[dayKey] ?? {};
    final bool isEnabled = pattern['enabled'] ?? false;

    final String startStr = pattern['startTime'] ?? '09:00';
    final String endStr = pattern['endTime'] ?? '17:00';

    // Validation logic for UI highlighting
    bool isTimeInvalid = false;
    if (isEnabled) {
      final startParts = startStr.split(':').map(int.parse).toList();
      final endParts = endStr.split(':').map(int.parse).toList();
      final startMinutes = startParts[0] * 60 + startParts[1];
      final endMinutes = endParts[0] * 60 + endParts[1];
      isTimeInvalid = endMinutes <= startMinutes;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          Row(
            children: [
              Switch.adaptive(
                value: isEnabled,
                onChanged: (v) =>
                    controller.updateWorkingPattern(dayKey, 'enabled', v),
                activeColor: theme.secondaryActionText,
              ),
              const SizedBox(width: 8),
              Text(
                dayLabel,
                style: TextStyle(
                  color: isTimeInvalid ? Colors.red : theme.titleColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 4),
              if (isEnabled)
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Flexible(
                        child: _buildTimePicker(
                          context,
                          dayKey,
                          'startTime',
                          startStr,
                          prefix: "From",
                          isError: isTimeInvalid,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: _buildTimePicker(
                          context,
                          dayKey,
                          'endTime',
                          endStr,
                          prefix: "To",
                          isError: isTimeInvalid,
                        ),
                      ),
                    ],
                  ),
                )
              else
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    "Closed",
                    style: TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                ),
            ],
          ),
          if (isTimeInvalid)
            Padding(
              padding: const EdgeInsets.only(top: 4, left: 48),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "End time must be after start time",
                  style: TextStyle(color: Colors.red.shade400, fontSize: 11),
                ),
              ),
            ),
          Divider(color: theme.dividerColor),
        ],
      ),
    );
  }

  Widget _buildTimePicker(
    BuildContext context,
    String dayKey,
    String field,
    String currentTime, {
    String prefix = "",
    bool isError = false,
  }) {
    final theme = ThemeConfig(context);
    return InkWell(
      onTap: () async {
        final timeParts = currentTime.split(':');
        final TimeOfDay? picked = await showTimePicker(
          context: context,
          initialTime: TimeOfDay(
            hour: int.parse(timeParts[0]),
            minute: int.parse(timeParts[1]),
          ),
        );
        if (picked != null) {
          final String formattedTime =
              "${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}";
          controller.updateWorkingPattern(dayKey, field, formattedTime);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: theme.inputBgColor,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: isError ? Colors.red : theme.dividerColor,
            width: isError ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (prefix.isNotEmpty) ...[
              Text(
                prefix,
                style: TextStyle(color: theme.subtitleColor, fontSize: 10),
              ),
              const SizedBox(width: 2),
            ],
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  currentTime,
                  style: TextStyle(
                    color: isError ? Colors.red : theme.titleColor,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
