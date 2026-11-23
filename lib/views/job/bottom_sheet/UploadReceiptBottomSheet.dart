import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:flutter/material.dart';

class UploadReceiptBottomSheet extends StatelessWidget {
  const UploadReceiptBottomSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          /// HEADER
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Upload Receipt",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                  color: theme.MprimaryText,
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  height: 28,
                  width: 28,
                  decoration: BoxDecoration(
                    color: theme.isDarkMode ? Colors.white : Colors.black,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.close,
                    size: 16,
                    color: theme.isDarkMode ? Colors.black : Colors.white,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          /// DESCRIPTION
          Text(
            "Upload receipts to keep expense records organized and linked to this job.",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: theme.MsecondaryText,
              fontWeight: FontWeight.w400,
            ),
          ),

          const SizedBox(height: 20),

          /// UPLOAD OPTIONS TITLE
          const Text(
            "Upload Options",
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w400),
          ),

          const SizedBox(height: 14),

          /// OPTIONS ROW
          Row(
            children: [
              /// CAMERA OPTION
              Expanded(
                child: _optionCard(
                  context: context,
                  icon: Icons.camera_alt_outlined,
                  title: "Capture a photo using your camera",
                ),
              ),

              const SizedBox(width: 14),

              /// FILE OPTION
              Expanded(
                child: _optionCard(
                  context: context,
                  icon: Icons.insert_drive_file_outlined,
                  title: "Upload a receipt from your device",
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          /// SUPPORTED TEXT
          Center(
            child: Text(
              "Supported formats: JPG, PNG\nMaximum size: 10 MB per photo",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: theme.MdisabledText,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),

          const SizedBox(height: 24),

          /// UPLOAD BUTTON
          SizedBox(
            width: double.infinity,
            child: Container(
              height: 50,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: const LinearGradient(
                  colors: [Color(0xFF58ACFE), Color(0xFF1E5DE7)],
                ),
              ),
              child: Center(
                child: Text(
                  "Upload Receipt",
                  style: TextStyle(
                    color: theme.MprimaryText,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 16),

          /// CANCEL
          Center(
            child: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                height: 50,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: theme.isDarkMode ? darkSecondaryBackground : accent4,
                ),
                child: Center(
                  child: const Text(
                    "Cancel",
                    style: TextStyle(
                      fontSize: 15,
                      color: primary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /////////////////////////////////////////////////
  /// OPTION CARD WIDGET
  /////////////////////////////////////////////////

  Widget _optionCard({
    required IconData icon,
    required String title,
    required BuildContext context,
  }) {
    final theme = ThemeConfig(context);
    return Column(
      children: [
        Container(
          height: 90,
          decoration: BoxDecoration(
            color: theme.MsecondaryBackground,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: theme.MstrokeColor, width: 1),
          ),
          child: Center(
            child: Icon(icon, size: 34, color: theme.MsecondaryText),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            color: theme.MsecondaryText,
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
  }
}
