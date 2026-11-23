import 'package:day_done/configure/app_style.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/AddJobController.dart';
import 'package:day_done/extenstion/size_box.dart';
import 'package:day_done/widget/custom_textform_field.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class AddJobNotesTab extends GetView<AddJobController> {
  const AddJobNotesTab({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Internal Notes Card ───────────────────────────────────
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 16),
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
                      Icons.people_outline,
                      size: 20,
                      color: theme.MprimaryText,
                    ),
                    8.width,
                    Text(
                      "Internal Notes",
                      style: AppStyle.tx14W4001111.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: theme.MprimaryText,
                      ),
                    ),
                  ],
                ),
                16.height,
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: theme.isDarkMode
                        ? const Color(0xFF2C2C2E)
                        : const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: theme.MstrokeColor),
                  ),
                  child: TextFormField(
                    controller: controller.internalNotesController,
                    style: AppStyle.tx14W4001111.copyWith(
                      color: theme.MprimaryText,
                      fontSize: 14,
                    ),
                    maxLines: 5,
                    decoration: InputDecoration(
                      contentPadding: const EdgeInsets.all(12),
                      border: InputBorder.none,
                      hintText:
                          "Notes for team members (e.g. gate codes, specific operational details)...",
                      hintStyle: AppStyle.tx14W4001111.copyWith(
                        color: theme.MsecondaryText,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
                8.height,
                Text(
                  "Internal notes are visible to admins and assigned team members. They are not visible to the customer.",
                  style: AppStyle.tx14W4001111.copyWith(
                    color: theme.MsecondaryText,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),

          // ── Customer Notes Card ───────────────────────────────────
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 16),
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
                      Icons.receipt_long_outlined,
                      size: 20,
                      color: theme.MprimaryText,
                    ),
                    8.width,
                    Text(
                      "Customer Notes",
                      style: AppStyle.tx14W4001111.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: theme.MprimaryText,
                      ),
                    ),
                  ],
                ),
                16.height,
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: theme.isDarkMode
                        ? const Color(0xFF2C2C2E)
                        : const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: theme.MstrokeColor),
                  ),
                  child: TextFormField(
                    controller: controller.customerNotesController,
                    style: AppStyle.tx14W4001111.copyWith(
                      color: theme.MprimaryText,
                      fontSize: 14,
                    ),
                    maxLines: 5,
                    decoration: InputDecoration(
                      contentPadding: const EdgeInsets.all(12),
                      border: InputBorder.none,
                      hintText:
                          "Notes specifically intended for the customer...",
                      hintStyle: AppStyle.tx14W4001111.copyWith(
                        color: theme.MsecondaryText,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
                8.height,
                Text(
                  "Customer notes can be included on invoices, quotes, or customer-facing portals.",
                  style: AppStyle.tx14W4001111.copyWith(
                    color: theme.MsecondaryText,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),

          // ── Tags Card ─────────────────────────────────────────────
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 16),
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
                      Icons.local_offer_outlined,
                      size: 20,
                      color: theme.MprimaryText,
                    ),
                    8.width,
                    Text(
                      "Tags",
                      style: AppStyle.tx14W4001111.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: theme.MprimaryText,
                      ),
                    ),
                  ],
                ),
                16.height,
                CustomTextformField(
                  controller: controller.tagInputController,
                  hintText: "Type a tag and press Enter",
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (val) => controller.addTag(val),
                  prefix: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Icon(
                      Icons.local_offer_outlined,
                      color: theme.MsecondaryText,
                      size: 20,
                    ),
                  ),
                ),
                8.height,
                Obx(
                  () => Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: controller.jobTags.map((tag) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: primary.withOpacity(0.3)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              tag,
                              style: AppStyle.tx14W4001111.copyWith(
                                color: primary,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            8.width,
                            GestureDetector(
                              onTap: () => controller.removeTag(tag),
                              child: const Icon(
                                Icons.close,
                                size: 14,
                                color: primary,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
