import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// Custom function for text style with Outfit font
TextStyle outfitTextStyle({
  required double fontSize,
  FontWeight fontWeight = FontWeight.w500,
  Color color = Colors.black,
  double? letterSpacing,
  double? height,
}) {
  return GoogleFonts.outfit(
    fontSize: fontSize,
    fontWeight: fontWeight,
    color: color,
    letterSpacing: letterSpacing,
    height: height,
  );
}

// Predefined medium text style
TextStyle outfitMedium({
  required double fontSize,
  Color color = Colors.black,
  double? letterSpacing,
  double? height,
}) {
  return outfitTextStyle(
    fontSize: fontSize,
    fontWeight: FontWeight.w500,
    color: color,
    letterSpacing: letterSpacing,
    height: height,
  );
}

// Predefined bold text style
TextStyle outfitBold({
  required double fontSize,
  Color color = Colors.black,
  double? letterSpacing,
  double? height,
}) {
  return outfitTextStyle(
    fontSize: fontSize,
    fontWeight: FontWeight.bold,
    color: color,
    letterSpacing: letterSpacing,
    height: height,
  );
}

// Predefined regular text style
TextStyle outfitRegular({
  required double fontSize,
  Color color = Colors.black,
  double? letterSpacing,
  double? height,
}) {
  return outfitTextStyle(
    fontSize: fontSize,
    fontWeight: FontWeight.normal,
    color: color,
    letterSpacing: letterSpacing,
    height: height,
  );
}
