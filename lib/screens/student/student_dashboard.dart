// ============================================================
// SCREEN: StudentDashboard
// ROLE  : Student
// ============================================================

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/event_provider.dart';
import '../../models/user_model.dart';
import '../../widgets/featured_event_card.dart';
import '../../widgets/event_card.dart';
import '../../widgets/category_chip.dart';
import '../../widgets/shimmer_loader.dart';
import '../../utils/constants.dart';
import '../../utils/theme.dart';

class StudentDashboard extends StatefulWidget {
  const StudentDashboard({super.key});

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final prov = context.read<EventProvider>();
      prov.listenToApprovedEvents();
      final uid = context.read<AuthProvider>().user?.uid;
      if (uid != null) prov.listenToMyRegistrations(uid);
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final eventProv = context.watch<EventProvider>();

    // SAFETY CHECK: If a non-student user lands here, send them to their home
    if (user != null && !user.isStudent) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final home = switch (user.role) {
          UserRole.staff     => '/staff',
          UserRole.admin     => '/admin',
          UserRole.organizer => '/organizer',
          _                  => '/student',
        };
        if (context.mounted) context.go(home);
      });
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [

            /// 🔹 HEADER
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    /// TOP ROW
                    Row(
                      children: [

                        /// USER TEXT
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _greeting(),
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 2),

                              /// ✅ GRADIENT TEXT FIXED
                              RichText(
                                text: TextSpan(
                                  style: TextStyle(
                                    fontFamily: 'PlusJakartaSans',
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    color: Theme.of(context).textTheme.headlineMedium?.color,
                                  ),
                                  children: [
                                    const TextSpan(text: 'Hey, '),
                                    TextSpan(
                                      text:
                                      '${user?.name.split(' ').first ?? 'Student'}! 👋',
                                      style: TextStyle(
                                        foreground: Paint()
                                          ..shader = const LinearGradient(
                                            colors: [
                                              AppColors.primary,
                                              AppColors.secondary
                                            ],
                                          ).createShader(
                                            const Rect.fromLTWH(0, 0, 220, 30),
                                          ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        /// 🔔 NOTIFICATION
                        Stack(
                          children: [
                            GestureDetector(
                              onTap: () =>
                                  context.push('/student/notifications'),
                              child: Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.surface,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1)),
                                ),
                                child: const Icon(
                                  Icons.notifications_outlined,
                                  color: AppColors.textMuted,
                                  size: 20,
                                ),
                              ),
                            ),
                            Positioned(
                              top: 8,
                              right: 8,
                              child: Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: AppColors.secondary,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(width: 10),

                        /// 🔴 LIVE CHIP
                        GestureDetector(
                          onTap: () => context.push('/student/live'),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 8),
                            decoration: BoxDecoration(
                              color: AppColors.secondary.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppColors.secondary.withOpacity(0.3),
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: const BoxDecoration(
                                    color: AppColors.secondary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Text(
                                  'Live',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.secondary,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    /// 🔍 SEARCH
                    GestureDetector(
                      onTap: () => context.push('/student/events'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.search_rounded,
                                color: AppColors.textDim, size: 18),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Text(
                                'Search events, clubs, categories...',
                                style: TextStyle(
                                    color: AppColors.textDim, fontSize: 13),
                              ),
                            ),
                            Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    AppColors.primary,
                                    AppColors.primaryDark
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.tune_rounded,
                                  color: Colors.white, size: 15),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    
                    /// 🎭 CLUBS SHORTCUT
                    GestureDetector(
                      onTap: () => context.push('/student/clubs'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [AppColors.secondary.withOpacity(0.05), AppColors.secondary.withOpacity(0.1)],
                          ),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.secondary.withOpacity(0.2)),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.secondary.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.groups_rounded, color: AppColors.secondary, size: 20),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Discover Clubs', 
                                    style: TextStyle(color: Theme.of(context).textTheme.titleMedium?.color, fontWeight: FontWeight.bold, fontSize: 14)),
                                  Text('Join campus communities and groups', 
                                    style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 11)),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right_rounded, color: AppColors.textDim),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 24)),

            /// 🔹 CATEGORY LIST
            SliverToBoxAdapter(
              child: SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemCount: AppConstants.categories.length,
                  itemBuilder: (_, i) {
                    final cat = AppConstants.categories[i];
                    return CategoryChip(
                      label: cat['label']!,
                      icon: cat['icon']!,
                      isSelected:
                      eventProv.selectedCategory == cat['key'],
                      onTap: () =>
                          eventProv.selectCategory(cat['key']!),
                    );
                  },
                ),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 16)),

            /// 🔹 EVENTS LIST
            SliverList(
              delegate: SliverChildBuilderDelegate(
                    (_, i) => EventCard(
                  event: eventProv.events[i],
                  onTap: () => context.push(
                      '/student/event/${eventProv.events[i].id}'),
                ),
                childCount: eventProv.events.length,
              ),
            ),

            const SliverPadding(padding: EdgeInsets.only(bottom: 24)),
          ],
        ),
      ),
    );
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning ☀️';
    if (hour < 17) return 'Good Afternoon 🌤';
    return 'Good Evening 🌙';
  }
}