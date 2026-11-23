import 'package:day_done/configure/app_style.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:flutter/material.dart';

class CustomTextformField extends StatefulWidget {
  final String? label, hintText;
  final Color? fillColor;
  final Widget? suffix;
  final Widget? prefix; // ✅ added
  final bool? readOnly;
  final void Function()? onTap;
  final int? maxLines;

  // ✅ NEW
  final TextEditingController? controller;
  final String? initialValue; // ✅ added
  final void Function(String)? onChanged;
  final TextInputType? keyboardType; // ✅ added

  const CustomTextformField({
    super.key,
    this.label,
    this.readOnly = false,
    this.suffix,
    this.prefix, // ✅ added
    this.maxLines = 1,
    this.onTap,
    this.hintText,
    this.fillColor,
    this.controller, // ✅ added
    this.initialValue, // ✅ added
    this.onChanged, // ✅ added
    this.keyboardType,
    this.textInputAction,
    this.onFieldSubmitted,
  });

  final TextInputAction? textInputAction;
  final void Function(String)? onFieldSubmitted;

  @override
  State<CustomTextformField> createState() => _CustomTextformFieldState();
}

class _CustomTextformFieldState extends State<CustomTextformField> {
  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    InputBorder border = OutlineInputBorder(
      borderSide: BorderSide(color: theme.MstrokeColor, width: 1),
      borderRadius: BorderRadius.circular(12),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Visibility(
          visible: (widget.label?.isNotEmpty ?? false),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              widget.label ?? "",
              style: TextStyle(
                color: theme.MprimaryText,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
        ),
        TextFormField(
          controller: widget.controller, // ✅ added
          initialValue: widget.initialValue, // ✅ added
          onChanged: widget.onChanged, // ✅ added
          onTap: widget.onTap,
          maxLines: widget.maxLines,
          readOnly: widget.readOnly ?? false,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          onFieldSubmitted: widget.onFieldSubmitted,
          decoration: InputDecoration(
            border: border,
            suffixIcon: widget.suffix,
            prefixIcon: widget.prefix, // ✅ added
            filled: true,
            fillColor: widget.fillColor ?? theme.McardBackground,
            hintText: widget.hintText,
            hintStyle: AppStyle.tx14W4001111.copyWith(
              color: theme.MsecondaryText,
            ),
            enabledBorder: border,
            focusedBorder: border,
          ),
        ),
      ],
    );
  }
}
