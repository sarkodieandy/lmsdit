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
    _waitForAuthAndNavigate();
  }

  void _waitForAuthAndNavigate() {
    int attempts = 0;
    const maxAttempts = 60; // 6 seconds max wait time for auto-login

    // Check auth state every 100ms until it's ready
    Timer.periodic(const Duration(milliseconds: 100), (timer) {
      attempts++;

      if (mounted) {
        final auth = context.read<AuthProvider>();

        // If auth is no longer loading, we can proceed
        if (!auth.isLoading) {
          timer.cancel();
          print(
              '🚀 [SplashScreen] Auth provider ready, proceeding to navigation...');
          _routeNext();
        } else if (attempts >= maxAttempts) {
          // Timeout reached, proceed anyway
          timer.cancel();
          print(
              '⚠️ [SplashScreen] Timeout reached, proceeding to navigation...');
          _routeNext();
        } else {
          // Show progress to user
          if (attempts % 10 == 0) { // Update every second
            print(
                '⏳ [SplashScreen] Still waiting for auth provider... attempt $attempts/$maxAttempts');
          }
        }
      } else {
        timer.cancel();
      }
    });
  }

  void _routeNext() {
    try {
      final auth = context.read<AuthProvider>();
      print('🚀 [SplashScreen] Routing to next screen...');
      print(
        '🚀 [SplashScreen] Auth state: isLoggedIn=${auth.isLoggedIn}, role=${auth.userRole}, error=${auth.error}',
      );

      // Check if there was an error during auto-login
      if (auth.error != null && auth.error!.isNotEmpty) {
        print('⚠️ [SplashScreen] Auth error detected: ${auth.error}');
        // If there's an error, go to login but show the error
        context.go('/login');
        return;
      }

      if (auth.isLoggedIn && auth.userRole != null) {
        if (auth.userRole == 'lecturer') {
          print('🚀 [SplashScreen] Auto-login successful! Navigating to lecturer dashboard');
          context.go('/lecturer-dashboard');
        } else if (auth.userRole == 'student') {
          print('🚀 [SplashScreen] Auto-login successful! Navigating to student dashboard');
          context.go('/student-dashboard');
        } else {
          print('⚠️ [SplashScreen] Unknown user role: ${auth.userRole}, going to login');
          context.go('/login');
        }
      } else {
        print('🚀 [SplashScreen] No valid session, navigating to login');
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
              Consumer<AuthProvider>(
                builder: (context, auth, child) {
                  String loadingText = 'Loading...';
                  Color loadingColor = Colors.white.withOpacity(0.6);
                  
                  if (auth.isLoading) {
                    if (auth.error != null && auth.error!.isNotEmpty) {
                      loadingText = 'Connection Error';
                      loadingColor = Colors.red.withOpacity(0.8);
                    } else {
                      loadingText = 'Restoring Session...';
                      loadingColor = Colors.orange.withOpacity(0.8);
                    }
                  } else if (auth.isLoggedIn) {
                    loadingText = 'Welcome back, ${auth.user?.name ?? 'User'}!';
                    loadingColor = Colors.green.withOpacity(0.8);
                  }
                  
                  return Text(
                    loadingText,
                    style: TextStyle(
                      color: loadingColor,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  );
                },
              ),
              // Display error message if there's one
              Consumer<AuthProvider>(
                builder: (context, auth, child) {
                  if (auth.error != null && auth.error!.isNotEmpty) {
                    return Container(
                      margin: const EdgeInsets.only(top: 16),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.red.withOpacity(0.3)),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.wifi_off,
                            color: Colors.red.withOpacity(0.8),
                            size: 24,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Connection Error',
                            style: TextStyle(
                              color: Colors.red.withOpacity(0.8),
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            auth.error!,
                            style: TextStyle(
                              color: Colors.red.withOpacity(0.7),
                              fontSize: 12,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          ElevatedButton.icon(
                            onPressed: () {
                              // Retry connection
                              auth.retrySessionRestoration();
                            },
                            icon: const Icon(Icons.refresh, size: 16),
                            label: const Text('Retry'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red.withOpacity(0.8),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                              minimumSize: const Size(80, 32),
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
