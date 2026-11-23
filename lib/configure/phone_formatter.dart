import 'package:flutter/services.dart';

class UKPhoneFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // If the new value is empty, return +44
    if (newValue.text.isEmpty) {
      return const TextEditingValue(
        text: '+44',
        selection: TextSelection.collapsed(offset: 3),
      );
    }

    // Ensure it always starts with +44
    if (!newValue.text.startsWith('+44')) {
      return oldValue;
    }

    // Relaxed check to allow multiple numbers with commas or spaces
    // Only allow digits, +, commas, and spaces
    if (!RegExp(r'^[0-9+,\s]*$').hasMatch(newValue.text)) {
      return oldValue;
    }

    return newValue;
  }
}

class SignupPhoneFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // Allow clearing the field
    if (newValue.text.isEmpty) {
      return newValue;
    }

    // Allow building up the + prefix
    if (newValue.text.startsWith('+')) {
      if (newValue.text == '+' || newValue.text == '+4') {
        return newValue;
      }
      if (newValue.text.startsWith('+44')) {
        String afterPrefix = newValue.text.substring(3);
        if (afterPrefix.length > 10 || !RegExp(r'^\d*$').hasMatch(afterPrefix)) {
          return oldValue;
        }
        return newValue;
      }
      return oldValue; // Disallow other country codes based on current logic
    }

    // If it doesn't start with +, it must be digits only
    if (!RegExp(r'^\d*$').hasMatch(newValue.text)) {
      return oldValue;
    }

    // For local numbers (e.g. 07123456789), allow up to 11 digits
    if (newValue.text.length > 11) {
      return oldValue;
    }

    return newValue;
  }
}
