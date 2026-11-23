import 'package:day_done/configure/theme_helper.dart';
import 'package:flutter/material.dart';
import 'package:day_done/configure/color.dart';

class CustomCheckBox extends StatelessWidget {
  final bool? isChecked;
  final void Function()? onTap;
  const CustomCheckBox({super.key, this.isChecked = false, this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return GestureDetector(
      onTap: onTap,
      //     () {
      //   setState(() {
      //     isChecked = !isChecked;
      //   });
      // },
      child: Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: (isChecked ?? false) ? colorPrimary : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: (isChecked ?? false) ? colorPrimary : theme.MdisabledText,
            width: 1.5,
          ),
        ),
        child: (isChecked ?? false)
            ? const Icon(Icons.check, size: 18, color: Colors.white)
            : null,
      ),
    );
  }
}
