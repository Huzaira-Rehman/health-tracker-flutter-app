
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../repositories/auth_repository.dart';
import '../services/email_otp_service.dart';
import '../utils/error_messages.dart';
import 'login_screen.dart';
import 'personal_health_setup_screen.dart';
import '../utils/app_themes.dart';

class OTPVerificationScreen extends StatefulWidget {
  final String email;
  final bool startCooldown;
  final bool verificationEmailSent;
  final String? verificationEmailError;

  const OTPVerificationScreen({
    super.key,
    required this.email,
    this.startCooldown = true,
    this.verificationEmailSent = true,
    this.verificationEmailError,
  });

  @override
  State<OTPVerificationScreen> createState() =>
      _OTPVerificationScreenState();
}

class _OTPVerificationScreenState
    extends State<OTPVerificationScreen> {
  static const Color orange = Color(0xFFFF6536);
  static Color get dark => AppColors.dynamicText(const Color(0xFF182235));
  static Color get muted => AppColors.dynamicMuted(const Color(0xFF65718A));
  static Color get border => AppColors.dynamicDivider(const Color(0xFFE4E8EE));

  final List<TextEditingController> _controllers =
  List.generate(6, (_) => TextEditingController());

  final List<FocusNode> _focusNodes =
  List.generate(6, (_) => FocusNode());

  Timer? _timer;
  int _remainingSeconds = 60;
  bool _isVerifying = false;
  bool _isResending = false;
  late bool _emailSentAccepted;
  String? _lastSendError;
  bool get _otpBackendReady => EmailOtpService.isConfigured;

  String get _enteredCode =>
      _controllers.map((controller) => controller.text.trim()).join();

  @override
  void initState() {
    super.initState();
    _emailSentAccepted = widget.verificationEmailSent;
    _lastSendError = widget.verificationEmailError;
    if (widget.startCooldown && _emailSentAccepted) {
      _startTimer();
    } else {
      _remainingSeconds = 0;
    }
  }

  void _startTimer([int seconds = 60]) {
    _timer?.cancel();

    setState(() {
      _remainingSeconds = seconds;
    });

    _timer = Timer.periodic(
      const Duration(seconds: 1),
          (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }

        if (_remainingSeconds > 0) {
          setState(() {
            _remainingSeconds--;
          });
        } else {
          timer.cancel();
        }
      },
    );
  }

  void _onCodeChanged(String value, int index) {
    final digits = value.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 1) {
      for (var i = 0; i < 6; i++) {
        _controllers[i].text = i < digits.length ? digits[i] : '';
      }
      final nextIndex = digits.length >= 6 ? 5 : digits.length;
      _focusNodes[nextIndex].requestFocus();
      setState(() {});
      return;
    }

    if (value.isNotEmpty) {
      if (index < 5) {
        _focusNodes[index + 1].requestFocus();
      } else {
        _focusNodes[index].unfocus();
      }
    } else if (index > 0) {
      _focusNodes[index - 1].requestFocus();
    }

    setState(() {});
  }

  Future<void> _verifyCode() async {
    if (_isVerifying) return;

    if (_otpBackendReady) {
      final code = _enteredCode;
      if (code.length != 6) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Please enter all 6 digits of your verification code.'),
            backgroundColor: Colors.red.shade700,
          ),
        );
        return;
      }

      setState(() => _isVerifying = true);
      try {
        final verified = await AuthRepository.instance.verifyEmailOtp(code);
        if (!mounted) return;
        if (verified) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => const PersonalHealthSetupScreen(),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Verification could not be completed. Please try again.'),
              backgroundColor: Colors.red.shade700,
            ),
          );
        }
      } on EmailOtpException catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.message),
            backgroundColor: Colors.red.shade700,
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
          setState(() => _isVerifying = false);
        }
      }
      return;
    }

    setState(() {
      _isVerifying = true;
    });

    try {
      final verified = await AuthRepository.instance.checkEmailVerified();
      if (!mounted) return;

      if (verified) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => const PersonalHealthSetupScreen(),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Email verification is still pending. Open the verification link sent to your inbox, then tap "I verified my email" again.',
            ),
          ),
        );
      }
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
        setState(() {
          _isVerifying = false;
        });
      }
    }
  }

  Future<void> _resendCode() async {
    if (_remainingSeconds > 0 || _isResending) return;

    setState(() => _isResending = true);
    try {
      if (_otpBackendReady) {
        final result = await AuthRepository.instance.sendEmailOtp();
        if (!mounted) return;
        if (result.alreadyVerified) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => const PersonalHealthSetupScreen(),
            ),
          );
          return;
        }
        setState(() {
          _emailSentAccepted = result.sent;
          _lastSendError = result.sent ? null : result.message;
        });
        _startTimer(result.cooldownSeconds);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result.message)),
        );
      } else {
        await AuthRepository.instance.sendEmailVerification();
        if (!mounted) return;
        setState(() {
          _emailSentAccepted = true;
          _lastSendError = null;
        });
        _startTimer(60);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Verification request accepted for ${widget.email}. This does not guarantee mailbox delivery—please check your inbox and spam folder.',
            ),
          ),
        );
      }
    } on EmailOtpException catch (error) {
      if (!mounted) return;
      setState(() => _lastSendError = error.message);
      if (error.retryAfterSeconds != null && error.retryAfterSeconds! > 0) {
        _startTimer(error.retryAfterSeconds!);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      final friendly = ErrorMessages.fromAuth(error);
      setState(() => _lastSendError = friendly);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(friendly),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } finally {
      if (mounted) setState(() => _isResending = false);
    }
  }

  Future<void> _useDifferentEmail() async {
    try {
      await AuthRepository.instance.logout();
    } catch (_) {}
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  void dispose() {
    _timer?.cancel();

    for (final controller in _controllers) {
      controller.dispose();
    }

    for (final node in _focusNodes) {
      node.dispose();
    }

    super.dispose();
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.dynamicCard,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: border),
                ),
                child: IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: dark,
                    size: 18,
                  ),
                ),
              ),
              const SizedBox(height: 30),
              Center(
                child: Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: AppColors.dynamicPeach(const Color(0xFFFFF0E9)),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(
                    Icons.mail_outline_rounded,
                    color: dark,
                    size: 30,
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'Verify your email',
                style: TextStyle(
                  fontSize: 29,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.8,
                  color: dark,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.dynamicPeach(const Color(0xFFFFF0E9)),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFFFD8C4)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.hourglass_top_rounded, color: orange, size: 14),
                    SizedBox(width: 5),
                    Text(
                      'Verification pending',
                      style: TextStyle(
                        color: orange,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                _otpBackendReady
                    ? (_emailSentAccepted
                        ? 'Enter the 6-digit verification code requested for ${widget.email}. Codes expire in 5 minutes and can only be used once.'
                        : 'Verification is pending for ${widget.email}. Tap below to request a 6-digit verification code.')
                    : (_emailSentAccepted
                        ? 'Firebase accepted a request to send a verification link to ${widget.email}. Open the link in your inbox, then tap "I verified my email" to continue.'
                        : 'Verification is pending for ${widget.email}. Tap below to send a Firebase verification link to this address.'),
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: muted,
                ),
              ),
              if (_lastSendError != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Text(
                    _lastSendError!,
                    style: TextStyle(
                      color: Colors.red.shade800,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Text(
                'Note: a successful send request does not guarantee that the mailbox exists or that the email was delivered. Check your spam folder if it does not arrive.',
                style: TextStyle(
                  fontSize: 11,
                  height: 1.4,
                  color: muted,
                ),
              ),
              const SizedBox(height: 24),
              if (_otpBackendReady)
                Row(
                  children: List.generate(6, (index) {
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: index == 5 ? 0 : 6,
                        ),
                        child: SizedBox(
                          height: 54,
                          child: TextField(
                            controller: _controllers[index],
                            focusNode: _focusNodes[index],
                            autofocus: index == 0,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            textAlign: TextAlign.center,
                            maxLength: 6,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w600,
                              color: dark,
                            ),
                            decoration: InputDecoration(
                              counterText: '',
                              filled: true,
                              fillColor: AppColors.dynamicCard,
                              contentPadding: EdgeInsets.zero,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(13),
                                borderSide: BorderSide(
                                  color: border,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(13),
                                borderSide: BorderSide(
                                  color: _controllers[index].text.isNotEmpty
                                      ? orange
                                      : border,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(13),
                                borderSide: const BorderSide(
                                  color: orange,
                                  width: 1.5,
                                ),
                              ),
                            ),
                            onChanged: (value) {
                              _onCodeChanged(value, index);
                            },
                          ),
                        ),
                      ),
                    );
                  }),
                )
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.dynamicCard,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: border),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.info_outline_rounded, color: orange, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'This account stays unverified until you open the verification link sent to ${widget.email}.',
                          style: TextStyle(
                            color: dark,
                            fontSize: 12.5,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _isVerifying ? null : _verifyCode,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: orange,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: orange.withValues(
                      alpha: 0.6,
                    ),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: _isVerifying
                      ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                      : Text(
                    _otpBackendReady ? 'Verify code' : 'I verified my email',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Center(
                child: TextButton(
                  onPressed: _remainingSeconds == 0 && !_isResending
                      ? _resendCode
                      : null,
                  child: Text.rich(
                    TextSpan(
                      text: _remainingSeconds == 0
                          ? (_otpBackendReady
                              ? (_emailSentAccepted
                                  ? 'Resend 6-digit code'
                                  : 'Send 6-digit code')
                              : (_emailSentAccepted
                                  ? 'Resend verification email'
                                  : 'Send verification email'))
                          : (_otpBackendReady
                              ? 'Resend code in '
                              : 'Resend email in '),
                      style: TextStyle(
                        color: _remainingSeconds == 0
                            ? orange
                            : muted,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                      children: _remainingSeconds > 0
                          ? [
                        TextSpan(
                          text:
                          '0:${_remainingSeconds.toString().padLeft(2, '0')}',
                          style: TextStyle(
                            color: muted,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ]
                          : [],
                    ),
                  ),
                ),
              ),
              Center(
                child: TextButton(
                  onPressed: _useDifferentEmail,
                  child: Text(
                    'Wrong email? Sign out',
                    style: TextStyle(
                      color: muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
