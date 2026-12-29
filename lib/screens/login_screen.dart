
import 'dart:async';

import 'package:flutter/material.dart';
import '../repositories/auth_repository.dart';
import '../utils/error_messages.dart';
import '../utils/validators.dart';
import '../widgets/email_typo_banner.dart';
import 'create_account_screen.dart';
import 'main_navigation_screen.dart';
import 'otp_verification_screen.dart';
import '../utils/app_themes.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _isLoading = false;
  EmailTypoSuggestion? _emailTypo;
  Timer? _resetTimer;
  int _resetCooldownSeconds = 0;

  static const Color orange = Color(0xFFFF6536);
  static Color get dark => AppColors.dynamicText(const Color(0xFF182235));
  static Color get muted => AppColors.dynamicMuted(const Color(0xFF65718A));
  static Color get border => AppColors.dynamicDivider(const Color(0xFFE4E8EE));

  @override
  void initState() {
    super.initState();
    _emailController.addListener(_onEmailChanged);
  }

  void _onEmailChanged() {
    final nextTypo = Validators.detectEmailDomainTypo(_emailController.text);
    if (nextTypo?.suggestedEmail != _emailTypo?.suggestedEmail ||
        nextTypo?.originalDomain != _emailTypo?.originalDomain) {
      setState(() => _emailTypo = nextTypo);
    }
  }

  @override
  void dispose() {
    _resetTimer?.cancel();
    _emailController.removeListener(_onEmailChanged);
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _startResetCooldown([int seconds = 60]) {
    _resetTimer?.cancel();
    setState(() => _resetCooldownSeconds = seconds);
    _resetTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resetCooldownSeconds > 0) {
        setState(() => _resetCooldownSeconds--);
      } else {
        timer.cancel();
      }
    });
  }

  Future<void> _login() async {
    if (_isLoading || !_formKey.currentState!.validate()) return;

    var email = _emailController.text.trim();
    final typo = Validators.detectEmailDomainTypo(email);
    if (typo != null) {
      final chosen = await confirmEmailTypoDialog(
        context,
        typedEmail: email,
        suggestion: typo,
      );
      if (chosen == null || !mounted) return;
      if (chosen != email) {
        _emailController.text = chosen;
        _emailController.selection = TextSelection.collapsed(
          offset: chosen.length,
        );
        email = chosen;
      }
    }

    final emailError = Validators.email(email);
    if (emailError != null) return;

    setState(() => _isLoading = true);

    try {
      final user = await AuthRepository.instance.login(
        email: email,
        password: _passwordController.text,
      );
      if (!mounted) return;
      if (!user.emailVerified) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => OTPVerificationScreen(
              email: user.email ?? email,
              startCooldown: false,
              verificationEmailSent: false,
            ),
          ),
        );
        return;
      }
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => const MainNavigationScreen(),
        ),
        (route) => false,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ErrorMessages.fromAuth(error)),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _goToCreateAccount() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const CreateAccountScreen(),
      ),
    );
  }

  Future<void> _forgotPassword() async {
    if (_resetCooldownSeconds > 0) return;
    var email = _emailController.text.trim();
    final syntaxError = Validators.email(email);
    if (syntaxError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            email.isEmpty
                ? 'Enter your valid email above to reset your password.'
                : syntaxError,
          ),
          backgroundColor: Colors.red.shade700,
        ),
      );
      return;
    }

    final typo = Validators.detectEmailDomainTypo(email);
    if (typo != null) {
      final chosen = await confirmEmailTypoDialog(
        context,
        typedEmail: email,
        suggestion: typo,
      );
      if (chosen == null || !mounted) return;
      if (chosen != email) {
        _emailController.text = chosen;
        _emailController.selection = TextSelection.collapsed(
          offset: chosen.length,
        );
        email = chosen;
      }
    }

    try {
      await AuthRepository.instance.sendPasswordReset(email);
      if (!mounted) return;
      _startResetCooldown(60);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Password reset request accepted for $email. Note: this does not guarantee the mailbox exists or that the message was delivered. Check your inbox and spam folder.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ErrorMessages.fromAuth(error)),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.dynamicBackground(const Color(0xFFF5F7FA)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 20,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: orange,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.favorite_border_rounded,
                        color: dark,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'HEALTH TRACKER',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 2.2,
                        color: dark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 44),
                Text(
                  'Welcome back',
                  style: TextStyle(
                    fontSize: 29,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.8,
                    color: dark,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Your daily wellness story is waiting for you.',
                  style: TextStyle(
                    fontSize: 13,
                    color: muted,
                  ),
                ),
                const SizedBox(height: 24),
                _buildLabel('EMAIL ADDRESS'),
                const SizedBox(height: 8),
                _buildInput(
                  controller: _emailController,
                  hint: 'you@example.com',
                  icon: Icons.mail_outline,
                  keyboardType: TextInputType.emailAddress,
                  validator: Validators.email,
                ),
                if (_emailTypo != null)
                  EmailTypoBanner(
                    suggestion: _emailTypo!,
                    onUseSuggestion: () {
                      final suggested = _emailTypo!.suggestedEmail;
                      _emailController.text = suggested;
                      _emailController.selection = TextSelection.collapsed(
                        offset: suggested.length,
                      );
                    },
                  ),
                const SizedBox(height: 18),
                _buildLabel('PASSWORD'),
                const SizedBox(height: 8),
                _buildInput(
                  controller: _passwordController,
                  hint: 'Enter your password',
                  icon: Icons.lock_outline,
                  obscureText: _obscurePassword,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: muted,
                      size: 19,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your password';
                    }

                    return null;
                  },
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _resetCooldownSeconds == 0
                        ? _forgotPassword
                        : null,
                    style: TextButton.styleFrom(
                      foregroundColor: orange,
                      padding: const EdgeInsets.symmetric(
                        vertical: 8,
                        horizontal: 4,
                      ),
                    ),
                    child: Text(
                      _resetCooldownSeconds == 0
                          ? 'Forgot password?'
                          : 'Forgot password? (${_resetCooldownSeconds}s)',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _login,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: orange,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: orange.withValues(alpha: 0.6),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Text(
                            'Log in',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'New to Health Tracker? ',
                      style: TextStyle(
                        color: muted,
                        fontSize: 13,
                      ),
                    ),
                    GestureDetector(
                      onTap: _goToCreateAccount,
                      child: const Text(
                        'Create account',
                        style: TextStyle(
                          color: orange,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.lock_outline,
                      size: 14,
                      color: muted,
                    ),
                    SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Your health data stays private and secure.',
                        style: TextStyle(
                          color: muted,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String label) {
    return Text(
      label,
      style: TextStyle(
        color: muted,
        fontSize: 10,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.8,
      ),
    );
  }

  Widget _buildInput({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    bool obscureText = false,
    Widget? suffixIcon,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      obscureText: obscureText,
      style: TextStyle(
        fontSize: 13,
        color: dark,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(
          color: muted,
          fontSize: 13,
        ),
        prefixIcon: Icon(
          icon,
          size: 20,
          color: dark,
        ),
        suffixIcon: suffixIcon ??
            Icon(
              Icons.chevron_right,
              size: 20,
              color: muted,
            ),
        filled: true,
        fillColor: AppColors.dynamicCard,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 18,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(
            color: orange,
            width: 1.5,
          ),
        ),
      ),
    );
  }
}
