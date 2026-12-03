import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Locale-aware formatters for Brazilian Portuguese (`pt_BR`).
class Formatters {
  const Formatters._();

  static final NumberFormat _brl = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: r'R$',
    decimalDigits: 2,
  );

  static String currency(num value) => _brl.format(value);

  static String unitPrice(double price, double unitQty, String unitMeasure) {
    if (unitQty <= 0) return currency(price);
    final perUnit = price / unitQty;
    return '${currency(perUnit)}/$unitMeasure';
  }

  static String shortDate(DateTime date) {
    return DateFormat('dd/MM/yyyy', 'pt_BR').format(date);
  }

  static String dateTimeShort(DateTime date) {
    return DateFormat("dd MMM, HH'h'mm", 'pt_BR').format(date);
  }

  static String relativeDaysLabel(int days) {
    if (days <= 1) return 'aproximadamente 1 dia';
    return 'aproximadamente $days dias';
  }
}

/// Bottom scroll padding so list items glide beneath translucent Android nav bar.
EdgeInsets edgeToEdgeListPadding(
  BuildContext context, {
  double horizontal = 16,
  double top = 12,
  double extraBottom = 28,
}) {
  return EdgeInsets.only(
    left: horizontal,
    right: horizontal,
    top: top,
    bottom: MediaQuery.viewPaddingOf(context).bottom + extraBottom,
  );
}

/// Tabular numerals extension for prices, discounts, timers, and counters.
extension TabularTextStyle on TextStyle {
  TextStyle get tabular => copyWith(
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}

/// Safe API string guard preventing raw "null" or empty strings in UI.
extension SafeDisplayString on String? {
  String orPlaceholder([String fallback = '—']) {
    final trimmed = this?.trim();
    if (trimmed == null ||
        trimmed.isEmpty ||
        trimmed.toLowerCase() == 'null') {
      return fallback;
    }
    return trimmed;
  }
}

/// Brazilian phone formatter `(11) 98765-4321` stripping dial codes on paste.
class BrPhoneInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('55') && digits.length > 11) {
      digits = digits.substring(2);
    }
    if (digits.length > 11) {
      digits = digits.substring(0, 11);
    }

    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i == 0) buffer.write('(');
      if (i == 2) buffer.write(') ');
      if (digits.length > 10 && i == 7) buffer.write('-');
      if (digits.length <= 10 && i == 6) buffer.write('-');
      buffer.write(digits[i]);
    }

    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
