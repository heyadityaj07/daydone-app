import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/TodoTemplatesController.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class ManageTodoTemplatesView extends StatelessWidget {
  const ManageTodoTemplatesView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final controller = Get.put(TodoTemplatesController());

    return Scaffold(
      backgroundColor: theme.navBgColor,
      body: SafeArea(
        child: Column(
          children: [
            /// HEADER WITH BACK BUTTON & ADD BUTTON
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () => Get.back(),
                    child: Row(
                      children: [
                        Icon(Icons.arrow_back, color: theme.MprimaryText),
                        const SizedBox(width: 8),
                        Text(
                          "Back",
                          style: outfitMedium(
                            fontSize: 16,
                            color: theme.MprimaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () =>
                        ManageTodoTemplatesView.showTemplateModal(context, null),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text("Create To-Do Template"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            /// SEARCH & FILTERS
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  Container(
                    height: 46,
                    decoration: BoxDecoration(
                      color: theme.McardBackground,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: theme.MstrokeColor),
                    ),
                    child: TextField(
                      onChanged: (v) => controller.searchText.value = v,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(
                          Icons.search,
                          size: 20,
                          color: Colors.grey,
                        ),
                        hintText: "Search to-do templates...",
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Obx(
                    () => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: theme.McardBackground,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: theme.MstrokeColor),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: controller.selectedCategory.value,
                          isExpanded: true,
                          dropdownColor: theme.McardBackground,
                          items: controller.categories
                              .map(
                                (c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(
                                    c == 'all'
                                        ? "All Categories"
                                        : c,
                                    style: outfitRegular(
                                      fontSize: 14,
                                      color: theme.MprimaryText,
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val != null) {
                              controller.selectedCategory.value = val;
                            }
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            /// TEMPLATES LIST
            Expanded(
              child: Obx(() {
                if (controller.isLoading.value) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (controller.filteredTemplates.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.checklist_rtl_rounded,
                          size: 48,
                          color: theme.MsecondaryText,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          "No to-do templates found",
                          style: outfitMedium(
                            fontSize: 16,
                            color: theme.MsecondaryText,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  itemCount: controller.filteredTemplates.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final template = controller.filteredTemplates[index];
                    return _TodoTemplateCard(template: template);
                  },
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  static void showTemplateModal(
    BuildContext context,
    TodoTemplateModel? template,
  ) {
    final theme = ThemeConfig(context);
    final nameCtrl = TextEditingController(text: template?.name ?? '');
    final descCtrl = TextEditingController(text: template?.description ?? '');
    final catCtrl = TextEditingController(text: template?.category ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: theme.McardBackground,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: EdgeInsets.only(
              left: 24,
              right: 24,
              top: 24,
              bottom: MediaQuery.of(ctx).padding.bottom + 28,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    template == null
                        ? "Create To-Do Template"
                        : "Edit To-Do Template",
                    style: outfitBold(fontSize: 18, color: theme.MprimaryText),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: Icon(Icons.close, color: theme.MprimaryText),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                "Task Title*",
                style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                  hintText: "e.g. Check water pressure & inspect pipes",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                "Description",
                style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: descCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                  hintText: "Optional details...",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                "Category",
                style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: catCtrl,
                decoration: InputDecoration(
                  hintText: "e.g. General, Plumbing, Electrical",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () async {
                    if (nameCtrl.text.trim().isEmpty) {
                      AppSnackbar().show(
                        title: "Error",
                        message: "Please enter a task title",
                        type: SnackType.error,
                      );
                      return;
                    }

                    final controller = Get.find<TodoTemplatesController>();

                    if (template == null) {
                      await controller.addTemplate(
                        name: nameCtrl.text.trim(),
                        description: descCtrl.text.trim(),
                        category: catCtrl.text.trim(),
                      );
                    } else {
                      await controller.updateTemplate(template.id, {
                        'name': nameCtrl.text.trim(),
                        'title': nameCtrl.text.trim(),
                        'description': descCtrl.text.trim(),
                        'category': catCtrl.text.trim(),
                      });
                    }

                    if (context.mounted) Navigator.pop(ctx);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    template == null ? "Create Template" : "Update Template",
                    style: outfitMedium(fontSize: 16, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  ),
);
}
}

class _TodoTemplateCard extends StatelessWidget {
  final TodoTemplateModel template;
  const _TodoTemplateCard({required this.template});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final controller = Get.find<TodoTemplatesController>();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  template.name,
                  style: outfitBold(fontSize: 16, color: theme.MprimaryText),
                ),
              ),
              PopupMenuButton<String>(
                icon: Icon(Icons.more_vert, color: theme.MsecondaryText, size: 20),
                onSelected: (val) {
                  if (val == 'edit') {
                    ManageTodoTemplatesView.showTemplateModal(context, template);
                  } else if (val == 'delete') {
                    controller.deleteTemplate(template.id, template.name);
                  }
                },
                itemBuilder: (ctx) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit, size: 18),
                        SizedBox(width: 8),
                        Text('Edit'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete, size: 18, color: Colors.red),
                        SizedBox(width: 8),
                        Text('Delete', style: TextStyle(color: Colors.red)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (template.description.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              template.description,
              style: outfitRegular(fontSize: 13, color: theme.MsecondaryText),
            ),
          ],
          if (template.category.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                template.category,
                style: outfitMedium(fontSize: 12, color: primary),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
