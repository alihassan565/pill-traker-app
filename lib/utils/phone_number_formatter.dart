import 'package:flutter/services.dart';

class PhoneNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    // Ensure the prefix "+92" is always present
    if (!newValue.text.startsWith('+92')) {
      return oldValue;
    }

    // Allow only digits after "+92" and limit to 10 digits
    String newText = newValue.text;
    if (newText.length > 3) {
      String digitsAfterPrefix = newText.substring(3).replaceAll(RegExp(r'[^0-9]'), '');
      newText = '+92$digitsAfterPrefix';
    }

    // Limit total length to 13 characters
    if (newText.length > 13) {
      newText = newText.substring(0, 13);
    }

    return TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: newText.length),
    );
  }
}
