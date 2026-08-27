class Validators {
  Validators._();

  static String? required(String? value, [String fieldName = 'This field']) {
    if (value == null || value.trim().isEmpty) return '$fieldName is required';
    return null;
  }

  static String? ratingRange(double? value) {
    if (value == null) return 'Rating is required';
    if (value < 0 || value > 10) return 'Rating must be between 0 and 10';
    return null;
  }

  static String? dateNotFuture(DateTime? date) {
    if (date == null) return 'Date is required';
    if (date.isAfter(DateTime.now())) return 'Date cannot be in the future';
    return null;
  }

  static String? timestampSeconds(int? seconds, {int? maxSeconds}) {
    if (seconds == null) return 'Time is required';
    if (seconds < 0) return 'Time cannot be negative';
    if (maxSeconds != null && seconds >= maxSeconds) {
      return 'Time must be less than $maxSeconds seconds';
    }
    return null;
  }

  static String? maxLength(String? value, int max, [String fieldName = 'This field']) {
    if (value != null && value.length > max) {
      return '$fieldName must be $max characters or less';
    }
    return null;
  }

  static String? templateName(String? value) {
    final req = required(value, 'Template name');
    if (req != null) return req;
    if (value!.trim().length < 2) return 'Name must be at least 2 characters';
    return null;
  }
}
