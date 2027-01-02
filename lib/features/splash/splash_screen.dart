
import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../language/language_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _navigateToLanguage();
  }

  void _navigateToLanguage() {
    Timer(const Duration(seconds: 3), () {
      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const LanguageScreen(),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: colors.surface,
      body: SafeArea(
        child: Stack(
          children: [
            // Top decorative circle
            Positioned(
              top: -100,
              right: -100,
              child: Container(
                height: 260,
                width: 260,
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(
                    alpha: isDark ? 0.08 : 0.10,
                  ),
                  shape: BoxShape.circle,
                ),
              ),
            ),

            // Bottom decorative circle
            Positioned(
              bottom: -120,
              left: -100,
              child: Container(
                height: 280,
                width: 280,
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(
                    alpha: isDark ? 0.07 : 0.10,
                  ),
                  shape: BoxShape.circle,
                ),
              ),
            ),

            // App logo and name
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    height: 116,
                    width: 116,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(34),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.22),
                          blurRadius: 30,
                          offset: const Offset(0, 14),
                        ),
                      ],
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        const Icon(
                          Icons.description_rounded,
                          color: Colors.white,
                          size: 66,
                        ),
                        Positioned(
                          right: 19,
                          bottom: 25,
                          child: Container(
                            height: 27,
                            width: 27,
                            decoration: BoxDecoration(
                              color: AppColors.accent,
                              borderRadius: BorderRadius.circular(9),
                              border: Border.all(
                                color: AppColors.primary,
                                width: 2,
                              ),
                            ),
                            child: const Icon(
                              Icons.check_rounded,
                              size: 19,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 30),

                  Text(
                    'DocuFlow',
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1,
                      color: colors.onSurface,
                    ),
                  ),

                  const SizedBox(height: 10),

                  Text(
                    AppConstants.appTagline,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      letterSpacing: 0.2,
                      color: colors.onSurfaceVariant,
                    ),
                  ),

                  const SizedBox(height: 55),

                  SizedBox(
                    width: 125,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        minHeight: 4,
                        backgroundColor: colors.outline.withValues(
                          alpha: 0.25,
                        ),
                        color: colors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Bottom tagline
            Positioned(
              bottom: 22,
              left: 0,
              right: 0,
              child: Text(
                'YOUR DOCUMENTS, SIMPLIFIED.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2,
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
