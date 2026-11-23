import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/settings/settings_controller.dart';

class TermsSettingsWidget extends StatefulWidget {
  final SettingsController controller;
  const TermsSettingsWidget({super.key, required this.controller});

  @override
  State<TermsSettingsWidget> createState() => _TermsSettingsWidgetState();
}

class _TermsSettingsWidgetState extends State<TermsSettingsWidget> {
  bool _showVersionHistory = true;

  final int maxTermsLength = 10000;

  String _formatDate(dynamic value) {
    if (value == null) return 'Unknown';
    DateTime? d;
    if (value is DateTime) {
      d = value;
    } else if (value.runtimeType.toString() == 'Timestamp') {
      try {
        d = (value as dynamic).toDate();
      } catch (_) {
        d = DateTime.fromMillisecondsSinceEpoch(value.millisecondsSinceEpoch);
      }
    } else if (value is int) {
      d = DateTime.fromMillisecondsSinceEpoch(value);
    }
    if (d != null) {
      final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${d.day} ${months[d.month - 1]} ${d.year}';
    }
    return 'Unknown';
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    
    return Obx(() {
      final enabled = widget.controller.termsEnabled.value;
      final defaultEnabled = widget.controller.termsDefaultEnabled.value;
      final content = widget.controller.draftTermsContent.value;
      final currentVersionId = widget.controller.termsCurrentVersionId.value;
      final saving = widget.controller.isSaving.value;
      final versions = widget.controller.termsVersions;

      final List<Map<String, dynamic>> sortedVersions = List.from(versions)
        ..sort((a, b) {
          final aTime = _getTime(a['createdAt']);
          final bTime = _getTime(b['createdAt']);
          return aTime.compareTo(bTime);
        });

      // Assign version numbers (1, 2, 3...) based on chronological order
      for (int i = 0; i < sortedVersions.length; i++) {
        sortedVersions[i]['version_num'] = i + 1;
      }
      
      // Sort descending for display
      sortedVersions.sort((a, b) {
          final aTime = _getTime(a['createdAt']);
          final bTime = _getTime(b['createdAt']);
          return bTime.compareTo(aTime);
      });

      final currentVersion = sortedVersions.firstWhereOrNull((v) => v['id'] == currentVersionId);
      final historyVersions = sortedVersions.where((v) => v['id'] != currentVersionId).toList();

      final contentLength = content.length;
      final isOverLimit = contentLength > maxTermsLength;

      return 
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Row(
                  children: [
                    Icon(Icons.description_outlined, color: Colors.blue[600], size: 20),
                    const SizedBox(width: 8),
                    Text(
                      "Terms & Conditions",
                      style: TextStyle(
                        color: theme.titleColor,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Outfit',
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: theme.cardBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: theme.dividerColor),
                ),
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Enable Switch
                    Row(
                      children: [
                        Switch.adaptive(
                          value: enabled,
                          onChanged: (v) => widget.controller.termsEnabled.value = v,
                          activeColor: Colors.blue[600],
                        ),
                        const SizedBox(width: 12),
                        Text(
                          "Use Terms & Conditions",
                          style: TextStyle(
                            color: theme.labelColor,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: 60, top: 4),
                      child: Text(
                        "Enable terms and conditions for quotes and invoices",
                        style: TextStyle(color: theme.subtitleColor, fontSize: 12),
                      ),
                    ),

                    if (enabled) ...[
                      const SizedBox(height: 24),
                      Divider(color: theme.dividerColor),
                      const SizedBox(height: 24),
                      
                      // Default Enabled Switch
                      Row(
                        children: [
                          Switch.adaptive(
                            value: defaultEnabled,
                            onChanged: (v) => widget.controller.termsDefaultEnabled.value = v,
                            activeColor: Colors.blue[600],
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              "Include Terms & Conditions on new jobs by default",
                              style: TextStyle(
                                color: theme.labelColor,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: 60, top: 4),
                        child: Text(
                          "Sets the default value for new jobs. Existing jobs are never changed.",
                          style: TextStyle(color: theme.subtitleColor, fontSize: 12),
                        ),
                      ),
                      
                      const SizedBox(height: 24),
                      Divider(color: theme.dividerColor),
                      const SizedBox(height: 24),

                      // Terms Content
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            "Terms Content",
                            style: TextStyle(
                              color: theme.labelColor,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            "$contentLength/$maxTermsLength",
                            style: TextStyle(
                              color: isOverLimit ? Colors.red[600] : theme.subtitleColor,
                              fontSize: 12,
                              fontWeight: isOverLimit ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        initialValue: content,
                        onChanged: (v) => widget.controller.draftTermsContent.value = v,
                        maxLines: 12,
                        style: TextStyle(color: theme.titleColor, fontSize: 14, fontFamily: 'monospace'),
                        decoration: InputDecoration(
                          hintText: "Enter your terms and conditions here...",
                          hintStyle: TextStyle(color: theme.hintColor),
                          filled: true,
                          fillColor: theme.inputBgColor,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: theme.dividerColor),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: Colors.blue[600]!),
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        ),
                      ),
                      if (isOverLimit)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Row(
                            children: [
                              Icon(Icons.error_outline, color: Colors.red[600], size: 14),
                              const SizedBox(width: 4),
                              Text(
                                "Exceeds maximum length of $maxTermsLength characters",
                                style: TextStyle(color: Colors.red[600], fontSize: 12),
                              ),
                            ],
                          ),
                        )
                      else if (content.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            "Content is required when terms are enabled",
                            style: TextStyle(color: theme.subtitleColor, fontSize: 12),
                          ),
                        ),
                      
                      if (currentVersion != null) ...[
                        const SizedBox(height: 24),
                        Divider(color: theme.dividerColor),
                        const SizedBox(height: 24),
                        Text(
                          "Current Version",
                          style: TextStyle(
                            color: theme.labelColor,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: theme.isDarkMode ? Colors.grey[850] : Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: theme.dividerColor),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.menu_book, color: Colors.blue[600], size: 16),
                                  const SizedBox(width: 8),
                                  Text(
                                    "Version ${currentVersion['version_num']}",
                                    style: TextStyle(
                                      color: theme.titleColor,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Colors.blue[100],
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      "Active",
                                      style: TextStyle(
                                        color: Colors.blue[700],
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Icon(Icons.access_time, color: theme.subtitleColor, size: 12),
                                  const SizedBox(width: 4),
                                  Text(
                                    "Created: ${_formatDate(currentVersion['createdAt'])}",
                                    style: TextStyle(color: theme.subtitleColor, fontSize: 12),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(Icons.person_outline, color: theme.subtitleColor, size: 12),
                                  const SizedBox(width: 4),
                                  Text(
                                    "Created By: ${currentVersion['createdByName'] ?? 'Unknown'}",
                                    style: TextStyle(color: theme.subtitleColor, fontSize: 12),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                    
                    SizedBox(height: enabled ? 24 : 16),
                    if (enabled) Divider(color: theme.dividerColor),
                    SizedBox(height: enabled ? 24 : 0),

                    // Version History
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: theme.dividerColor),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        children: [
                          InkWell(
                            onTap: () => setState(() => _showVersionHistory = !_showVersionHistory),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              decoration: BoxDecoration(
                                color: theme.isDarkMode ? Colors.grey[850] : Colors.white,
                                borderRadius: BorderRadius.vertical(
                                  top: const Radius.circular(8),
                                  bottom: _showVersionHistory ? Radius.zero : const Radius.circular(8),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      Icon(Icons.access_time, color: theme.subtitleColor, size: 16),
                                      const SizedBox(width: 8),
                                      Text(
                                        "Version History",
                                        style: TextStyle(
                                          color: theme.titleColor,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        "(${historyVersions.length} version${historyVersions.length != 1 ? 's' : ''})",
                                        style: TextStyle(color: theme.subtitleColor, fontSize: 12),
                                      ),
                                    ],
                                  ),
                                  Icon(
                                    _showVersionHistory ? Icons.expand_less : Icons.expand_more,
                                    color: theme.subtitleColor,
                                    size: 16,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (_showVersionHistory)
                            Container(
                              height: historyVersions.isEmpty ? 150 : (historyVersions.length > 3 ? 300 : null),
                              decoration: BoxDecoration(
                                color: theme.isDarkMode ? Colors.grey[900] : Colors.white,
                                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(8)),
                                border: Border(top: BorderSide(color: theme.dividerColor)),
                              ),
                              child: historyVersions.isEmpty
                                  ? Center(
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(Icons.description_outlined, color: theme.dividerColor, size: 32),
                                          const SizedBox(height: 8),
                                          Text(
                                            "No previous versions",
                                            style: TextStyle(color: theme.titleColor, fontWeight: FontWeight.w600, fontSize: 14),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            "Save settings to create a new version of\nyour terms and conditions.",
                                            textAlign: TextAlign.center,
                                            style: TextStyle(color: theme.subtitleColor, fontSize: 12),
                                          ),
                                        ],
                                      ),
                                    )
                                  : ListView.separated(
                                      shrinkWrap: true,
                                      itemCount: historyVersions.length,
                                      separatorBuilder: (_, __) => Divider(color: theme.dividerColor, height: 1),
                                      itemBuilder: (context, index) {
                                        final v = historyVersions[index];
                                        return Padding(
                                          padding: const EdgeInsets.all(16),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                children: [
                                                  Text(
                                                    "Version ${v['version_num']}",
                                                    style: TextStyle(
                                                      color: theme.titleColor,
                                                      fontWeight: FontWeight.bold,
                                                      fontSize: 14,
                                                    ),
                                                  ),
                                                  Row(
                                                    children: [
                                                      OutlinedButton(
                                                        onPressed: () => _showViewVersionDialog(v, theme),
                                                        style: OutlinedButton.styleFrom(
                                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                                                          minimumSize: const Size(0, 28),
                                                        ),
                                                        child: const Text("View", style: TextStyle(fontSize: 12)),
                                                      ),
                                                      const SizedBox(width: 8),
                                                      OutlinedButton(
                                                        onPressed: saving ? null : () => _showPromoteVersionDialog(v, theme),
                                                        style: OutlinedButton.styleFrom(
                                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                                                          minimumSize: const Size(0, 28),
                                                        ),
                                                        child: const Text("Make Current", style: TextStyle(fontSize: 12)),
                                                      ),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 8),
                                              Row(
                                                children: [
                                                  Icon(Icons.access_time, color: theme.subtitleColor, size: 12),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    "Created: ${_formatDate(v['createdAt'])}",
                                                    style: TextStyle(color: theme.subtitleColor, fontSize: 12),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 4),
                                              Row(
                                                children: [
                                                  Icon(Icons.person_outline, color: theme.subtitleColor, size: 12),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    "Created By: ${v['createdByName'] ?? 'Unknown'}",
                                                    style: TextStyle(color: theme.subtitleColor, fontSize: 12),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 12),
                                              Container(
                                                padding: const EdgeInsets.all(10),
                                                decoration: BoxDecoration(
                                                  color: theme.isDarkMode ? Colors.grey[850] : Colors.grey[100],
                                                  borderRadius: BorderRadius.circular(4),
                                                ),
                                                constraints: const BoxConstraints(maxHeight: 80),
                                                width: double.infinity,
                                                child: ClipRect(
                                                  child: Text(
                                                    v['content'] ?? '',
                                                    style: TextStyle(
                                                      color: theme.titleColor,
                                                      fontSize: 12,
                                                      fontFamily: 'monospace',
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
    });
  }

  void _showViewVersionDialog(Map<String, dynamic> v, ThemeConfig theme) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(20),
          child: Container(
            width: 600,
            constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.9),
            decoration: BoxDecoration(
              color: theme.cardBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Version ${v['version_num']}",
                            style: TextStyle(
                              color: theme.titleColor,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            "Read-only preview",
                            style: TextStyle(color: theme.subtitleColor, fontSize: 14),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: Icon(Icons.close, color: theme.subtitleColor),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),
                Divider(color: theme.dividerColor, height: 1),
                Flexible(
                  child: Container(
                    color: theme.isDarkMode ? Colors.grey[900] : Colors.grey[50],
                    padding: const EdgeInsets.all(20),
                    child: SingleChildScrollView(
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: theme.isDarkMode ? Colors.grey[850] : Colors.white,
                          border: Border.all(color: theme.dividerColor),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          v['content'] ?? '',
                          style: TextStyle(
                            color: theme.titleColor,
                            fontSize: 14,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Divider(color: theme.dividerColor, height: 1),
                Container(
                  padding: const EdgeInsets.all(20),
                  color: theme.isDarkMode ? Colors.grey[900] : Colors.grey[50],
                  alignment: Alignment.centerRight,
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text("Close"),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showPromoteVersionDialog(Map<String, dynamic> v, ThemeConfig theme) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            width: 400,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: theme.cardBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.blue[100],
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.error_outline, color: Colors.blue[600]),
                ),
                const SizedBox(height: 16),
                Text(
                  "Make Version ${v['version_num']} the default Terms & Conditions?",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: theme.titleColor,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  "Existing jobs, quotations and invoices will remain unchanged. Only newly created jobs will use this version by default.",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: theme.subtitleColor, fontSize: 14),
                ),
                const SizedBox(height: 24),
                Obx(() {
                  final saving = widget.controller.isSaving.value;
                  return Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: saving ? null : () => Navigator.of(context).pop(),
                          child: const Text("Cancel"),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: saving
                              ? null
                              : () async {
                                  await widget.controller.promoteTermsVersion(v['id']);
                                  if (context.mounted) {
                                    Navigator.of(context).pop();
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue[600],
                          ),
                          child: Text(saving ? "Saving..." : "Make Current", style: const TextStyle(color: Colors.white)),
                        ),
                      ),
                    ],
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  int _getTime(dynamic value) {
    if (value == null) return 0;
    if (value.runtimeType.toString() == 'Timestamp') {
      try {
        return (value as dynamic).millisecondsSinceEpoch;
      } catch (_) {
        return 0;
      }
    } else if (value is int) {
      return value;
    }
    return 0;
  }
}
