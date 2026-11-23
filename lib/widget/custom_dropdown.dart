import 'package:day_done/configure/app_style.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:flutter/material.dart';

class CustomDropdownField extends StatefulWidget {
  final String? label;
  final String? hintText;
  final Color? fillColor;
  final List<String> items;
  final String? value;
  final void Function(String?)? onChanged;
  final String Function(String value)? itemLabelBuilder;

  const CustomDropdownField({
    super.key,
    this.label,
    this.hintText,
    this.fillColor,
    required this.items,
    this.value,
    this.onChanged,
    this.itemLabelBuilder,
  });

  @override
  State<CustomDropdownField> createState() => _CustomDropdownFieldState();
}

class _CustomDropdownFieldState extends State<CustomDropdownField> {
  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    final border = OutlineInputBorder(
      borderSide: BorderSide(color: theme.dividerColor, width: 1),
      borderRadius: BorderRadius.circular(12),
    );

    final labelBuilder = widget.itemLabelBuilder ?? (String v) => v;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Visibility(
          visible: (widget.label?.isNotEmpty ?? false),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              widget.label ?? "",
              style: AppStyle.tx14W4001111.copyWith(color: theme.MprimaryText),
            ),
          ),
        ),

        DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue: widget.value,
          onChanged: widget.onChanged,
          decoration: InputDecoration(
            filled: true,
            isDense: true,
            fillColor: widget.fillColor ?? theme.McardBackground,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
            border: border,
            enabledBorder: border,
            focusedBorder: border,
            hintText: widget.hintText,
            hintStyle: AppStyle.tx14W4001111.copyWith(
              color: theme.MsecondaryText,
            ),
          ),
          icon: Icon(
            Icons.keyboard_arrow_down_rounded,
            color: theme.MsecondaryText,
            size: 20,
          ),
          style: AppStyle.tx14W4001111.copyWith(color: theme.MprimaryText),
          dropdownColor: theme.McardBackground,
          borderRadius: BorderRadius.circular(12),
          items: widget.items
              .map(
                (item) => DropdownMenuItem<String>(
                  value: item,
                  child: Text(
                    labelBuilder(item),
                    overflow: TextOverflow.ellipsis,
                    style: AppStyle.tx14W4001111.copyWith(
                      color: theme.MprimaryText,
                    ),
                  ),
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}
