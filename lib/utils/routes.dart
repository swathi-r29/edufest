import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../models/user_model.dart';

import '../screens/auth/splash_screen.dart';
import '../screens/auth/welcome_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/auth/forgot_password_screen.dart';
import '../screens/auth/otp_verification_screen.dart';
import '../screens/auth/pending_approval_screen.dart'; // Added

import '../screens/student/student_dashboard.dart';
import '../screens/student/event_list_screen.dart';
import '../screens/student/event_details_screen.dart';
import '../screens/student/event_registration_screen.dart';
import '../screens/student/payment_screen.dart';
import '../screens/student/payment_success_screen.dart';
import '../screens/student/my_events_screen.dart';
import '../screens/student/ticket_screen.dart';
import '../screens/student/notifications_screen.dart';
import '../screens/student/feedback_screen.dart';
import '../screens/student/profile_screen.dart';
import '../screens/student/payment_history_screen.dart';
import '../screens/shared/about_screen.dart';
import '../screens/shared/support_screen.dart';
import '../screens/student/club_discovery_screen.dart';

import '../screens/organizer/organizer_dashboard.dart';
import '../screens/organizer/create_event_screen.dart';
import '../screens/organizer/manage_events_screen.dart';
import '../screens/organizer/participant_list_screen.dart';
import '../screens/organizer/qr_scanner_screen.dart';
import '../screens/organizer/event_analytics_screen.dart';

import '../screens/staff/staff_dashboard.dart';
import '../screens/staff/staff_review_screen.dart';
import '../screens/staff/staff_reports_screen.dart';
import '../screens/staff/club_management_screen.dart';
import '../screens/staff/member_directory_screen.dart';

import '../screens/admin/admin_dashboard.dart';
import '../screens/admin/manage_users_screen.dart';
import '../screens/admin/manage_events_screen.dart';
import '../screens/admin/payment_reports_screen.dart';
import '../screens/admin/analytics_dashboard.dart';

import '../screens/shared/leaderboard_screen.dart';
import '../screens/shared/live_event_screen.dart';
import '../screens/shared/event_chat_screen.dart';
import '../screens/shared/certificate_screen.dart';
import '../screens/shared/announcement_screen.dart';
import '../screens/shared/qr_attendance_screen.dart';

import '../widgets/bottom_nav_scaffold.dart';

class AppRouter {
  static final _rootKey = GlobalKey<NavigatorState>();

  static GoRouter createRouter(AuthProvider authProvider) {
    return GoRouter(
      navigatorKey: _rootKey,
      initialLocation: '/splash',
      refreshListenable: authProvider,
      redirect: (context, state) {
        final auth = context.read<AuthProvider>();
        final path = state.uri.path;

        debugPrint('Router Redirect: path=$path state=${auth.state} auth=${auth.isAuthenticated} user=${auth.user != null}');

        // Public routes list
        const publicRoutes = {
          '/welcome',
          '/login',
          '/register',
          '/forgot-password',
          '/otp-verify',
        };
        final isPublic = publicRoutes.contains(path);

        // ── 1. LOADING & INCOMPLETE STATE ──────────────────
        if (auth.state == AuthState.loading || (auth.isAuthenticated && auth.user == null)) {
          if (auth.state == AuthState.needsProfile) return '/register';
          
          // Stay on splash if we are already there
          if (path == '/splash') return null;
          // If trying to access protected route, go to splash
          if (!isPublic) return '/splash';
          // If on a public route (like Login), stay there while it loads
          return null;
        }

        // ── 2. AUTHENTICATED ────────────────────────────────
        if (auth.isAuthenticated && auth.user != null) {
          final role = auth.user!.role;
          final home = _homeForRole(role);
          
          final authPages = {'/login', '/register', '/welcome', '/splash', '/'};
          if (authPages.contains(path)) return home;

          // Enforce correct home dashboard
          if (role == UserRole.staff && path == '/student') return '/staff';
          if (role == UserRole.organizer && path == '/student') return '/organizer';
          if (role == UserRole.admin && path == '/student') return '/admin';
          
          if (role == UserRole.student && (path == '/staff' || path == '/organizer' || path == '/admin')) {
            return '/student';
          }
          
          return null;
        }

        // ── 3. APPROVAL CHECK (Organizers only) ─────────────
        if (auth.isAuthenticated && auth.user != null) {
          if (auth.user!.isOrganizer && !auth.user!.isApproved) {
            if (path == '/pending-approval') return null;
            return '/pending-approval';
          }
        }

        // ── 4. UNAUTHENTICATED / ERROR ──────────────────────
        if (path == '/splash') return '/welcome';
        if (isPublic) return null;

        // Not logged in and on protected route -> go to Welcome
        return '/welcome';
      },
      routes: [
        GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
        GoRoute(path: '/welcome', builder: (_, __) => const WelcomeScreen()),
        GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
        GoRoute(path: '/register', builder: (_, __) => const RegisterScreen()),
        GoRoute(path: '/forgot-password', builder: (_, __) => const ForgotPasswordScreen()),
        GoRoute(path: '/otp-verify', builder: (_, s) => OtpVerificationScreen(phone: s.extra as String? ?? '')),
        GoRoute(path: '/pending-approval', builder: (_, __) => const PendingApprovalScreen()),

        ShellRoute(
          builder: (_, state, child) => StudentBottomNav(location: state.uri.path, child: child),
          routes: [
            GoRoute(path: '/student', builder: (_, __) => const StudentDashboard()),
            GoRoute(path: '/student/events', builder: (_, __) => const EventListScreen()),
            GoRoute(path: '/student/event/:id', builder: (_, s) => EventDetailsScreen(eventId: s.pathParameters['id']!)),
            GoRoute(path: '/student/register/:id', builder: (_, s) => EventRegistrationScreen(eventId: s.pathParameters['id']!)),
            GoRoute(path: '/student/payment/:id', builder: (_, s) => PaymentScreen(registrationId: s.pathParameters['id']!, extra: s.extra)),
            GoRoute(path: '/student/payment-success', builder: (_, s) => PaymentSuccessScreen(extra: s.extra)),
            GoRoute(path: '/student/my-events', builder: (_, __) => const MyEventsScreen()),
            GoRoute(path: '/student/ticket/:id', builder: (_, s) => TicketScreen(registrationId: s.pathParameters['id']!)),
            GoRoute(path: '/student/notifications', builder: (_, __) => const NotificationsScreen()),
            GoRoute(path: '/student/feedback/:id', builder: (_, s) => FeedbackScreen(eventId: s.pathParameters['id']!)),
            GoRoute(path: '/student/profile', builder: (_, __) => const ProfileScreen()),
            GoRoute(path: '/student/leaderboard', builder: (_, __) => const LeaderboardScreen()),
            GoRoute(path: '/student/live', builder: (_, __) => const LiveEventScreen()),
            GoRoute(path: '/student/certificates', builder: (_, __) => const CertificateScreen()),
            GoRoute(path: '/student/chat/:id', builder: (_, s) => EventChatScreen(eventId: s.pathParameters['id']!, eventTitle: s.extra as String? ?? '')),
            GoRoute(path: '/student/clubs', builder: (_, __) => const ClubDiscoveryScreen()),
            GoRoute(path: '/student/payments', builder: (_, __) => const PaymentHistoryScreen()),
            GoRoute(path: '/student/about', builder: (_, __) => const AboutScreen()),
            GoRoute(path: '/student/support', builder: (_, __) => const SupportScreen()),
          ],
        ),

        ShellRoute(
          builder: (_, state, child) => OrganizerBottomNav(location: state.uri.path, child: child),
          routes: [
            GoRoute(path: '/organizer', builder: (_, __) => const OrganizerDashboard()),
            GoRoute(path: '/organizer/create', builder: (_, __) => const CreateEventScreen()),
            GoRoute(path: '/organizer/manage', builder: (_, __) => const ManageEventsScreen()),
            GoRoute(path: '/organizer/participants/:id', builder: (_, s) => ParticipantListScreen(eventId: s.pathParameters['id']!)),
            GoRoute(path: '/organizer/scanner/:id', builder: (_, s) => QrScannerScreen(eventId: s.pathParameters['id']!)),
            GoRoute(path: '/organizer/attendance/:id', builder: (_, s) => QrAttendanceScreen(eventId: s.pathParameters['id']!, eventTitle: s.extra as String? ?? '')),
            GoRoute(path: '/organizer/analytics/:id', builder: (_, s) => EventAnalyticsScreen(eventId: s.pathParameters['id']!)),
            GoRoute(path: '/organizer/chat/:id', builder: (_, s) => EventChatScreen(eventId: s.pathParameters['id']!, eventTitle: s.extra as String? ?? '')),
            GoRoute(path: '/organizer/announce', builder: (_, __) => const AnnouncementScreen()),
            GoRoute(path: '/organizer/profile', builder: (_, __) => const ProfileScreen()),
            GoRoute(path: '/organizer/about', builder: (_, __) => const AboutScreen()),
            GoRoute(path: '/organizer/support', builder: (_, __) => const SupportScreen()),
          ],
        ),

        ShellRoute(
          builder: (_, state, child) => StaffBottomNav(location: state.uri.path, child: child),
          routes: [
            GoRoute(path: '/staff', builder: (_, __) => const StaffDashboard()),
            GoRoute(path: '/staff/review', builder: (_, __) => const StaffReviewScreen()),
            GoRoute(path: '/staff/event/:id', builder: (_, s) => EventDetailsScreen(eventId: s.pathParameters['id']!)),
            GoRoute(path: '/staff/reports', builder: (_, __) => const StaffReportsScreen()),
            GoRoute(path: '/staff/live', builder: (_, __) => const LiveEventScreen()),
            GoRoute(path: '/staff/clubs', builder: (_, __) => const ClubManagementScreen()),
            GoRoute(path: '/staff/directory', builder: (_, __) => const MemberDirectoryScreen()),
            GoRoute(path: '/staff/profile', builder: (_, __) => const ProfileScreen()),
            GoRoute(path: '/staff/about', builder: (_, __) => const AboutScreen()),
            GoRoute(path: '/staff/support', builder: (_, __) => const SupportScreen()),
          ],
        ),

        ShellRoute(
          builder: (_, state, child) => AdminBottomNav(location: state.uri.path, child: child),
          routes: [
            GoRoute(path: '/admin', builder: (_, __) => const AdminDashboard()),
            GoRoute(path: '/admin/users', builder: (_, __) => const ManageUsersScreen()),
            GoRoute(path: '/admin/events', builder: (_, __) => const AdminManageEventsScreen()),
            GoRoute(path: '/admin/event/:id', builder: (_, s) => EventDetailsScreen(eventId: s.pathParameters['id']!)),
            GoRoute(path: '/admin/payments', builder: (_, __) => const PaymentReportsScreen()),
            GoRoute(path: '/admin/analytics', builder: (_, __) => const AnalyticsDashboard()),
            GoRoute(path: '/admin/announce', builder: (_, __) => const AnnouncementScreen()),
            GoRoute(path: '/admin/leaderboard', builder: (_, __) => const LeaderboardScreen()),
          ],
        ),
      ],
    );
  }

  static String _homeForRole(UserRole role) => switch (role) {
    UserRole.organizer => '/organizer',
    UserRole.staff     => '/staff',
    UserRole.admin     => '/admin',
    _                  => '/student',
  };
}
