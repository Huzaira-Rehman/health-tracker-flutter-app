
import 'package:flutter/material.dart';
import '../repositories/auth_repository.dart';
import '../repositories/health_repository.dart';
import '../services/firebase_bootstrap.dart';
import 'main_navigation_screen.dart';
import 'otp_verification_screen.dart';
import 'welcome_screen.dart';
import '../utils/app_themes.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  static Color get background => AppColors.dynamicBackground(const Color(0xFFFFF4EF));
  static const Color primary = Color(0xFFFF6938);
  static Color get darkText => AppColors.dynamicText(const Color(0xFF263344));
  static Color get secondaryText => AppColors.dynamicMuted(const Color(0xFF687587));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final screenHeight = constraints.maxHeight;

            return SingleChildScrollView(
              child: SizedBox(
                height: screenHeight,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  child: Stack(
                    children: [
                      Positioned(
                        top: screenHeight * 0.24,
                        left: 0,
                        right: 0,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 110,
                              height: 110,
                              decoration: BoxDecoration(
                                color: AppColors.dynamicCard,
                                borderRadius: BorderRadius.circular(28),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(
                                      alpha: 0.04,
                                    ),
                                    blurRadius: 20,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.favorite_border_rounded,
                                size: 59,
                                color: darkText,
                              ),
                            ),
                            const SizedBox(height: 18),
                            Text(
                              'HEALTH',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Roboto',
                                fontSize: 37,
                                fontWeight: FontWeight.w400,
                                letterSpacing: 2.5,
                                color: darkText,
                                height: 1.2,
                              ),
                            ),
                            Text(
                              'TRACKER',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Roboto',
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 3.0,
                                color: secondaryText,
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Live well, in your own rhythm.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Roboto',
                                fontSize: 13,
                                fontWeight: FontWeight.w400,
                                height: 3,
                                color: secondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        top: screenHeight * 0.60,
                        left: 15,
                        right: 15,
                        child: SizedBox(
                          height: 45,
                          child: ElevatedButton(
                            onPressed: () {
                              final user = FirebaseBootstrap.isInitialized
                                  ? AuthRepository.instance.currentUser
                                  : null;
                              if (user != null) {
                                HealthRepository.instance.bindUser(user.uid);
                                if (!user.emailVerified) {
                                  Navigator.pushReplacement(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          OTPVerificationScreen(
                                        email: user.email ?? '',
                                        startCooldown: false,
                                        verificationEmailSent: false,
                                      ),
                                    ),
                                  );
                                  return;
                                }
                                Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const MainNavigationScreen(),
                                  ),
                                );
                              } else {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const WelcomeScreen(),
                                  ),
                                );
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primary,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: EdgeInsets.zero,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text(
                              'Begin your journey',
                              style: TextStyle(
                                fontFamily: 'Roboto',
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
