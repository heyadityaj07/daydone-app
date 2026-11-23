import 'package:day_done/configure/app_style.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/extenstion/size_box.dart';
import 'package:flutter/material.dart';

class PaymentCard extends StatefulWidget {
  final String? title;
  final Widget? child;
  const PaymentCard({super.key, this.title, this.child});

  @override
  State<PaymentCard> createState() => _PaymentCardState();
}

class _PaymentCardState extends State<PaymentCard> {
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
        8.height,
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: theme.McardBackground,
            border: Border.all(color: theme.MstrokeColor, width: 1),
            borderRadius: BorderRadius.circular(16),
          ),
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: widget.child,
        ),
      ],
    );
  }
}
