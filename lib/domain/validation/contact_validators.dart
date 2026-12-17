abstract final class ContactValidators {
  static final RegExp _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');
  static final RegExp _phoneCharacters = RegExp(r'^[+]?[0-9\s\-().]+$');
  static final RegExp _nonDigits = RegExp(r'[^0-9]');

  static String? firstName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'First name is required';
    return null;
  }

  static String? email(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Email is required';
    if (!_emailPattern.hasMatch(email)) return 'Enter a valid email address';
    return null;
  }

  static String? phone(String? value) {
    final phone = value?.trim() ?? '';
    if (phone.isEmpty) return 'Phone number is required';
    if (!_phoneCharacters.hasMatch(phone)) {
      return 'Use digits, spaces, +, -, ( ) only';
    }
    final digits = phone.replaceAll(_nonDigits, '');
    if (digits.length < 7 || digits.length > 15) {
      return 'Enter a valid phone number (7–15 digits)';
    }
    return null;
  }
}
