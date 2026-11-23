import 'package:day_done/configure/app_style.dart';
import 'package:flutter/material.dart';

class CustomButton extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  final List<Color>? colors;
  final double? height;
  final Color? boxColor, textColor;
  final BorderRadiusGeometry? borderRadius;
  final bool isLoading;
  final IconData? icon;
  final BoxBorder? border;

  const CustomButton({
    super.key,
    required this.text,
    required this.onTap,
    this.height,
    this.textColor,
    this.boxColor,
    this.borderRadius,
    this.colors,
    this.isLoading = false,
    this.icon,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Container(
        height: height ?? 40,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: boxColor,
          border: border,
          gradient: colors != null
              ? LinearGradient(
                  colors: colors ?? [Color(0xFF5A9BD8), Color(0xFF2E63D4)],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                )
              : null,
          borderRadius: borderRadius ?? BorderRadius.circular(40),
        ),
        alignment: Alignment.center,
        child: isLoading
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, color: textColor ?? Colors.white, size: 18),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      text,
                      style: AppStyle.tx16W500White.copyWith(color: textColor),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
