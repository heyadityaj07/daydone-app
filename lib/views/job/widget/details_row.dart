import 'package:day_done/configure/app_style.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/extenstion/size_box.dart';
import 'package:flutter/material.dart';

class DetailsRow extends StatefulWidget {
  final String? title, value;
  const DetailsRow({super.key, this.title, this.value});

  @override
  State<DetailsRow> createState() => _DetailsRowState();
}

class _DetailsRowState extends State<DetailsRow> {
  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.title ?? "",
          style: AppStyle.tx14W4001111.copyWith(
            fontSize: 12,
            color: theme.MsecondaryText,
          ),
        ),
        4.height,
        Text(
          widget.value ?? "",
          style: AppStyle.tx14W4001111.copyWith(
            fontSize: 16,
            color: widget.value == "Pending"
                ? Color(0xffF59E0B)
                : theme.MprimaryText,
          ),
        ),
      ],
    );
  }
}
