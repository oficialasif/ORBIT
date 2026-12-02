import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/rate_limiter_service.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../../../core/utils/password_validator.dart';
import '../../feed/screens/main_screen.dart';
import '../repositories/auth_repository.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isRegisterMode = false;
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  Duration _lockoutRemaining = Duration.zero;
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _emailController.addListener(() {
      if (_isRegisterMode) setState(() {});
    });
    _passwordController.addListener(() {
      if (_isRegisterMode) setState(() {});
    });
    _refreshLockoutStatus();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _refreshLockoutStatus() async {
    final limiter = ref.read(rateLimiterServiceProvider);
    final action = _isRegisterMode ? RateLimitAction.register : RateLimitAction.login;
    final id = _isRegisterMode
        ? 'global'
        : (_emailController.text.trim().isEmpty ? 'global' : _emailController.text.trim());
    final status = await limiter.getStatus(action, identifier: id);
    if (!mounted) return;
    _startLockoutCountdown(status.remainingLockout);
  }

  void _startLockoutCountdown(Duration duration) {
    _countdownTimer?.cancel();
    setState(() => _lockoutRemaining = duration);
    if (duration <= Duration.zero) return;

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _lockoutRemaining -= const Duration(seconds: 1);
        if (_lockoutRemaining <= Duration.zero) {
          _lockoutRemaining = Duration.zero;
          timer.cancel();
        }
      });
    });
  }

  void _showLoading(bool loading) {
    if (mounted) setState(() => _isLoading = loading);
  }

  Future<void> _submitEmailAuth() async {
    if (!_formKey.currentState!.validate()) return;

    _showLoading(true);
    final repo = ref.read(authRepositoryProvider);

    try {
      if (_isRegisterMode) {
        await repo.registerWithEmail(
          name: _nameController.text,
          email: _emailController.text,
          password: _passwordController.text,
        );
      } else {
        await repo.signInWithEmail(
          email: _emailController.text,
          password: _passwordController.text,
        );
      }

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const MainScreen()),
        );
      }
    } catch (e) {
      await _refreshLockoutStatus();
      if (mounted) {
        AppErrorHandler.showError(context, e);
      }
    } finally {
      _showLoading(false);
    }
  }

  Future<void> _loginWithGoogle() async {
    _showLoading(true);
    try {
      final cred = await ref.read(authRepositoryProvider).signInWithGoogle();
      if (cred != null && mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const MainScreen()),
        );
      }
    } catch (e) {
      if (mounted) {
        AppErrorHandler.showError(context, e);
      }
    } finally {
      _showLoading(false);
    }
  }

  Future<void> _showForgotPasswordDialog() async {
    final isBn = Localizations.localeOf(context).languageCode == 'bn';
    final resetEmailCtrl = TextEditingController(text: _emailController.text.trim());
    final resetFormKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(isBn ? 'পাসওয়ার্ড রিসেট' : 'Reset Password'),
        content: Form(
          key: resetFormKey,
          child: TextFormField(
            controller: resetEmailCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(
              labelText: isBn ? 'ইমেইল ঠিকানা' : 'Email Address',
              prefixIcon: const Icon(Icons.email_outlined),
            ),
            validator: (val) => AuthInputValidator.validateEmail(val, isBangla: isBn),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(isBn ? 'বাতিল' : 'Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (!resetFormKey.currentState!.validate()) return;
              try {
                await ref
                    .read(authRepositoryProvider)
                    .sendPasswordResetEmail(resetEmailCtrl.text);
                if (dialogContext.mounted) Navigator.pop(dialogContext);
                if (mounted) {
                  AppErrorHandler.showSuccess(
                    context,
                    isBn
                        ? 'পাসওয়ার্ড রিসেট লিংক আপনার ইমেইলে পাঠানো হয়েছে।'
                        : 'Password reset link sent to your email.',
                  );
                }
              } catch (e) {
                if (mounted) AppErrorHandler.showError(context, e);
              }
            },
            child: Text(isBn ? 'পাঠান' : 'Send Link'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isBn = Localizations.localeOf(context).languageCode == 'bn';
    final pwdCheck = AuthInputValidator.checkPassword(
      _passwordController.text,
      email: _emailController.text,
    );

    return Scaffold(
      backgroundColor: AppColors.primary,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Column(
            children: [
              const SizedBox(height: 24),

              // Logo and Title Area
              Center(
                child: Column(
                  children: [
                    Container(
                      width: 84,
                      height: 84,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: const Icon(
                        Icons.share_location_rounded,
                        color: AppColors.primary,
                        size: 50,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Orbit',
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.authTitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 15,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // Main Card
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Mode Switcher (Login / Sign Up)
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _ModeTab(
                                label: l10n.login,
                                selected: !_isRegisterMode,
                                onTap: () {
                                  if (_isRegisterMode) {
                                    setState(() => _isRegisterMode = false);
                                    _refreshLockoutStatus();
                                  }
                                },
                              ),
                            ),
                            Expanded(
                              child: _ModeTab(
                                label: l10n.signUp,
                                selected: _isRegisterMode,
                                onTap: () {
                                  if (!_isRegisterMode) {
                                    setState(() => _isRegisterMode = true);
                                    _refreshLockoutStatus();
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      Text(
                        _isRegisterMode ? l10n.createAccount : l10n.welcomeAuth,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _isRegisterMode
                            ? (isBn ? 'নিরাপদ পাসওয়ার্ড দিয়ে অ্যাকাউন্ট খুলুন' : 'Create a secure Orbit account')
                            : l10n.loginToAccount,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),

                      if (_lockoutRemaining > Duration.zero) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.red.shade200),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.lock_clock, color: Colors.red.shade700, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  isBn
                                      ? 'অনেকবার ভুল চেষ্টা হয়েছে। ${_formatDuration(_lockoutRemaining)} পর আবার চেষ্টা করুন।'
                                      : 'Too many attempts. Try again in ${_formatDuration(_lockoutRemaining)}.',
                                  style: TextStyle(color: Colors.red.shade800, fontSize: 12, fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 20),

                      if (_isRegisterMode) ...[
                        TextFormField(
                          controller: _nameController,
                          textInputAction: TextInputAction.next,
                          maxLength: 50,
                          decoration: InputDecoration(
                            labelText: isBn ? 'পূর্ণ নাম' : 'Full Name',
                            prefixIcon: const Icon(Icons.person_outline),
                            counterText: '',
                          ),
                          validator: (val) =>
                              AuthInputValidator.validateDisplayName(val, isBangla: isBn),
                        ),
                        const SizedBox(height: 14),
                      ],

                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText: isBn ? 'ইমেইল' : 'Email',
                          prefixIcon: const Icon(Icons.email_outlined),
                        ),
                        validator: (val) =>
                            AuthInputValidator.validateEmail(val, isBangla: isBn),
                      ),
                      const SizedBox(height: 14),

                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        maxLength: AuthInputValidator.maxPasswordLength,
                        textInputAction:
                            _isRegisterMode ? TextInputAction.next : TextInputAction.done,
                        onFieldSubmitted: (_) {
                          if (!_isRegisterMode && !_isLoading) _submitEmailAuth();
                        },
                        decoration: InputDecoration(
                          labelText: isBn ? 'পাসওয়ার্ড' : 'Password',
                          prefixIcon: const Icon(Icons.lock_outline),
                          counterText: '',
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword ? Icons.visibility_off : Icons.visibility,
                            ),
                            onPressed: () =>
                                setState(() => _obscurePassword = !_obscurePassword),
                          ),
                        ),
                        validator: (val) => _isRegisterMode
                            ? AuthInputValidator.validatePassword(
                                val,
                                email: _emailController.text,
                                isBangla: isBn,
                              )
                            : AuthInputValidator.validateLoginPassword(val, isBangla: isBn),
                      ),

                      if (!_isRegisterMode)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _isLoading ? null : _showForgotPasswordDialog,
                            child: Text(
                              isBn ? 'পাসওয়ার্ড ভুলে গেছেন?' : 'Forgot Password?',
                              style: const TextStyle(color: AppColors.primary, fontSize: 12),
                            ),
                          ),
                        ),

                      if (_isRegisterMode) ...[
                        const SizedBox(height: 10),
                        _PasswordStrengthPanel(check: pwdCheck, isBangla: isBn),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _confirmPasswordController,
                          obscureText: _obscureConfirmPassword,
                          maxLength: AuthInputValidator.maxPasswordLength,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) {
                            if (!_isLoading) _submitEmailAuth();
                          },
                          decoration: InputDecoration(
                            labelText: isBn ? 'পাসওয়ার্ড নিশ্চিত করুন' : 'Confirm Password',
                            prefixIcon: const Icon(Icons.lock_reset_outlined),
                            counterText: '',
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscureConfirmPassword
                                    ? Icons.visibility_off
                                    : Icons.visibility,
                              ),
                              onPressed: () => setState(
                                () => _obscureConfirmPassword = !_obscureConfirmPassword,
                              ),
                            ),
                          ),
                          validator: (val) {
                            if ((val ?? '').isEmpty) {
                              return isBn
                                  ? 'পাসওয়ার্ড পুনরায় লিখুন।'
                                  : 'Please confirm your password.';
                            }
                            if (val != _passwordController.text) {
                              return isBn
                                  ? 'দুটি পাসওয়ার্ড মিলছে না।'
                                  : 'Passwords do not match.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 18),
                      ],

                      // Submit Email/Password Button
                      SizedBox(
                        height: 52,
                        child: ElevatedButton(
                          onPressed:
                              (_isLoading || _lockoutRemaining > Duration.zero)
                                  ? null
                                  : _submitEmailAuth,
                          child: _isLoading
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  _isRegisterMode ? l10n.createAccount : l10n.login,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),

                      const SizedBox(height: 18),
                      Row(
                        children: [
                          const Expanded(child: Divider()),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              l10n.or,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const Expanded(child: Divider()),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // Google Login Button
                      SizedBox(
                        height: 52,
                        child: OutlinedButton(
                          onPressed: _isLoading ? null : _loginWithGoogle,
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppColors.border),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            backgroundColor: Colors.white,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.g_mobiledata_rounded,
                                size: 32,
                                color: Colors.blue,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _isRegisterMode ? l10n.signUpGoogle : l10n.loginGoogle,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 28),

              // Trust Badges
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _TrustBadge(icon: Icons.security, text: l10n.secure),
                  const SizedBox(width: 16),
                  _TrustBadge(icon: Icons.people_outline, text: l10n.trusted),
                ],
              ),

              const SizedBox(height: 20),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Text(
                  l10n.termsPrivacy,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    decoration: TextDecoration.underline,
                    decorationColor: Colors.white70,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDuration(Duration d) {
    final mins = d.inMinutes;
    final secs = d.inSeconds % 60;
    if (mins > 0) {
      return '${mins}m ${secs.toString().padLeft(2, '0')}s';
    }
    return '${secs}s';
  }
}

class _ModeTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ModeTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
            color: selected ? AppColors.primary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _PasswordStrengthPanel extends StatelessWidget {
  final PasswordCheckResult check;
  final bool isBangla;

  const _PasswordStrengthPanel({
    required this.check,
    required this.isBangla,
  });

  @override
  Widget build(BuildContext context) {
    final score = check.strengthScore;
    final barColor = score < 0.5
        ? Colors.red
        : (score < 0.85 ? Colors.orange : AppColors.primary);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: score,
              minHeight: 5,
              backgroundColor: Colors.grey.shade200,
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              _RuleChip(
                passed: check.hasMinLength && check.hasMaxLength,
                label: isBangla ? '৮–৬৪ অক্ষর' : '8–64 chars',
              ),
              _RuleChip(
                passed: check.hasUppercase,
                label: isBangla ? 'বড় হাতের (A-Z)' : 'Uppercase (A-Z)',
              ),
              _RuleChip(
                passed: check.hasLowercase,
                label: isBangla ? 'ছোট হাতের (a-z)' : 'Lowercase (a-z)',
              ),
              _RuleChip(
                passed: check.hasDigit,
                label: isBangla ? 'সংখ্যা (0-9)' : 'Number (0-9)',
              ),
              _RuleChip(
                passed: check.hasSpecialChar,
                label: isBangla ? 'বিশেষ চিহ্ন (@#\$!)' : 'Special (@#\$!)',
              ),
              _RuleChip(
                passed: check.hasNoSpaces,
                label: isBangla ? 'স্পেস ছাড়া' : 'No spaces',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RuleChip extends StatelessWidget {
  final bool passed;
  final String label;

  const _RuleChip({required this.passed, required this.label});

  @override
  Widget build(BuildContext context) {
    final color = passed ? AppColors.primary : Colors.grey;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          passed ? Icons.check_circle : Icons.radio_button_unchecked,
          size: 14,
          color: color,
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: color,
            fontWeight: passed ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ],
    );
  }
}

class _TrustBadge extends StatelessWidget {
  final IconData icon;
  final String text;

  const _TrustBadge({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 18),
          const SizedBox(width: 8),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
