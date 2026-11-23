import 'package:day_done/configure/app_style.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/AddJobController.dart';
import 'package:day_done/controller/owner/job/TodoTemplatesController.dart';
import 'package:day_done/extenstion/size_box.dart';
import 'package:day_done/views/job/screen/manage_todo_templates_view.dart';
import 'package:day_done/widget/custom_button.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'add_job_placeholder_tab.dart';

class AddJobTodoTab extends GetView<AddJobController> {
  const AddJobTodoTab({super.key});

  void _showTodoEmployeePicker(
    BuildContext context,
    ThemeConfig theme,
    TodoItem todo,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.55,
        minChildSize: 0.3,
        maxChildSize: 0.9,
        expand: false,
        builder: (_, scrollController) => Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: theme.McardBackground,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
              Text(
                "Assign Team Members",
                style: AppStyle.tx16W500White.copyWith(
                  color: theme.MprimaryText,
                ),
              ),
              16.height,
              Expanded(
                child: Obx(() {
                  final List<Map<String, dynamic>> allAssignees =
                      List<Map<String, dynamic>>.from(
                        controller.selectedEmployeesInfo,
                      );

                  if (allAssignees.isEmpty) {
                    return Center(
                      child: Text(
                        "Please assign employees to this job under the Details tab first.",
                        textAlign: TextAlign.center,
                        style: AppStyle.tx14W4001111.copyWith(
                          color: theme.MsecondaryText,
                        ),
                      ),
                    );
                  }

                  return ListView.builder(
                    controller: scrollController,
                    itemCount: allAssignees.length,
                    itemBuilder: (context, index) {
                      var emp = allAssignees[index];
                      var empId = emp['id'] as String;

                      return Obx(
                        () => CheckboxListTile(
                          title: Text(
                            emp['name'] ?? emp['fullName'] ?? "Unknown",
                          ),
                          value: todo.assignees.contains(empId),
                          activeColor: primary,
                          onChanged: (val) {
                            if (val == true) {
                              todo.assignees.add(empId);
                            } else {
                              todo.assignees.remove(empId);
                            }
                          },
                        ),
                      );
                    },
                  );
                }),
              ),
              20.height,
              CustomButton(
                textColor: theme.MprimaryText,
                text: "Done",
                onTap: () => Navigator.of(ctx).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showTemplatePicker(BuildContext context, ThemeConfig theme) {
    String searchQuery = '';
    String selectedCategory = 'All Categories';
    final Set<String> selectedTemplateIds = {};
    final todoTemplatesCtrl = Get.put(TodoTemplatesController());

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final templates = todoTemplatesCtrl.templates;

          final Set<String> categorySet = {'All Categories'};
          for (var t in templates) {
            final cat = t.category.trim();
            if (cat.isNotEmpty) categorySet.add(cat);
          }
          final categories = categorySet.toList();

          final filtered = templates.where((t) {
            final name = t.name.toLowerCase();
            final desc = t.description.toLowerCase();
            final cat = t.category;
            final q = searchQuery.toLowerCase();

            final matchesSearch =
                q.isEmpty || name.contains(q) || desc.contains(q);
            final matchesCat =
                selectedCategory == 'All Categories' || cat == selectedCategory;
            return matchesSearch && matchesCat;
          }).toList();

          return Dialog(
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 40,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            backgroundColor: theme.McardBackground,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 12, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Select Templates',
                              style: AppStyle.tx16W500White.copyWith(
                                color: theme.MprimaryText,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            4.height,
                            Text(
                              'Choose pre-built templates to add to your To-Do Tasks',
                              style: AppStyle.tx14W4001111.copyWith(
                                color: theme.MsecondaryText,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: Icon(Icons.close, color: theme.MsecondaryText),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: TextField(
                    onChanged: (v) => setDialogState(() => searchQuery = v),
                    style: AppStyle.tx14W4001111.copyWith(
                      color: theme.MprimaryText,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search templates by name or description...',
                      hintStyle: AppStyle.tx14W4001111.copyWith(
                        color: theme.MsecondaryText,
                        fontSize: 13,
                      ),
                      prefixIcon: Icon(
                        Icons.search,
                        color: theme.MsecondaryText,
                        size: 20,
                      ),
                      filled: true,
                      fillColor: theme.McardBackground,
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: theme.MstrokeColor),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                          color: primary,
                          width: 1.5,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Icon(
                        Icons.label_outline,
                        color: theme.MsecondaryText,
                        size: 18,
                      ),
                      8.width,
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: selectedCategory,
                          isExpanded: true,
                          decoration: InputDecoration(
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(color: theme.MstrokeColor),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(
                                color: primary,
                                width: 1.5,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(
                                color: primary,
                                width: 1.5,
                              ),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            filled: true,
                            fillColor: theme.McardBackground,
                          ),
                          dropdownColor: theme.McardBackground,
                          style: AppStyle.tx14W4001111.copyWith(
                            color: theme.MprimaryText,
                          ),
                          items: categories.map((cat) {
                            return DropdownMenuItem<String>(
                              value: cat,
                              child: Text(cat),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setDialogState(() => selectedCategory = val);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                16.height,
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    'Available Templates',
                    style: AppStyle.tx14W4001111.copyWith(
                      color: theme.MprimaryText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                8.height,
                Expanded(
                  child: Obx(() {
                    if (todoTemplatesCtrl.isLoading.value) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (filtered.isEmpty) {
                      return Center(
                        child: Text(
                          'No templates found.',
                          style: AppStyle.tx14W4001111.copyWith(
                            color: theme.MsecondaryText,
                          ),
                        ),
                      );
                    }
                    return ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final t = filtered[index];
                        final isSelected = selectedTemplateIds.contains(t.id);

                        return ListTile(
                          onTap: () {
                            setDialogState(() {
                              if (isSelected) {
                                selectedTemplateIds.remove(t.id);
                              } else {
                                selectedTemplateIds.add(t.id);
                              }
                            });
                          },
                          selected: isSelected,
                          selectedTileColor: primary.withOpacity(0.05),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          title: Text(
                            t.name,
                            style: AppStyle.tx14W4001111.copyWith(
                              color: theme.MprimaryText,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (t.description.isNotEmpty) ...[
                                4.height,
                                Text(
                                  t.description,
                                  style: AppStyle.tx14W4001111.copyWith(
                                    color: theme.MsecondaryText,
                                    fontSize: 12,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                              if (t.category.isNotEmpty) ...[
                                8.height,
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.MsecondaryBackground,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    t.category,
                                    style: AppStyle.tx14W4001111.copyWith(
                                      color: theme.MsecondaryText,
                                      fontSize: 10,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          trailing: Checkbox(
                            value: isSelected,
                            activeColor: primary,
                            onChanged: (v) {
                              setDialogState(() {
                                if (v == true) {
                                  selectedTemplateIds.add(t.id);
                                } else {
                                  selectedTemplateIds.remove(t.id);
                                }
                              });
                            },
                          ),
                        );
                      },
                    );
                  }),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: Text(
                            'Cancel',
                            style: AppStyle.tx14W4001111.copyWith(
                              color: theme.MprimaryText,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      16.width,
                      Expanded(
                        child: ElevatedButton(
                          onPressed: selectedTemplateIds.isEmpty
                              ? null
                              : () {
                                  for (final id in selectedTemplateIds) {
                                    final selected = filtered.firstWhere(
                                      (t) => t.id == id,
                                    );
                                    final newTodo = TodoItem(text: selected.name);
                                    if (controller.selectedEmployeeIds.isNotEmpty) {
                                      newTodo.assignees.addAll(controller.selectedEmployeeIds);
                                    }
                                    controller.todos.add(newTodo);
                                  }
                                  Navigator.of(ctx).pop();
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: selectedTemplateIds.isEmpty
                                ? theme.MsecondaryBackground
                                : primary,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            elevation: 0,
                          ),
                          child: Text(
                            'Add Templates',
                            style: AppStyle.tx14W4001111.copyWith(
                              color: selectedTemplateIds.isEmpty
                                  ? theme.MsecondaryText
                                  : Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 20),
      child: Obx(() {
        final todos = controller.todos;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              runSpacing: 16,
              spacing: 16,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0F7FF),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.checklist_rtl_outlined,
                        color: Color(0xFF1E5DE7),
                      ),
                    ),
                    12.width,
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "To-Do List",
                          style: AppStyle.tx14W4001111.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: theme.MprimaryText,
                          ),
                        ),
                        Text(
                          "${todos.length} task${todos.length == 1 ? '' : 's'}",
                          style: AppStyle.tx14W4001111.copyWith(
                            color: theme.MsecondaryText,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () {
                        _showTemplatePicker(context, theme);
                      },
                      icon: const Icon(
                        Icons.description_outlined,
                        color: Colors.green,
                        size: 16,
                      ),
                      label: const Text(
                        "Use Templates",
                        style: TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.green),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () {
                        Get.to(() => const ManageTodoTemplatesView());
                      },
                      icon: const Icon(
                        Icons.manage_history,
                        color: Color(0xFF1E5DE7),
                        size: 16,
                      ),
                      label: const Text(
                        "Manage Templates",
                        style: TextStyle(
                          color: Color(0xFF1E5DE7),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFF1E5DE7)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: () => controller.addTodo(),
                      icon: const Icon(
                        Icons.add,
                        color: Colors.white,
                        size: 16,
                      ),
                      label: const Text(
                        "Add Todo",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E5DE7),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            24.height,
            if (todos.isEmpty)
              AddJobPlaceholderTab(tabName: 'To-Do')
            else
              ...List.generate(todos.length, (index) {
                final todo = todos[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16.0),
                  child: Container(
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
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: Colors.amber,
                                shape: BoxShape.circle,
                              ),
                            ),
                            12.width,
                            Expanded(
                              child: TextFormField(
                                controller: todo.textController,
                                style: AppStyle.tx14W4001111.copyWith(
                                  color: theme.MprimaryText,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                ),
                                decoration: InputDecoration(
                                  isDense: true,
                                  contentPadding: const EdgeInsets.symmetric(vertical: 4),
                                  border: InputBorder.none,
                                  hintText: "What needs to be done?",
                                  hintStyle: AppStyle.tx14W4001111.copyWith(
                                    color: theme.MsecondaryText,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                                maxLines: null,
                              ),
                            ),
                            12.width,
                            GestureDetector(
                              onTap: () => controller.removeTodo(index),
                              child: const Icon(
                                Icons.delete_outline,
                                color: Colors.grey,
                                size: 20,
                              ),
                            ),
                          ],
                        ),
                        12.height,
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            const Icon(
                              Icons.person_outline,
                              color: Colors.grey,
                              size: 20,
                            ),
                            Obx(() {
                              return Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: todo.assignees.map((empId) {
                                  String empName = "Unknown";
                                  if (empId == controller.currentUserId) {
                                    empName = "Me (You)";
                                  } else {
                                    final emp = controller.employees
                                        .firstWhereOrNull(
                                          (e) => e['id'] == empId,
                                        );
                                    if (emp != null) {
                                      empName =
                                          emp['fullName'] ??
                                          emp['name'] ??
                                          "Unknown";
                                    }
                                  }
                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF0F7FF),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: const Color(0xFFD0E7FF),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          empName,
                                          style: const TextStyle(
                                            color: Color(0xFF1E5DE7),
                                            fontSize: 12,
                                          ),
                                        ),
                                        6.width,
                                        GestureDetector(
                                          onTap: () =>
                                              todo.assignees.remove(empId),
                                          child: const Icon(
                                            Icons.close,
                                            color: Color(0xFF1E5DE7),
                                            size: 14,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              );
                            }),
                            GestureDetector(
                              onTap: () =>
                                  _showTodoEmployeePicker(context, theme, todo),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: theme.McardBackground,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: theme.MstrokeColor),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.person_add_alt_1_outlined,
                                      color: Colors.grey,
                                      size: 16,
                                    ),
                                    4.width,
                                    const Icon(
                                      Icons.keyboard_arrow_down,
                                      color: Colors.grey,
                                      size: 16,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        );
      }),
    );
  }
}
