import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:myapp/providers/auth_provider.dart';
import 'package:myapp/providers/assignment_provider.dart';
import 'package:myapp/providers/chat_provider.dart';
import 'package:myapp/providers/FileProvider.dart';
import 'package:myapp/providers/grade_provider.dart';
import 'package:myapp/providers/NotificationProvider.dart';
import 'package:myapp/providers/course_provider.dart';
import 'package:myapp/theme/app_theme.dart';
import 'package:myapp/utils/app_router.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://lxtfjrcjohspjmtncwvu.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imx4dGZqcmNqb2hzcGptdG5jd3Z1Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTU1NzA0MDIsImV4cCI6MjA3MTE0NjQwMn0.CV8NHLUY_6OVmpXwht_kusW9y527FWaFC-V6FjVMHSU',
  );

  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  MyApp({super.key});

  final _router = AppRouter.router;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => AssignmentProvider()),
        ChangeNotifierProvider(create: (_) => ChatProvider()),
        ChangeNotifierProvider(create: (_) => FileProvider()),
        ChangeNotifierProvider(create: (_) => GradeProvider()),
        ChangeNotifierProvider(create: (_) => NotificationProvider()),
        ChangeNotifierProvider(create: (_) => CourseProvider()),
      ],
      child: MaterialApp.router(
        title: 'DIT Training Center',
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.system,
        routerConfig: _router,
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}
