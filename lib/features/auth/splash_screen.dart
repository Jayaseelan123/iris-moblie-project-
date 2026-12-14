import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/bootstrap/app_bootstrap.dart';
import '../../app/router/app_router.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/api_service.dart';
import '../../shared/components/iris_brand_logo.dart';

/// Screen 1 — Official IRIS Brand Splash Screen
/// Displays the official IRIS Software Labs logo on an elegant deep emerald canvas.
/// Free of procedural building icons, random geometric shapes, or external artwork.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );

    _scaleAnimation = Tween<double>(begin: 0.92, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeIn),
    );

    _controller.forward();

    Future.wait([
      AppBootstrap.sessionRestoreFuture.timeout(
        const Duration(seconds: 4),
        onTimeout: () {},
      ),
      Future<void>.delayed(const Duration(milliseconds: 550)),
    ]).then((_) {
      if (!mounted) return;
      final api = ApiService();
      final hasSession = api.isAuthenticated &&
          api.currentUser != null &&
          (api.authToken != null || api.hasSupabaseSession);
      // Use GoRouter only — Navigator.pushReplacement under MaterialApp.router
      // can leave a blank page and hide the login form.
      context.go(hasSession ? AppRoutes.dashboard : AppRoutes.login);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0E382F),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: ScaleTransition(
                scale: _scaleAnimation,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Official IRIS Brand Logo
                      const IrisBrandLogo(
                        size: 72,
                        isDarkBackground: true,
                        showSubtitle: true,
                        isVertical: true,
                      ),

                      const SizedBox(height: 24),

                      // Official Tagline
                      const Text(
                        'Build  •  Manage  •  Track',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'IRIS AI — Construction Operating System',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          letterSpacing: 0.4,
                        ),
                      ),

                      const SizedBox(height: 36),

                      // Subtle Enterprise Progress Indicator
                      const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          valueColor: AlwaysStoppedAnimation<Color>(AppColors.amber),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
