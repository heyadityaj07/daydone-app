import 'package:day_done/configure/color.dart';
import 'package:flutter/cupertino.dart';

class AppFont {
  static String get outfit => "Outfit";
}

class AppStyle {
  static TextStyle get tx16W500White => TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w500,
    fontFamily: AppFont.outfit,
    color: white,
  );
  static TextStyle get tx14W4001111 => TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    fontFamily: AppFont.outfit,
    color: Color(0xff111111),
  );
}
