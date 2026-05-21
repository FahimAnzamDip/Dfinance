// TODO: Replace plain-text local password with secure storage/hash in a future version.
class AppConstants {
  AppConstants._();

  // Local credentials (MVP only — should use secure storage later)
  static const String adminUsername = 'dip';
  static const String adminPassword = '1234';

  // App info
  static const String appName = 'Dfinance';
  static const String appVersion = '0.1';
  static const String appTagline = 'Simple money tracking';
  static const String currencySymbol = '৳';
  static const String currencyCode = 'BDT';

  // Account types
  static const List<String> accountTypes = [
    'Cash',
    'Bank',
    'bKash',
    'Nagad',
    'Rocket',
    'Other',
  ];

  // Expense categories
  static const List<String> expenseCategories = [
    'Food',
    'Transport',
    'Shopping',
    'Bills',
    'Rent',
    'Groceries',
    'Mobile Recharge',
    'Health',
    'Education',
    'Entertainment',
    'Family',
    'Other',
  ];

  // Income categories
  static const List<String> incomeCategories = [
    'Salary',
    'Freelance',
    'Business',
    'Gift',
    'Bonus',
    'Rental Income',
    'Other',
  ];

  // Bill categories
  static const List<String> billCategories = [
    'Electricity',
    'Water',
    'Gas',
    'Internet',
    'Phone',
    'Rent',
    'Insurance',
    'Subscription',
    'Other',
  ];

  // Repeat types
  static const List<String> repeatTypes = [
    'none',
    'weekly',
    'monthly',
    'yearly',
  ];

  // Frequencies
  static const List<String> frequencies = [
    'daily',
    'weekly',
    'monthly',
    'yearly',
  ];

  // Transaction types
  static const String income = 'income';
  static const String expense = 'expense';
  static const String transferOut = 'transfer_out';
  static const String transferIn = 'transfer_in';
  static const String adjustmentAdd = 'adjustment_add';
  static const String adjustmentSub = 'adjustment_sub';

  static const String balanceAdjustmentCategory = 'Balance Adjustment';

  // Bill statuses
  static const String unpaid = 'unpaid';
  static const String paid = 'paid';

  // Account icons map
  static const Map<String, String> accountTypeIcons = {
    'Cash': 'cash',
    'Bank': 'bank',
    'bKash': 'bkash',
    'Nagad': 'nagad',
    'Rocket': 'rocket',
    'Other': 'other',
  };
}
