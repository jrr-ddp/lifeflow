/// Input validation utility with user-friendly error messages
class Validators {
  /// Validate required field
  static String? required(String? value, {String fieldName = 'This field'}) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }
    return null;
  }

  /// Validate amount (must be positive number)
  static String? amount(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Amount is required';
    }

    final amount = double.tryParse(value);
    if (amount == null) {
      return 'Please enter a valid number';
    }

    if (amount <= 0) {
      return 'Amount must be greater than 0';
    }

    if (amount > 999999999) {
      return 'Amount is too large';
    }

    return null;
  }

  /// Validate that a set of category-split amounts adds up to the
  /// transaction's total amount (within a small rounding tolerance).
  /// Returns a user-friendly error message, or null when balanced.
  static String? categorySplitTotal({
    required double totalAmount,
    required double splitTotal,
  }) {
    if ((splitTotal - totalAmount).abs() > 0.01) {
      return 'Split amounts must add up to the total amount';
    }
    return null;
  }

  /// Validate positive number
  static String? positiveNumber(String? value, {String fieldName = 'Value'}) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }

    final number = double.tryParse(value);
    if (number == null) {
      return 'Please enter a valid number';
    }

    if (number < 0) {
      return '$fieldName must be positive';
    }

    return null;
  }

  /// Validate text length
  static String? length(
    String? value, {
    int? min,
    int? max,
    String fieldName = 'This field',
  }) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }

    if (min != null && value.trim().length < min) {
      return '$fieldName must be at least $min characters';
    }

    if (max != null && value.trim().length > max) {
      return '$fieldName must not exceed $max characters';
    }

    return null;
  }

  /// Validate category name
  static String? categoryName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Category name is required';
    }

    if (value.trim().length < 2) {
      return 'Category name must be at least 2 characters';
    }

    if (value.trim().length > 30) {
      return 'Category name must not exceed 30 characters';
    }

    // Check for special characters (allow only letters, numbers, spaces, &, -)
    final regex = RegExp(r'^[a-zA-Z0-9\s&\-]+$');
    if (!regex.hasMatch(value.trim())) {
      return 'Category name contains invalid characters';
    }

    return null;
  }

  /// Validate bill name
  static String? billName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Bill name is required';
    }

    if (value.trim().length < 2) {
      return 'Bill name must be at least 2 characters';
    }

    if (value.trim().length > 50) {
      return 'Bill name must not exceed 50 characters';
    }

    return null;
  }

  /// Validate task title
  static String? taskTitle(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Task title is required';
    }

    if (value.trim().length < 2) {
      return 'Task title must be at least 2 characters';
    }

    if (value.trim().length > 100) {
      return 'Task title must not exceed 100 characters';
    }

    return null;
  }

  /// Validate service name
  static String? serviceName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Service name is required';
    }

    if (value.trim().length < 2) {
      return 'Service name must be at least 2 characters';
    }

    if (value.trim().length > 50) {
      return 'Service name must not exceed 50 characters';
    }

    return null;
  }

  /// Validate note (optional, but with max length)
  static String? note(String? value, {int maxLength = 500}) {
    if (value == null || value.trim().isEmpty) {
      return null; // Note is optional
    }

    if (value.trim().length > maxLength) {
      return 'Note must not exceed $maxLength characters';
    }

    return null;
  }

  /// Validate email format
  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email is required';
    }

    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );

    if (!emailRegex.hasMatch(value.trim())) {
      return 'Please enter a valid email address';
    }

    return null;
  }

  /// Validate date is not in future (for transactions)
  static String? notInFuture(DateTime? date) {
    if (date == null) return 'Date is required';

    final today = DateTime.now();
    final dateOnly = DateTime(date.year, date.month, date.day);
    final todayOnly = DateTime(today.year, today.month, today.day);

    if (dateOnly.isAfter(todayOnly)) {
      return 'Date cannot be in the future';
    }

    return null;
  }

  /// Validate date range
  static String? dateRange(DateTime? startDate, DateTime? endDate) {
    if (startDate == null) return 'Start date is required';
    if (endDate == null) return 'End date is required';

    if (endDate.isBefore(startDate)) {
      return 'End date must be after start date';
    }

    return null;
  }

  /// Validate PIN (4 digits)
  static String? pin(String? value) {
    if (value == null || value.isEmpty) {
      return 'PIN is required';
    }

    if (value.length != 4) {
      return 'PIN must be 4 digits';
    }

    if (!RegExp(r'^\d{4}$').hasMatch(value)) {
      return 'PIN must contain only numbers';
    }

    return null;
  }

  /// Combine multiple validators
  static String? combine(
    String? value,
    List<String? Function(String?)> validators,
  ) {
    for (final validator in validators) {
      final error = validator(value);
      if (error != null) return error;
    }
    return null;
  }

  /// Validate required date
  static String? requiredDate(DateTime? date, {String fieldName = 'Date'}) {
    if (date == null) {
      return '$fieldName is required';
    }
    return null;
  }

  /// Validate date is not too far in past (for transactions)
  static String? transactionDate(DateTime? date) {
    if (date == null) return 'Date is required';

    final now = DateTime.now();
    final fiveYearsAgo = DateTime(now.year - 5, now.month, now.day);

    if (date.isBefore(fiveYearsAgo)) {
      return 'Date cannot be more than 5 years in the past';
    }

    if (date.isAfter(now)) {
      return 'Date cannot be in the future';
    }

    return null;
  }

  /// Validate due date is not in past (for bills/tasks)
  static String? dueDate(DateTime? date) {
    if (date == null) return 'Due date is required';

    final today = DateTime.now();
    final dateOnly = DateTime(date.year, date.month, date.day);
    final todayOnly = DateTime(today.year, today.month, today.day);

    if (dateOnly.isBefore(todayOnly)) {
      return 'Due date cannot be in the past';
    }

    return null;
  }

  /// Validate service date
  static String? serviceDate(DateTime? date) {
    if (date == null) return 'Service date is required';

    final now = DateTime.now();
    final tenYearsAgo = DateTime(now.year - 10, now.month, now.day);

    if (date.isBefore(tenYearsAgo)) {
      return 'Service date cannot be more than 10 years in the past';
    }

    if (date.isAfter(now)) {
      return 'Service date cannot be in the future';
    }

    return null;
  }

  /// Validate end date is after start date
  static String? endDateAfterStart(DateTime? startDate, DateTime? endDate) {
    if (startDate == null) return 'Start date is required';
    if (endDate == null) return null; // End date is optional

    if (endDate.isBefore(startDate)) {
      return 'End date must be after start date';
    }

    return null;
  }
}
