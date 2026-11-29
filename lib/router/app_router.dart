import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import '../providers/auth_provider.dart';
import '../screens/admin_web/admin_dashboard_screen.dart';
import '../screens/android/android_home_screen.dart';
import '../screens/android/create_listing_screen.dart';
import '../screens/android/report_screen.dart';
import '../screens/android/verification_screen.dart';
import '../screens/auth/onboarding_screen.dart';
import '../screens/auth/splash_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/web_download_screen.dart';

GoRouter createAppRouter(AuthProvider auth) => GoRouter(
  initialLocation: kIsWeb ? '/splash' : '/login',
  refreshListenable: auth,
  redirect: (context, state) {
    final path = state.uri.path;
    final signedIn = auth.user != null;
    const publicPaths = {'/splash', '/onboarding', '/login', '/download'};
    if (!signedIn && !publicPaths.contains(path)) return '/login';
    if (signedIn) {
      if (kIsWeb && !auth.user!.isAdmin) return '/download';
      if (!kIsWeb && auth.user!.isAdmin) return '/login';
      if (path == '/login' || path == '/download' || path == '/onboarding') {
        return kIsWeb ? '/admin' : '/app';
      }
    }
    if (kIsWeb && path == '/app' || path == '/splash' || path == '/onboarding') return '/download';
    if (!kIsWeb && path == '/admin') return '/app';
    return null;
  },
  routes: [
    GoRoute(
      path: '/splash',
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: '/onboarding',
      builder: (context, state) => const OnboardingScreen(),
    ),
    GoRoute(
      path: '/login',
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: '/app',
      builder: (context, state) => const AndroidHomeScreen(),
    ),
    GoRoute(
      path: '/listing/new',
      builder: (context, state) => const CreateListingScreen(),
    ),
    GoRoute(
      path: '/verification/new',
      builder: (context, state) => const VerificationScreen(),
    ),
    GoRoute(
      path: '/reports/new',
      builder: (context, state) => ReportScreen(
        target: state.extra as Map<String, dynamic>? ?? const {},
      ),
    ),
    GoRoute(
      path: '/admin',
      builder: (context, state) => const AdminDashboardScreen(),
    ),
    GoRoute(
      path: '/download',
      builder: (context, state) => const WebDownloadScreen(),
    ),
  ],
);
