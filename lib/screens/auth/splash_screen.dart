// lib/screens/auth/splash_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeIn;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _fadeIn = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    _controller.forward();

    // Wait for auth provider to be ready, then navigate
    Timer(const Duration(seconds: 3), _routeNext);
  }

  void _routeNext() {
    try {
      final auth = context.read<AuthProvider>();
      print('🚀 [SplashScreen] Routing to next screen...');
      print(
        '🚀 [SplashScreen] Auth state: isLoggedIn=${auth.isLoggedIn}, role=${auth.userRole}',
      );

      if (auth.isLoggedIn) {
        if (auth.userRole == 'lecturer') {
          print('🚀 [SplashScreen] Navigating to lecturer dashboard');
          context.go('/lecturer-dashboard');
        } else {
          print('🚀 [SplashScreen] Navigating to student dashboard');
          context.go('/student-dashboard');
        }
      } else {
        print('🚀 [SplashScreen] Navigating to login');
        context.go('/login');
      }
    } catch (e) {
      print('❌ [SplashScreen] Navigation error: $e');
      // Fallback to login if there's an error
      context.go('/login');
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0E1621),
      body: Center(
        child: FadeTransition(
          opacity: _fadeIn,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Ghana Armed Forces emblem — using a public wiki image URL.
              // Replace with a local asset if preferred.
              ClipRRect(
                borderRadius: BorderRadius.circular(80),
                child: Image.network(
                  'https://upload.wikimedia.org/wikipedia/commons/7/7b/Coat_of_arms_of_the_Ghana_Armed_Forces.png',
                  width: 120,
                  height: 120,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    width: 120,
                    height: 120,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFF19232F),
                      borderRadius: BorderRadius.circular(80),
                    ),
                    child: const Icon(
                      Icons.shield,
                      color: Colors.orange,
                      size: 48,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'DIT Training Center',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Powered by Sarkodie',
                style: TextStyle(color: Colors.white.withOpacity(0.7)),
              ),
              const SizedBox(height: 24),
              // Subtle loading bar to indicate progress
              SizedBox(
                width: 160,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: const LinearProgressIndicator(
                    minHeight: 6,
                    backgroundColor: Color(0xFF25303F),
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.orange),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Add loading text
              Text(
                'Loading...',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.6),
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
