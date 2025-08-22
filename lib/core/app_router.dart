import 'package:go_router/go_router.dart';
import 'package:myapp/providers/auth_provider.dart';
import 'package:myapp/screens/auth/login_screen.dart';
import 'package:myapp/screens/lecturer/dashboard_screen.dart';
import 'package:myapp/screens/student/dashboard_screen.dart';
import 'package:myapp/screens/auth/signup_screen.dart';
import 'package:myapp/models/user.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';



final GoRouter appRouter = GoRouter(
  routes: <RouteBase>[
    GoRoute(
      name: 'login',
      path: '/',
      builder: (BuildContext context, GoRouterState state) {
        return const LoginScreen();
      },
    ),
    GoRoute(
      name: 'student_dashboard',
      path: '/student_dashboard',
      builder: (BuildContext context, GoRouterState state) {
        return const StudentDashboardScreen();
      },
    ),
    GoRoute(
      name: 'lecturer_dashboard',
      path: '/lecturer_dashboard',
      builder: (BuildContext context, GoRouterState state) {
        return const LecturerDashboardScreen();
      },
    ),
    GoRoute(
      name: 'signup',
      path: '/signup',
      builder: (BuildContext context, GoRouterState state) {
        return const SignupScreen();
      },
    ),
  ],
  redirect: (BuildContext context, GoRouterState state) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final isAuthenticated = authProvider.currentUser != null;
    final isLoggingIn = state.matchedLocation == '/';

    if (!isAuthenticated && !isLoggingIn) return '/';
    if (isAuthenticated && isLoggingIn) {
      return authProvider.currentUser!.role == 'student' ? '/student_dashboard' : '/lecturer_dashboard';
    } else if (isAuthenticated && state.matchedLocation == '/signup') return '/'; // Redirect authenticated users from signup
    return null;
  },
);

