import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:flutter/material.dart';

class PastDatedJobDialog extends StatelessWidget {
  final bool? isDarkMode;
  const PastDatedJobDialog({super.key, this.isDarkMode});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final isDark = isDarkMode ?? theme.isDarkMode;

    final dialogBg = isDark ? const Color(0xFF161616) : Colors.white;
    final dialogBorder =
        isDark ? const Color(0xFF2A2A2A) : const Color(0xFFE5E7EB);
    final primaryTextColor = isDark ? Colors.white : const Color(0xFF111827);
    final bodyTextColor =
        isDark ? const Color(0xFFA1A1AA) : const Color(0xFF4B5563);
    final closeIconColor =
        isDark ? const Color(0xFFA1A1AA) : const Color(0xFF9CA3AF);
    final outlinedBg =
        isDark ? const Color(0xFF202020) : Colors.white;
    final outlinedBorderColor =
        isDark ? const Color(0xFF333333) : const Color(0xFFE5E7EB);
    final outlinedTextColor =
        isDark ? Colors.white : const Color(0xFF374151);

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: dialogBorder,
          width: 1,
        ),
      ),
      backgroundColor: dialogBg,
      surfaceTintColor: Colors.transparent,
      elevation: isDark ? 0 : 8,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(maxWidth: 440),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Header: Alert Icon + Title + Close Button
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF1E3A8A).withValues(alpha: 0.35)
                        : const Color(0xFFEBF3FE),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.warning_amber_rounded,
                    color: isDark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB),
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    "Past-dated job",
                    style: outfitBold(
                      fontSize: 18,
                      color: primaryTextColor,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(null),
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      Icons.close,
                      size: 20,
                      color: closeIconColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Dialog Description
            Text(
              "This job is scheduled for a date in the past. Choose whether to skip the booking confirmation configured for this customer.",
              style: outfitRegular(
                fontSize: 14,
                color: bodyTextColor,
              ).copyWith(height: 1.45),
            ),
            const SizedBox(height: 24),

            // Action Buttons
            Row(
              children: [
                // Continue sending (skipConfirmation: false)
                Expanded(
                  child: InkWell(
                    onTap: () => Navigator.of(context).pop(false),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 8,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: outlinedBorderColor),
                        borderRadius: BorderRadius.circular(8),
                        color: outlinedBg,
                      ),
                      alignment: Alignment.center,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          "Continue sending",
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          style: outfitMedium(
                            fontSize: 12,
                            color: outlinedTextColor,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),

                // Skip sending confirmation (skipConfirmation: true)
                Expanded(
                  child: InkWell(
                    onTap: () => Navigator.of(context).pop(true),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1D61F2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      alignment: Alignment.center,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          "Skip sending confirmation",
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          style: outfitMedium(
                            fontSize: 12,
                            color: Colors.white,
                          ),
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
  }
}
