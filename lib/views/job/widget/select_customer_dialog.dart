import 'package:day_done/configure/app_style.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/AddJobController.dart';
import 'package:day_done/controller/owner/customer/add_customer_controller.dart';
import 'package:day_done/extenstion/size_box.dart';
import 'package:day_done/views/user-customer/bottomsheet/add_new_customer.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SelectCustomerDialog extends StatefulWidget {
  final Function(Map<String, dynamic>) onSelect;

  /// Optional: pass a reactive list from any controller (e.g. EditJobController).
  /// If null, the dialog falls back to AddJobController.customers.
  final RxList<Map<String, dynamic>>? customers;

  const SelectCustomerDialog({
    super.key,
    required this.onSelect,
    this.customers,
  });

  @override
  State<SelectCustomerDialog> createState() => _SelectCustomerDialogState();
}

class _SelectCustomerDialogState extends State<SelectCustomerDialog> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() => _searchQuery = _searchController.text.toLowerCase());
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Returns the reactive customer list — prefers the one passed via constructor,
  /// falls back to AddJobController if available, otherwise returns an empty list.
  RxList<Map<String, dynamic>> get _customers {
    if (widget.customers != null) return widget.customers!;
    if (Get.isRegistered<AddJobController>()) {
      return Get.find<AddJobController>().customers;
    }
    return <Map<String, dynamic>>[].obs;
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: theme.McardBackground,
      insetPadding: const EdgeInsets.all(16),
      child: Container(
        width: double.infinity,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.8,
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ────────────────────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Select Customer",
                  style: AppStyle.tx16W500White.copyWith(
                    fontSize: 18,
                    color: theme.MprimaryText,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                GestureDetector(
                  onTap: () => Get.back(),
                  child: Icon(
                    Icons.close,
                    color: theme.MsecondaryText,
                    size: 20,
                  ),
                ),
              ],
            ),
            16.height,

            // ── Search + Add New ──────────────────────────────────────
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: TextField(
                      controller: _searchController,
                      style: TextStyle(color: theme.MprimaryText, fontSize: 14),
                      decoration: InputDecoration(
                        hintText: "Search by name, email, or phone...",
                        hintStyle: TextStyle(
                          color: theme.MsecondaryText,
                          fontSize: 14,
                        ),
                        prefixIcon: Icon(
                          Icons.search,
                          color: theme.MsecondaryText,
                          size: 20,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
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
                          borderSide: const BorderSide(
                            color: primary,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                12.width,
                SizedBox(
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      if (!Get.isRegistered<AddCustomerController>()) {
                        Get.put(AddCustomerController());
                      }
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (ctx) => const AddNewCustomerDialog(),
                      );
                    },
                    icon: const Icon(Icons.add, size: 18, color: Colors.white),
                    label: const Text(
                      "Add New",
                      style: TextStyle(color: Colors.white),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF005FFE),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                    ),
                  ),
                ),
              ],
            ),
            16.height,

            // ── Customer List — reactive via Obx ─────────────────────
            Expanded(
              child: Obx(() {
                final liveList = _customers;
                final filtered = liveList.where((c) {
                  if (_searchQuery.isEmpty) return true;
                  final name = (c['fullName'] ?? c['name'] ?? '')
                      .toString()
                      .toLowerCase();
                  final email = (c['email'] ?? '').toString().toLowerCase();
                  final phone = (c['phone'] ?? '').toString().toLowerCase();
                  return name.contains(_searchQuery) ||
                      email.contains(_searchQuery) ||
                      phone.contains(_searchQuery);
                }).toList();

                if (filtered.isEmpty) {
                  return Center(
                    child: Text(
                      _customers.isEmpty
                          ? "No customers found.\nTap \"Add New\" to add one."
                          : "No results for \"${_searchController.text}\".",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: theme.MsecondaryText,
                        fontSize: 14,
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  itemCount: filtered.length,
                  separatorBuilder: (ctx, i) =>
                      Divider(color: theme.MstrokeColor, height: 1),
                  itemBuilder: (ctx, i) {
                    final customer = filtered[i];
                    final name =
                        customer['fullName'] ?? customer['name'] ?? 'Unknown';
                    final email = customer['email'] ?? '';
                    final phone = customer['phone'] ?? '';
                    final initial = name.isNotEmpty
                        ? name[0].toUpperCase()
                        : '?';

                    return InkWell(
                      onTap: () {
                        widget.onSelect(Map<String, dynamic>.from(customer));
                        Get.back();
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            CircleAvatar(
                              radius: 20,
                              backgroundColor: primary,
                              child: Text(
                                initial,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            16.width,
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name,
                                    style: TextStyle(
                                      color: theme.MprimaryText,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                  ),
                                  if (email.isNotEmpty) ...[
                                    4.height,
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.email_outlined,
                                          size: 13,
                                          color: theme.MsecondaryText,
                                        ),
                                        5.width,
                                        Expanded(
                                          child: Text(
                                            email,
                                            style: TextStyle(
                                              color: theme.MsecondaryText,
                                              fontSize: 12,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                  if (phone.isNotEmpty) ...[
                                    4.height,
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.phone_outlined,
                                          size: 13,
                                          color: theme.MsecondaryText,
                                        ),
                                        5.width,
                                        Expanded(
                                          child: Text(
                                            phone,
                                            style: TextStyle(
                                              color: theme.MsecondaryText,
                                              fontSize: 12,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            Icon(
                              Icons.chevron_right,
                              color: theme.MsecondaryText,
                              size: 20,
                            ),
                          ],
                        ),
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
}
