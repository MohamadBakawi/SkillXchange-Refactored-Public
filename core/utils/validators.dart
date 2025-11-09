// file: lib/core/utils/validators.dart

/// A utility class containing reusable validation functions for FormFields.
///
/// Each method follows the `String? Function(String?)` signature required by
/// the `validator` property of a TextFormField. It returns an error string
/// if the validation fails, and `null` if the input is valid.
class Validators {
  /// Checks if the value is not null or empty after trimming whitespace.
  ///
  /// [fieldName] is used to create a user-friendly error message,
  /// e.g., "Full Name is required."
  static String? isNotEmpty(String? value, {String fieldName = 'This field'}) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required.';
    }
    return null;
  }

  /// Validates a standard email format.
  /// It checks for both emptiness and a common email pattern.
  static String? isValidEmail(String? value) {
    final emptyCheck = isNotEmpty(value, fieldName: 'Email');
    if (emptyCheck != null) {
      return emptyCheck;
    }
    // A common, reasonably strict email regex.
    final emailRegex = RegExp(r"^[a-zA-Z0-9.a-zA-Z0-9.!#$%&'*+/=?^_`{|}~-]+@[a-zA-Z0-9]+\.[a-zA-Z]+$");
    if (!emailRegex.hasMatch(value!)) {
      return 'Please enter a valid email address.';
    }
    return null;
  }

  /// Validates if a string represents a valid, absolute URL.
  /// This validator treats an empty value as valid, as URLs are often optional.
  static String? isValidUrl(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null; // URL is optional, so an empty value is valid.
    }
    // `isAbsolute` checks for a scheme like "http://" or "https://".
    if (Uri.tryParse(value)?.isAbsolute != true) {
      return 'Please enter a valid URL (e.g., https://example.com).';
    }
    return null;
  }

  /// Validates that a password meets a minimum length requirement.
  static String? isMinLength(String? value, int minLength, {String fieldName = 'This field'}) {
    final emptyCheck = isNotEmpty(value, fieldName: fieldName);
    if (emptyCheck != null) {
      return emptyCheck;
    }
    if (value!.length < minLength) {
      return '$fieldName must be at least $minLength characters long.';
    }
    return null;
  }

  /// Validates that an age is within a reasonable range (e.g., 16-100).
  static String? isValidAge(String? value) {
    final emptyCheck = isNotEmpty(value, fieldName: 'Age');
    if (emptyCheck != null) {
      return emptyCheck;
    }
    final age = int.tryParse(value!);
    if (age == null) {
      return 'Please enter a valid number for age.';
    }
    if (age < 16 || age > 100) {
      return 'Please enter a realistic age (between 16 and 100).';
    }
    return null;
  }

  /// Validates that the input is a valid number and optionally within a range.
  static String? isNumeric(String? value, {String fieldName = 'This field', double? min, double? max}) {
    final emptyCheck = isNotEmpty(value, fieldName: fieldName);
    if (emptyCheck != null) {
      return emptyCheck;
    }
    final number = double.tryParse(value!);
    if (number == null) {
      return '$fieldName must be a valid number.';
    }
    if (min != null && number < min) {
      return '$fieldName must be at least $min.';
    }
    if (max != null && number > max) {
      return '$fieldName must not exceed $max.';
    }
    return null;
  }
}