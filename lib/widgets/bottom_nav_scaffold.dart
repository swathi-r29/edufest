// ============================================================
// WIDGET: Bottom Navigation Scaffolds for each role
// ============================================================
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../utils/theme.dart';

// ── Student Bottom Nav ──
class StudentBottomNav extends StatelessWidget {
  final Widget child;
  final String location;
  const StudentBottomNav({super.key, required this.child, required this.location});

  static const _items = [
    BottomNavigationBarItem(icon: Icon(Icons.home_rounded),            label: 'Home'),
    BottomNavigationBarItem(icon: Icon(Icons.explore_rounded),         label: 'Explore'),
    BottomNavigationBarItem(icon: Icon(Icons.confirmation_num_rounded),label: 'My Events'),
    BottomNavigationBarItem(icon: Icon(Icons.notifications_rounded),   label: 'Alerts'),
    BottomNavigationBarItem(icon: Icon(Icons.person_rounded),          label: 'Profile'),
  ];

  int get _index {
    if (location.startsWith('/student/events'))       return 1;
    if (location.startsWith('/student/my-events'))    return 2;
    if (location.startsWith('/student/notifications'))return 3;
    if (location.startsWith('/student/profile'))      return 4;
    return 0;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: child,
    bottomNavigationBar: _NavBar(
      items: _items, currentIndex: _index,
      onTap: (i) => context.go([
        '/student', '/student/events', '/student/my-events',
        '/student/notifications', '/student/profile',
      ][i]),
    ),
  );
}

// ── Organizer Bottom Nav ──
class OrganizerBottomNav extends StatelessWidget {
  final Widget child;
  final String location;
  const OrganizerBottomNav({super.key, required this.child, required this.location});

  int get _index {
    if (location == '/organizer/manage')  return 1;
    if (location.contains('/organizer/scanner') ||
        location.contains('/organizer/attendance')) return 2;
    if (location.contains('/organizer/analytics')) return 3;
    if (location.contains('/organizer/profile'))   return 4;
    return 0;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: child,
    bottomNavigationBar: _NavBar(
      currentIndex: _index,
      onTap: (i) => context.go([
        '/organizer', '/organizer/manage',
        '/organizer/scanner/select', '/organizer/analytics/select',
        '/organizer/profile',
      ][i]),
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.dashboard_rounded),  label: 'Dashboard'),
        BottomNavigationBarItem(icon: Icon(Icons.event_note_rounded),  label: 'Events'),
        BottomNavigationBarItem(icon: Icon(Icons.qr_code_scanner),    label: 'Scanner'),
        BottomNavigationBarItem(icon: Icon(Icons.bar_chart_rounded),  label: 'Analytics'),
        BottomNavigationBarItem(icon: Icon(Icons.person_outline_rounded), label: 'Profile'),
      ],
    ),
  );
}

// ── Staff Bottom Nav ──
class StaffBottomNav extends StatelessWidget {
  final Widget child;
  final String location;
  const StaffBottomNav({super.key, required this.child, required this.location});

  int get _index {
    if (location == '/staff/review')  return 1;
    if (location == '/staff/reports') return 2;
    if (location == '/staff/live')    return 3;
    if (location == '/staff/profile') return 4;
    return 0;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: child,
    bottomNavigationBar: _NavBar(
      currentIndex: _index,
      selectedColor: AppColors.accentOrange,
      onTap: (i) => context.go([
        '/staff', '/staff/review', '/staff/reports', '/staff/live', '/staff/profile',
      ][i]),
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.dashboard_rounded),     label: 'Dashboard'),
        BottomNavigationBarItem(icon: Icon(Icons.rate_review_rounded),   label: 'Review'),
        BottomNavigationBarItem(icon: Icon(Icons.assessment_rounded),    label: 'Reports'),
        BottomNavigationBarItem(icon: Icon(Icons.live_tv_rounded),       label: 'Live'),
        BottomNavigationBarItem(icon: Icon(Icons.person_outline_rounded), label: 'Profile'),
      ],
    ),
  );
}

// ── Admin Bottom Nav ──
class AdminBottomNav extends StatelessWidget {
  final Widget child;
  final String location;
  const AdminBottomNav({super.key, required this.child, required this.location});

  int get _index {
    if (location == '/admin/events')   return 1;
    if (location == '/admin/users')    return 2;
    if (location == '/admin/payments') return 3;
    if (location == '/admin/analytics')return 4;
    return 0;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: child,
    bottomNavigationBar: _NavBar(
      currentIndex: _index,
      selectedColor: AppColors.secondary,
      onTap: (i) => context.go([
        '/admin', '/admin/events', '/admin/users',
        '/admin/payments', '/admin/analytics',
      ][i]),
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.dashboard_rounded),  label: 'Dashboard'),
        BottomNavigationBarItem(icon: Icon(Icons.event_note_rounded),  label: 'Events'),
        BottomNavigationBarItem(icon: Icon(Icons.people_rounded),     label: 'Users'),
        BottomNavigationBarItem(icon: Icon(Icons.payments_rounded),   label: 'Payments'),
        BottomNavigationBarItem(icon: Icon(Icons.bar_chart_rounded),  label: 'Analytics'),
      ],
    ),
  );
}

// ── Shared nav bar widget ──
class _NavBar extends StatelessWidget {
  final List<BottomNavigationBarItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;
  final Color? selectedColor;

  const _NavBar({
    required this.items,
    required this.currentIndex,
    required this.onTap,
    this.selectedColor,
  });

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      border: Border(top: BorderSide(color: Theme.of(context).dividerColor.withOpacity(0.1), width: 0.5))),
    child: BottomNavigationBar(
      currentIndex: currentIndex,
      onTap: onTap,
      items: items,
      type: BottomNavigationBarType.fixed,
      backgroundColor: Colors.transparent,
      elevation: 0,
      selectedItemColor: selectedColor ?? AppColors.primary,
      unselectedItemColor: Theme.of(context).textTheme.bodySmall?.color,
      selectedFontSize: 10,
      unselectedFontSize: 10,
      selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700),
    ),
  );
}
