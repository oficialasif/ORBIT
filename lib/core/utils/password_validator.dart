/// Password & input validation rules for Orbit authentication.
class PasswordCheckResult {
  final bool hasMinLength;
  final bool hasMaxLength;
  final bool hasUppercase;
  final bool hasLowercase;
  final bool hasDigit;
  final bool hasSpecialChar;
  final bool hasNoSpaces;
  final bool notCommonOrEmail;

  const PasswordCheckResult({
    required this.hasMinLength,
    required this.hasMaxLength,
    required this.hasUppercase,
    required this.hasLowercase,
    required this.hasDigit,
    required this.hasSpecialChar,
    required this.hasNoSpaces,
    required this.notCommonOrEmail,
  });

  bool get isValid =>
      hasMinLength &&
      hasMaxLength &&
      hasUppercase &&
      hasLowercase &&
      hasDigit &&
      hasSpecialChar &&
      hasNoSpaces &&
      notCommonOrEmail;

  double get strengthScore {
    int passed = 0;
    if (hasMinLength) passed++;
    if (hasUppercase) passed++;
    if (hasLowercase) passed++;
    if (hasDigit) passed++;
    if (hasSpecialChar) passed++;
    if (hasNoSpaces && hasMaxLength && notCommonOrEmail) passed++;
    return passed / 6.0;
  }
}

class AuthInputValidator {
  static const int minPasswordLength = 8;
  static const int maxPasswordLength = 64;

  static final RegExp _uppercaseRegex = RegExp(r'[A-Z]');
  static final RegExp _lowercaseRegex = RegExp(r'[a-z]');
  static final RegExp _digitRegex = RegExp(r'[0-9]');
  static final RegExp _specialRegex = RegExp(r'[!@#\$%^&*(),.?":{}|<>_\-+=\[\]\\\/~`;]');
  static final RegExp _whitespaceRegex = RegExp(r'\s');
  static final RegExp _emailRegex = RegExp(r'^[\w\.\+\-]+@([\w\-]+\.)+[a-zA-Z]{2,}$');
  static final RegExp _bdPhoneRegex = RegExp(r'^(\+88)?01[3-9]\d{8}$');

  static const Set<String> _commonWeakPasswords = {
    'password',
    'password123',
    'password1!',
    '12345678',
    '123456789',
    'qwerty123',
    'qwerty1!',
    'admin123',
    'orbit123',
    'orbit2025',
    'letmein1!',
    'welcome1!',
  };

  static PasswordCheckResult checkPassword(String password, {String? email}) {
    final trimmedEmailLocal = (email ?? '').split('@').first.trim().toLowerCase();
    final lowerPwd = password.toLowerCase();

    final notCommon = !_commonWeakPasswords.contains(lowerPwd) &&
        (trimmedEmailLocal.length < 3 || !lowerPwd.contains(trimmedEmailLocal));

    return PasswordCheckResult(
      hasMinLength: password.length >= minPasswordLength,
      hasMaxLength: password.length <= maxPasswordLength,
      hasUppercase: _uppercaseRegex.hasMatch(password),
      hasLowercase: _lowercaseRegex.hasMatch(password),
      hasDigit: _digitRegex.hasMatch(password),
      hasSpecialChar: _specialRegex.hasMatch(password),
      hasNoSpaces: !_whitespaceRegex.hasMatch(password),
      notCommonOrEmail: notCommon,
    );
  }

  static String? validatePassword(String? value, {String? email, bool isBangla = false}) {
    final pwd = value ?? '';
    if (pwd.isEmpty) {
      return isBangla ? 'পাসওয়ার্ড দেওয়া আবশ্যক।' : 'Password is required.';
    }
    if (pwd.length < minPasswordLength) {
      return isBangla
          ? 'পাসওয়ার্ড কমপক্ষে $minPasswordLength অক্ষরের হতে হবে।'
          : 'Password must be at least $minPasswordLength characters.';
    }
    if (pwd.length > maxPasswordLength) {
      return isBangla
          ? 'পাসওয়ার্ড সর্বোচ্চ $maxPasswordLength অক্ষরের মধ্যে হতে হবে।'
          : 'Password must not exceed $maxPasswordLength characters.';
    }
    if (_whitespaceRegex.hasMatch(pwd)) {
      return isBangla
          ? 'পাসওয়ার্ডে কোনো স্পেস (space) ব্যবহার করা যাবে না।'
          : 'Password cannot contain spaces.';
    }

    final check = checkPassword(pwd, email: email);
    if (!check.hasUppercase) {
      return isBangla
          ? 'কমপক্ষে একটি বড় হাতের অক্ষর (A-Z) দিন।'
          : 'Include at least one uppercase letter (A-Z).';
    }
    if (!check.hasLowercase) {
      return isBangla
          ? 'কমপক্ষে একটি ছোট হাতের অক্ষর (a-z) দিন।'
          : 'Include at least one lowercase letter (a-z).';
    }
    if (!check.hasDigit) {
      return isBangla
          ? 'কমপক্ষে একটি সংখ্যা (0-9) দিন।'
          : 'Include at least one number (0-9).';
    }
    if (!check.hasSpecialChar) {
      return isBangla
          ? 'কমপক্ষে একটি বিশেষ চিহ্ন (যেমন @, #, \$, !) দিন।'
          : 'Include at least one special character (e.g. @, #, \$, !).';
    }
    if (!check.notCommonOrEmail) {
      return isBangla
          ? 'সহজ পাসওয়ার্ড বা ইমেইলের অংশ ব্যবহার করবেন না।'
          : 'Avoid common passwords or parts of your email.';
    }
    return null;
  }

  static String? validateLoginPassword(String? value, {bool isBangla = false}) {
    final pwd = value ?? '';
    if (pwd.isEmpty) {
      return isBangla ? 'পাসওয়ার্ড দিন।' : 'Please enter your password.';
    }
    if (pwd.length > maxPasswordLength) {
      return isBangla
          ? 'পাসওয়ার্ড সর্বোচ্চ $maxPasswordLength অক্ষরের হতে হবে।'
          : 'Password cannot exceed $maxPasswordLength characters.';
    }
    return null;
  }

  static String? validateEmail(String? value, {bool isBangla = false}) {
    final email = (value ?? '').trim();
    if (email.isEmpty) {
      return isBangla ? 'ইমেইল ঠিকানা দিন।' : 'Email address is required.';
    }
    if (email.length > 254 || !_emailRegex.hasMatch(email)) {
      return isBangla ? 'সঠিক ইমেইল ঠিকানা লিখুন।' : 'Enter a valid email address.';
    }
    return null;
  }

  static String? validateDisplayName(String? value, {bool isBangla = false}) {
    final name = (value ?? '').trim();
    if (name.isEmpty) {
      return isBangla ? 'আপনার নাম লিখুন।' : 'Full name is required.';
    }
    if (name.length < 2) {
      return isBangla ? 'নাম কমপক্ষে ২ অক্ষরের হতে হবে।' : 'Name must be at least 2 characters.';
    }
    if (name.length > 50) {
      return isBangla ? 'নাম ৫০ অক্ষরের বেশি হতে পারবে না।' : 'Name must be 50 characters or less.';
    }
    return null;
  }

  static String? validateBdPhone(String? value, {bool isBangla = false}) {
    final phone = (value ?? '').trim().replaceAll(' ', '');
    if (phone.isEmpty) {
      return isBangla ? 'ফোন নম্বর দিন।' : 'Phone number is required.';
    }
    if (!_bdPhoneRegex.hasMatch(phone)) {
      return isBangla
          ? 'সঠিক বাংলাদেশি নম্বর দিন (যেমন 017XXXXXXXX)।'
          : 'Enter a valid Bangladesh phone number (e.g. 017XXXXXXXX).';
    }
    return null;
  }
}
