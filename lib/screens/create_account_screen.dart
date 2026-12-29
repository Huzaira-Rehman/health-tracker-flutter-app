import 'package:flutter/material.dart';
import '../repositories/auth_repository.dart';
import '../utils/error_messages.dart';
import '../utils/validators.dart';
import '../widgets/email_typo_banner.dart';
import 'login_screen.dart';
import 'otp_verification_screen.dart';
import '../utils/app_themes.dart';

class CreateAccountScreen extends StatefulWidget {
  const CreateAccountScreen({super.key});

  @override
  State<CreateAccountScreen> createState() =>
      _CreateAccountScreenState();
}

class _CreateAccountScreenState extends State<CreateAccountScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _isLoading = false;
  EmailTypoSuggestion? _emailTypo;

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
    _emailController.removeListener(_onEmailChanged);
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _createAccount() async {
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

    if (Validators.email(email) != null) return;

    setState(() => _isLoading = true);

    try {
      final result = await AuthRepository.instance.register(
        fullName: _nameController.text.trim(),
        email: email,
        password: _passwordController.text,
      );
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => OTPVerificationScreen(
            email: result.user.email ?? email,
            startCooldown: result.verificationEmailSent,
            verificationEmailSent: result.verificationEmailSent,
            verificationEmailError: result.verificationEmailError,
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
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }


  void _goToLogin() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const LoginScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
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
                // Branding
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
                        Icons.favorite_border,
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

                // Heading
                Text(
                  'Create your account',
                  style: TextStyle(
                    fontSize: 29,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.8,
                    color: dark,
                  ),
                ),

                const SizedBox(height: 10),

                Text(
                  'Begin a gentler, clearer way to understand your wellbeing.',
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: muted,
                  ),
                ),

                const SizedBox(height: 24),

                // Full name
                _buildLabel('FULL NAME'),
                const SizedBox(height: 8),
                _buildInput(
                  controller: _nameController,
                  hint: 'Your full name',
                  icon: Icons.person_outline,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter your full name';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 18),

                // Email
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

                // Password
                _buildLabel('PASSWORD'),
                const SizedBox(height: 8),
                _buildInput(
                  controller: _passwordController,
                  hint: 'Create a password',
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
                      return 'Please enter a password';
                    }

                    if (value.length < 8) {
                      return 'Password must be at least 8 characters';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 24),

                // Create account button
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _createAccount,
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
                            'Create account',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),

                const SizedBox(height: 24),

                // Login navigation
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Already have an account? ',
                      style: TextStyle(
                        color: muted,
                        fontSize: 13,
                      ),
                    ),
                    GestureDetector(
                      onTap: _goToLogin,
                      child: const Text(
                        'Log in',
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

                // Privacy message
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
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: Colors.red),
        ),
      ),
    );
  }
}
