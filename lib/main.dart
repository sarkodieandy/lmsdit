import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import 'package:myapp/core/app_router.dart'; // Adjust the import path if necessary
import 'package:myapp/core/theme.dart'; // Adjust the import path if necessary
import 'package:myapp/providers/auth_provider.dart'; // Adjust the import path if necessary
import 'package:myapp/providers/assignment_provider.dart'; // Adjust the import path if necessary
import 'package:myapp/providers/chat_provider.dart'; // Adjust the import path if necessary


void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => AssignmentProvider()),
        ChangeNotifierProvider(create: (_) => ChatProvider()),
      ],
      child: MaterialApp.router(
        routerConfig: appRouter,
        title: 'LMS App',
        theme: AppTheme.lightTheme,
        // You can add darkTheme and themeMode here later
        // darkTheme: AppTheme.darkTheme,
        // themeMode: ThemeMode.system,
      ),
    );
  }
}
