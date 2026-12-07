import 'package:flutter/services.dart';

final TextInputFormatter decimalInputFormatter =
    TextInputFormatter.withFunction((oldValue, newValue) {
      return RegExp(r'^\d*\.?\d*$').hasMatch(newValue.text)
          ? newValue
          : oldValue;
    });
