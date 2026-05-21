import 'package:intl/intl.dart';
import '../constants/app_constants.dart';

class CurrencyHelper {
  CurrencyHelper._();

  static final _fmt = NumberFormat('#,##0.##', 'en_US');

  /// formatMoney(45000) => ৳45,000
  static String formatMoney(double amount) {
    return '${AppConstants.currencySymbol}${_fmt.format(amount)}';
  }

  /// formatSignedMoney(45000, 'income') => +৳45,000
  /// formatSignedMoney(250, 'expense') => -৳250
  static String formatSignedMoney(double amount, String type) {
    final formatted = formatMoney(amount);
    if (type == AppConstants.income ||
        type == AppConstants.transferIn ||
        type == AppConstants.adjustmentAdd) {
      return '+$formatted';
    }
    if (type == AppConstants.expense ||
        type == AppConstants.transferOut ||
        type == AppConstants.adjustmentSub) {
      return '-$formatted';
    }
    return formatted;
  }
}
