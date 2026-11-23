import 'package:flutter/material.dart';
import 'package:day_done/configure/app_style.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/configure/color.dart';

void showCopyQuoteItemsDialog({
  required BuildContext context,
  required int lineItemsFound,
  required int willBeCopied,
  required int existingTodosCount,
  required void Function(bool replace) onConfirm,
  Color? primaryColor,
}) {
  final theme = ThemeConfig(context);
  final effectivePrimary = primaryColor ?? primary;
  bool replace = true;
  
  showDialog(
    context: context,
    builder: (BuildContext context) {
      return StatefulBuilder(
        builder: (context, setState) {
          return Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            backgroundColor: theme.McardBackground,
            child: Container(
              width: 400,
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: effectivePrimary.withValues(alpha: theme.isDarkMode ? 0.2 : 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.content_copy,
                          color: effectivePrimary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Copy Quote Line Items to To-Dos',
                          style: AppStyle.tx14W4001111.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: theme.MprimaryText,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Create operational To-Dos from your current quote line items.',
                    style: AppStyle.tx14W4001111.copyWith(
                      color: theme.MsecondaryText,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: theme.isDarkMode ? const Color(0xFF2C2C2E) : const Color(0xFFF9FAFB),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: theme.MstrokeColor),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Line items found',
                              style: TextStyle(
                                color: theme.MsecondaryText,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              lineItemsFound.toString(),
                              style: TextStyle(
                                color: theme.MprimaryText,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Divider(height: 1, thickness: 1),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Will be copied',
                              style: TextStyle(
                                color: theme.MsecondaryText,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              willBeCopied.toString(),
                              style: TextStyle(
                                color: theme.MprimaryText,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (existingTodosCount > 0) ...[
                    const SizedBox(height: 20),
                    Text(
                      '$existingTodosCount existing To-Do${existingTodosCount == 1 ? '' : 's'} found:',
                      style: TextStyle(
                        fontSize: 13,
                        color: theme.MsecondaryText,
                      ),
                    ),
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: () => setState(() => replace = true),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: replace ? effectivePrimary : theme.MstrokeColor,
                            width: replace ? 2 : 1,
                          ),
                          borderRadius: BorderRadius.circular(8),
                          color: replace ? effectivePrimary.withValues(alpha: theme.isDarkMode ? 0.15 : 0.05) : Colors.transparent,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Radio<bool>(
                              value: true,
                              groupValue: replace,
                              activeColor: effectivePrimary,
                              fillColor: MaterialStateProperty.resolveWith<Color>((Set<MaterialState> states) {
                                if (states.contains(MaterialState.selected)) {
                                  return effectivePrimary;
                                }
                                return theme.MsecondaryText;
                              }),
                              onChanged: (val) => setState(() => replace = val!),
                              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              visualDensity: const VisualDensity(horizontal: -4, vertical: -4),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Replace all existing To-Dos',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w500,
                                      color: theme.MprimaryText,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'This will permanently remove all existing To-Dos before creating new ones.',
                                    style: TextStyle(
                                      color: theme.MsecondaryText,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () => setState(() => replace = false),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: !replace ? effectivePrimary : theme.MstrokeColor,
                            width: !replace ? 2 : 1,
                          ),
                          borderRadius: BorderRadius.circular(8),
                          color: !replace ? effectivePrimary.withValues(alpha: theme.isDarkMode ? 0.15 : 0.05) : Colors.transparent,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Radio<bool>(
                              value: false,
                              groupValue: replace,
                              activeColor: effectivePrimary,
                              fillColor: MaterialStateProperty.resolveWith<Color>((Set<MaterialState> states) {
                                if (states.contains(MaterialState.selected)) {
                                  return effectivePrimary;
                                }
                                return theme.MsecondaryText;
                              }),
                              onChanged: (val) => setState(() => replace = val!),
                              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              visualDensity: const VisualDensity(horizontal: -4, vertical: -4),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Append new To-Dos',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w500,
                                      color: theme.MprimaryText,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Keep existing To-Dos and add new ones from line items',
                                    style: TextStyle(
                                      color: theme.MsecondaryText,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: theme.MstrokeColor),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: Text(
                          'Cancel',
                          style: TextStyle(
                            color: theme.MprimaryText,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: () {
                          Navigator.of(context).pop();
                          onConfirm(replace);
                        },
                        icon: const Icon(
                          Icons.content_copy,
                          size: 16,
                          color: Colors.white,
                        ),
                        label: Text(
                          'Copy $willBeCopied To-Do${willBeCopied == 1 ? '' : 's'}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: effectivePrimary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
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
      );
    },
  );
}
