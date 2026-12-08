import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/quote_templates_controller.dart';
import 'package:day_done/views/job/screen/create_edit_quote_template_view.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class ManageQuoteTemplatesView extends StatelessWidget {
  const ManageQuoteTemplatesView({super.key});

  static const Color _webPurple = Color(0xFF7C3AED);

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final controller = Get.put(QuoteTemplatesController());

    return Scaffold(
      backgroundColor: theme.navBgColor,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Bar
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () => Get.back(),
                    child: Row(
                      children: [
                        Icon(
                          Icons.arrow_back,
                          size: 18,
                          color: theme.MsecondaryText,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          "Back to Job",
                          style: outfitMedium(
                            fontSize: 14,
                            color: theme.MsecondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () => Get.to(
                      () => const CreateEditQuoteTemplateView(),
                    ),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text("Create Template"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _webPurple,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      elevation: 0,
                    ),
                  ),
                ],
              ),
            ),

            // Title & Subtitle
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.view_quilt_outlined,
                        color: _webPurple,
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        "Quote Templates",
                        style: outfitBold(
                          fontSize: 20,
                          color: theme.MprimaryText,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Create and manage reusable grouped quotation structures",
                    style: outfitRegular(
                      fontSize: 13,
                      color: theme.MsecondaryText,
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Search & Counts Card
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.McardBackground,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: theme.MstrokeColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          height: 42,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: theme.MstrokeColor),
                          ),
                          child: TextField(
                            onChanged: (v) => controller.searchText.value = v,
                            style: outfitRegular(
                              fontSize: 14,
                              color: theme.MprimaryText,
                            ),
                            decoration: const InputDecoration(
                              prefixIcon: Icon(
                                Icons.search,
                                size: 20,
                                color: Colors.grey,
                              ),
                              hintText: "Search quote templates...",
                              border: InputBorder.none,
                              contentPadding:
                                  EdgeInsets.symmetric(vertical: 10),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Obx(
                          () => RichText(
                            text: TextSpan(
                              style: outfitRegular(
                                fontSize: 12,
                                color: theme.MsecondaryText,
                              ),
                              children: [
                                const TextSpan(text: 'Total Templates: '),
                                TextSpan(
                                  text: '${controller.templates.length}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const TextSpan(text: '   Showing: '),
                                TextSpan(
                                  text:
                                      '${controller.filteredTemplates.length}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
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
            ),
            const SizedBox(height: 14),

            // List
            Expanded(
              child: Obx(() {
                if (controller.isLoading.value &&
                    controller.templates.isEmpty) {
                  return const Center(
                    child: CircularProgressIndicator(color: _webPurple),
                  );
                }

                final list = controller.filteredTemplates;
                if (list.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        controller.searchText.value.isNotEmpty
                            ? "No quote templates match your search."
                            : "No quote templates yet.",
                        style: outfitRegular(
                          fontSize: 14,
                          color: theme.MsecondaryText,
                        ),
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final tpl = list[index];
                    return Container(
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
                            tpl.name.isEmpty
                                ? "Untitled Template"
                                : tpl.name,
                            style: outfitBold(
                              fontSize: 15,
                              color: theme.MprimaryText,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              _chip(
                                '${tpl.lineItems.length} line items',
                                const Color(0xFFF3F4F6),
                                const Color(0xFF4B5563),
                              ),
                              if (tpl.lineItemGroups.isNotEmpty)
                                _chip(
                                  '${tpl.lineItemGroups.length} groups',
                                  const Color(0xFFF3F4F6),
                                  const Color(0xFF4B5563),
                                ),
                              if (tpl.packagesCount > 0)
                                _chip(
                                  '${tpl.packagesCount} packages',
                                  const Color(0xFFF3E8FF),
                                  const Color(0xFF9333EA),
                                ),
                              if (tpl.mandatoryCount > 0)
                                _chip(
                                  '${tpl.mandatoryCount} mandatory',
                                  const Color(0xFFFEF3C7),
                                  const Color(0xFFD97706),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            tpl.description.isNotEmpty
                                ? tpl.description
                                : "No description",
                            style: outfitRegular(
                              fontSize: 13,
                              color: theme.MsecondaryText,
                            ).copyWith(
                              fontStyle: tpl.description.isEmpty
                                  ? FontStyle.italic
                                  : FontStyle.normal,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Divider(color: theme.MstrokeColor, height: 1),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              GestureDetector(
                                onTap: () => Get.to(
                                  () => CreateEditQuoteTemplateView(
                                    existing: tpl,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.edit_outlined,
                                      size: 16,
                                      color: _webPurple,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      "Edit",
                                      style: outfitMedium(
                                        fontSize: 13,
                                        color: _webPurple,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              GestureDetector(
                                onTap: () => controller.deleteTemplate(tpl),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.delete_outline,
                                      size: 16,
                                      color: Colors.red,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      "Delete",
                                      style: outfitMedium(
                                        fontSize: 13,
                                        color: Colors.red,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _chip(String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          color: fg,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
