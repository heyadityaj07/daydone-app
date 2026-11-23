import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/settings/public_enquiry_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class PublicEnquiryFormScreen extends StatelessWidget {
  const PublicEnquiryFormScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final String tenantId = Get.arguments ?? "";
    final controller = Get.put(PublicEnquiryController(tenantId));

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: theme.isDarkMode
                ? [const Color(0xff121212), const Color(0xff1a1a1a)]
                : [const Color(0xFFF0F4FF), const Color(0xFFE0E7FF)],
          ),
        ),
        child: SafeArea(
          child: Obx(() {
            if (controller.isLoading.value) {
              return const Center(child: CircularProgressIndicator());
            }

            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  _buildHeader(context, controller),
                  const SizedBox(height: 16),
                  if (controller.step.value == 'type_selection')
                    _buildTypeSelection(context, controller),
                  if (controller.step.value == 'date_selection')
                    _buildDateSelection(context, controller),
                  if (controller.step.value == 'details')
                    _buildDetailsForm(context, controller),
                  if (controller.step.value == 'success')
                    _buildSuccessScreen(context, controller),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    PublicEnquiryController controller,
  ) {
    final theme = ThemeConfig(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => Get.back(),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: theme.isDarkMode ? darkSecondaryBackground : bgLight,
                  ),
                  child: Icon(Icons.close, size: 20, color: theme.MprimaryText),
                ),
              ),
              const Spacer(),
              if (controller.logoUrl.isNotEmpty)
                Image.network(
                  controller.logoUrl.value,
                  height: 40,
                  fit: BoxFit.contain,
                ),
              const Spacer(),
              const SizedBox(width: 36),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            controller.businessName.value,
            textAlign: TextAlign.center,
            style: outfitBold(fontSize: 24, color: theme.MprimaryText),
          ),
          const SizedBox(height: 4),
          Text(
            controller.step.value == 'type_selection'
                ? "How can we help you today?"
                : controller.step.value == 'date_selection'
                ? "Select a convenient time"
                : "A few final details",
            style: outfitMedium(fontSize: 14, color: theme.MsecondaryText),
          ),
        ],
      ),
    );
  }

  Widget _buildTypeSelection(
    BuildContext context,
    PublicEnquiryController controller,
  ) {
    return Column(
      children: [
        const SizedBox(height: 24),
        _buildChoiceCard(
          context,
          icon: Icons.mail_outline,
          title: "Send Message",
          subtitle:
              "Have a question or request? Send us a message and we'll respond via email or phone.",
          color: primary,
          onTap: () => controller.selectType('message'),
        ),
        const SizedBox(height: 16),
        _buildChoiceCard(
          context,
          icon: Icons.calendar_today_outlined,
          title: "Book a Visit",
          subtitle:
              "Schedule a professional site visit. Pick an available slot and get instant confirmation.",
          color: Colors.purple,
          onTap: () => controller.selectType('visit'),
        ),
      ],
    );
  }

  Widget _buildChoiceCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    final theme = ThemeConfig(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: theme.McardBackground,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.transparent),
        ),
        child: Column(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 32, color: color),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              style: outfitBold(fontSize: 18, color: theme.MprimaryText),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: outfitRegular(
                fontSize: 14,
                color: theme.MsecondaryText,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDateSelection(
    BuildContext context,
    PublicEnquiryController controller,
  ) {
    final theme = ThemeConfig(context);
    final weekDays = List.generate(
      7,
      (index) => controller.currentWeekStart.value.add(Duration(days: index)),
    );
    final dateRange =
        "${DateFormat('dd MMM').format(weekDays.first)} - ${DateFormat('dd MMM').format(weekDays.last)}";

    return Column(
      children: [
        const SizedBox(height: 16),
        Container(
          decoration: BoxDecoration(
            color: theme.McardBackground,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            children: [
              // Calendar Header
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios, size: 16),
                      onPressed: () => controller.step.value = 'type_selection',
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: theme.isDarkMode
                            ? darkSecondaryBackground
                            : bgLight,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () => controller.navigateWeek(-7),
                            child: const Icon(Icons.chevron_left, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            dateRange,
                            style: outfitBold(
                              fontSize: 14,
                              color: theme.MprimaryText,
                            ),
                          ),
                          const SizedBox(width: 12),
                          GestureDetector(
                            onTap: () => controller.navigateWeek(7),
                            child: const Icon(Icons.chevron_right, size: 20),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    const SizedBox(width: 40),
                  ],
                ),
              ),

              // Days Header
              Container(
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: theme.MstrokeColor)),
                ),
                child: Row(
                  children: [
                    const SizedBox(width: 60), // Time column spacer
                    ...weekDays.map(
                      (day) => Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            border: Border(
                              left: BorderSide(color: theme.MstrokeColor),
                            ),
                          ),
                          child: Column(
                            children: [
                              Text(
                                DateFormat('EEE').format(day).toUpperCase(),
                                style: outfitBold(
                                  fontSize: 10,
                                  color: theme.MsecondaryText,
                                ),
                              ),
                              Text(
                                DateFormat('dd').format(day),
                                style: outfitBold(
                                  fontSize: 14,
                                  color: theme.MprimaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Time Grid
              SizedBox(
                height: 400,
                child: SingleChildScrollView(
                  child: Column(
                    children: List.generate(96, (index) {
                      final hour = index ~/ 4;
                      final minute = (index % 4) * 15;
                      final timeString =
                          "${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}";

                      return Container(
                        height: 40,
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: theme.MstrokeColor.withOpacity(0.5),
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            // Time Label
                            Container(
                              width: 60,
                              alignment: Alignment.center,
                              child: Text(
                                timeString,
                                style: outfitMedium(
                                  fontSize: 10,
                                  color: theme.MsecondaryText,
                                ),
                              ),
                            ),
                            // Day Columns
                            ...weekDays.map((day) {
                              final checkTime = DateTime(
                                day.year,
                                day.month,
                                day.day,
                                hour,
                                minute,
                              );

                              // Find if there's an available slot at this exact time
                              final slot = controller.availableSlots
                                  .firstWhereOrNull((s) {
                                    final st = (s['startTime'] as Timestamp)
                                        .toDate();
                                    return st.year == checkTime.year &&
                                        st.month == checkTime.month &&
                                        st.day == checkTime.day &&
                                        st.hour == checkTime.hour &&
                                        st.minute == checkTime.minute;
                                  });

                              return Expanded(
                                child: GestureDetector(
                                  onTap: slot != null
                                      ? () => controller.selectSlot(slot)
                                      : null,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      border: Border(
                                        left: BorderSide(
                                          color: theme.MstrokeColor.withOpacity(
                                            0.5,
                                          ),
                                        ),
                                      ),
                                      color: slot != null
                                          ? Colors.purple.withOpacity(0.1)
                                          : null,
                                    ),
                                    child: slot != null
                                        ? Center(
                                            child: Container(
                                              width: 12,
                                              height: 12,
                                              decoration: const BoxDecoration(
                                                color: Colors.purple,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                          )
                                        : null,
                                  ),
                                ),
                              );
                            }),
                          ],
                        ),
                      );
                    }),
                  ),
                ),
              ),

              // Footer Info
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.purple.withOpacity(0.05),
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(24),
                  ),
                ),
                child: Text(
                  "Select an available purple slot to book your visit.",
                  textAlign: TextAlign.center,
                  style: outfitMedium(fontSize: 12, color: Colors.purple),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDetailsForm(
    BuildContext context,
    PublicEnquiryController controller,
  ) {
    final theme = ThemeConfig(context);
    return Column(
      children: [
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: theme.McardBackground,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: () => controller.step.value =
                    controller.enquiryType.value == 'visit'
                    ? 'date_selection'
                    : 'type_selection',
                child: Row(
                  children: [
                    const Icon(Icons.arrow_back, size: 16, color: Colors.grey),
                    const SizedBox(width: 8),
                    Text(
                      "Change Selection",
                      style: outfitMedium(fontSize: 14, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              if (controller.enquiryType.value == 'visit' &&
                  controller.selectedSlot.value != null) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.purple.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.purple.withOpacity(0.1)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.calendar_today,
                        color: Colors.purple,
                        size: 32,
                      ),
                      const SizedBox(width: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            DateFormat('EEEE, dd MMMM').format(
                              (controller.selectedSlot.value!['startTime']
                                      as Timestamp)
                                  .toDate(),
                            ),
                            style: outfitBold(
                              fontSize: 14,
                              color: Colors.purple.shade900,
                            ),
                          ),
                          Text(
                            DateFormat('hh:mm a').format(
                              (controller.selectedSlot.value!['startTime']
                                      as Timestamp)
                                  .toDate(),
                            ),
                            style: outfitMedium(
                              fontSize: 13,
                              color: Colors.purple.shade700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],

              _buildTextField(
                context,
                label: "NAME",
                hintText: "John Doe",
                icon: Icons.person_outline,
                controller: controller.nameController,
              ),
              const SizedBox(height: 16),
              _buildTextField(
                context,
                label: "EMAIL ADDRESS",
                hintText: "john@example.com",
                icon: Icons.mail_outline,
                controller: controller.emailController,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 16),
              _buildTextField(
                context,
                label: "PHONE NUMBER",
                hintText: "07700 900000",
                icon: Icons.phone_outlined,
                controller: controller.phoneController,
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 16),
              _buildTextField(
                context,
                label: "SERVICE ADDRESS",
                hintText: "123 Street, Postcode",
                icon: Icons.location_on_outlined,
                controller: controller.addressController,
              ),
              const SizedBox(height: 16),
              _buildTextField(
                context,
                label: "NOTES",
                hintText: "Anything we should know before we arrive?",
                icon: Icons.edit_note,
                controller: controller.messageController,
                maxLines: 3,
              ),
              const SizedBox(height: 32),

              Obx(
                () => GestureDetector(
                  onTap: controller.isSubmitting.value
                      ? null
                      : () => controller.submitEnquiry(),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      color: controller.enquiryType.value == 'visit'
                          ? Colors.purple
                          : primary,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color:
                              (controller.enquiryType.value == 'visit'
                                      ? Colors.purple
                                      : primary)
                                  .withOpacity(0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Center(
                      child: controller.isSubmitting.value
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: white,
                                strokeWidth: 2,
                              ),
                            )
                          : Text(
                              controller.enquiryType.value == 'visit'
                                  ? "CONFIRM BOOKING"
                                  : "SUBMIT ENQUIRY",
                              style: outfitBold(fontSize: 16, color: white),
                            ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTextField(
    BuildContext context, {
    required String label,
    required String hintText,
    required IconData icon,
    required TextEditingController controller,
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    final theme = ThemeConfig(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: outfitBold(fontSize: 10, color: theme.MsecondaryText),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: outfitRegular(fontSize: 14, color: Colors.grey.shade400),
            prefixIcon: Icon(
              icon,
              size: 20,
              color: theme.isDarkMode
                  ? Colors.grey.shade400
                  : Colors.grey.shade300,
            ),
            filled: true,
            fillColor: theme.isDarkMode
                ? const Color(0xff121212)
                : const Color(0xFFF9FAFB),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
          ),
        ),
      ],
    );
  }
  Widget _buildSuccessScreen(
    BuildContext context,
    PublicEnquiryController controller,
  ) {
    final theme = ThemeConfig(context);
    final isVisit = controller.enquiryType.value == 'visit';

    return Column(
      children: [
        const SizedBox(height: 40),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: theme.McardBackground,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            children: [
              // Animated success icon
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: isVisit
                      ? Colors.purple.withOpacity(0.1)
                      : successColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isVisit ? Icons.calendar_today_rounded : Icons.check_circle_outline_rounded,
                  size: 48,
                  color: isVisit ? Colors.purple : successColor,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                isVisit ? 'Visit Booked!' : 'Enquiry Submitted!',
                style: outfitBold(fontSize: 22, color: theme.MprimaryText),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                isVisit
                    ? 'Your site visit has been booked. We will send you a confirmation and contact you with further details.'
                    : 'Thank you for getting in touch. We have received your enquiry and will respond as soon as possible.',
                style: outfitRegular(fontSize: 14, color: theme.MsecondaryText, height: 1.6),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              // What happens next section
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isVisit
                      ? Colors.purple.withOpacity(0.05)
                      : successColor.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isVisit
                        ? Colors.purple.withOpacity(0.15)
                        : successColor.withOpacity(0.15),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "What happens next?",
                      style: outfitBold(
                        fontSize: 13,
                        color: isVisit ? Colors.purple : successColor,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _buildNextStep(
                      context,
                      '1',
                      isVisit
                          ? 'You will receive a booking confirmation'
                          : 'We will review your enquiry',
                      isVisit,
                    ),
                    const SizedBox(height: 8),
                    _buildNextStep(
                      context,
                      '2',
                      isVisit
                          ? 'Our team will arrive at the scheduled time'
                          : 'A team member will contact you shortly',
                      isVisit,
                    ),
                    const SizedBox(height: 8),
                    _buildNextStep(
                      context,
                      '3',
                      isVisit ? 'We will discuss your requirements in person' : 'We will provide a quote or solution',
                      isVisit,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              // Close button
              GestureDetector(
                onTap: () => Get.back(),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: isVisit ? Colors.purple : primary,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(
                    child: Text(
                      'Done',
                      style: outfitBold(fontSize: 16, color: white),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 40),
      ],
    );
  }

  Widget _buildNextStep(BuildContext context, String step, String text, bool isVisit) {
    final theme = ThemeConfig(context);
    final color = isVisit ? Colors.purple : successColor;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              step,
              style: outfitBold(fontSize: 10, color: color),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: outfitRegular(fontSize: 13, color: theme.MsecondaryText),
          ),
        ),
      ],
    );
  }
}
