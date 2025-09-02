// lib/utils/app_router.dart
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/signup_screen.dart';
import '../screens/auth/reset_password_screen.dart';
import '../screens/auth/splash_screen.dart';
import '../screens/dashboard/student_dashboard.dart';
import '../screens/dashboard/lecturer_dashboard.dart';
import '../screens/assignment/assignment_list_screen.dart';
import '../screens/assignment/lecturer_assignment_screen.dart';
import '../screens/assignment/create_assignment_screen.dart';
import '../screens/assignment/assignment_detail_screen.dart';
import '../models/assignment_model.dart';
import '../screens/chat/chat_screen.dart';
import '../screens/grade/gradebook_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/notifications/notifications_screen.dart';
import '../screens/lectures/lectures_screen.dart';
import '../screens/course_details/course_details_screen.dart';
import '../screens/course/create_course_screen.dart';
import '../screens/chat/chat_conversations_screen.dart';
import '../screens/supabase_test_screen.dart';
import '../screens/course_materials/course_materials_screen.dart';
import '../screens/assignment/AssignmentEditScreen.dart';
import '../screens/assignment/assignment_submissions_screen.dart';

class AppRouter {
  static final router = GoRouter(
    initialLocation: '/splash',
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/signup',
        builder: (context, state) => const SignupScreen(),
      ),
      GoRoute(
        path: '/reset-password',
        builder: (context, state) => const ResetPasswordScreen(),
      ),
      GoRoute(
        path: '/student-dashboard',
        builder: (context, state) => const StudentDashboardScreen(),
        redirect: (context, state) {
          final auth = context.read<AuthProvider>();
          if (auth.userRole != 'student') return '/login';
          return null;
        },
      ),
      GoRoute(
        path: '/lecturer-dashboard',
        builder: (context, state) => const LecturerDashboardScreen(),
        redirect: (context, state) {
          final auth = context.read<AuthProvider>();
          if (auth.userRole != 'lecturer') return '/login';
          return null;
        },
      ),
      GoRoute(
        path: '/assignments',
        builder: (context, state) => const AssignmentListScreen(),
      ),
      GoRoute(
        path: '/assignment-detail',
        builder: (context, state) {
          final assignment = state.extra as Assignment;
          return AssignmentDetailScreen(assignment: assignment);
        },
        redirect: (context, state) {
          final auth = context.read<AuthProvider>();
          if (!auth.isLoggedIn) return '/login';
          return null;
        },
      ),
      GoRoute(
        path: '/lecturer-assignments',
        builder: (context, state) => const LecturerAssignmentScreen(),
        redirect: (context, state) {
          final auth = context.read<AuthProvider>();
          if (auth.userRole != 'lecturer') return '/login';
          return null;
        },
      ),
      GoRoute(
        path: '/create-assignment',
        builder: (context, state) => const CreateAssignmentScreen(),
        redirect: (context, state) {
          final auth = context.read<AuthProvider>();
          if (auth.userRole != 'lecturer') return '/login';
          return null;
        },
      ),
      GoRoute(
        path: '/create-course',
        builder: (context, state) => const CreateCourseScreen(),
        redirect: (context, state) {
          final auth = context.read<AuthProvider>();
          if (auth.userRole != 'lecturer') return '/login';
          return null;
        },
      ),
      GoRoute(
        path: '/chat-conversations',
        builder: (context, state) => const ChatConversationsScreen(),
        redirect: (context, state) {
          final auth = context.read<AuthProvider>();
          if (!auth.isLoggedIn) return '/login';
          return null;
        },
      ),
      GoRoute(
        path: '/chat/:conversationId',
        builder: (context, state) =>
            ChatScreen(conversationId: state.pathParameters['conversationId']!),
      ),
      GoRoute(
        path: '/gradebook',
        builder: (context, state) => const GradebookScreen(),
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfileScreen(),
        redirect: (context, state) {
          final auth = context.read<AuthProvider>();
          if (!auth.isLoggedIn) return '/login';
          return null;
        },
      ),
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsScreen(),
        redirect: (context, state) {
          final auth = context.read<AuthProvider>();
          if (!auth.isLoggedIn) return '/login';
          return null;
        },
      ),
      GoRoute(
        path: '/lectures',
        builder: (context, state) => const LecturesScreen(),
        redirect: (context, state) {
          final auth = context.read<AuthProvider>();
          if (!auth.isLoggedIn) return '/login';
          return null;
        },
      ),
      GoRoute(
        path: '/course/:id',
        builder: (context, state) =>
            CourseDetailsScreen(courseId: state.pathParameters['id']!),
        redirect: (context, state) {
          final auth = context.read<AuthProvider>();
          if (!auth.isLoggedIn) return '/login';
          return null;
        },
      ),
      GoRoute(
        path: '/course/:id/materials',
        builder: (context, state) =>
            CourseMaterialsScreen(courseId: state.pathParameters['id']!),
        redirect: (context, state) {
          final auth = context.read<AuthProvider>();
          if (!auth.isLoggedIn) return '/login';
          return null;
        },
      ),
      GoRoute(
        path: '/edit-assignment/:id',
        builder: (context, state) {
          final assignmentId = state.pathParameters['id']!;
          return AssignmentEditScreen(
            assignmentId: assignmentId,
            courseId: '', // Will be fetched from assignment data
          );
        },
        redirect: (context, state) {
          final auth = context.read<AuthProvider>();
          if (auth.userRole != 'lecturer') return '/login';
          return null;
        },
      ),
      GoRoute(
        path: '/submissions/:id',
        builder: (context, state) {
          final assignmentId = state.pathParameters['id']!;
          return AssignmentSubmissionsScreen(assignmentId: assignmentId);
        },
        redirect: (context, state) {
          final auth = context.read<AuthProvider>();
          if (auth.userRole != 'lecturer') return '/login';
          return null;
        },
      ),
      GoRoute(
        path: '/supabase-test',
        builder: (context, state) => const SupabaseTestScreen(),
      ),
    ],

    /// 🔐 Global redirect (auth guard)
    redirect: (context, state) {
      final auth = context.read<AuthProvider>();

      // If not logged in, prevent access to all except splash, login/signup/reset
      final isAuthRoute = state.uri.path == '/splash' ||
          state.uri.path == '/login' ||
          state.uri.path == '/signup' ||
          state.uri.path == '/reset-password' ||
          state.uri.path == '/supabase-test';

      if (!auth.isLoggedIn && !isAuthRoute) {
        return '/login';
      }

      return null; // no redirect
    },
  );
}
