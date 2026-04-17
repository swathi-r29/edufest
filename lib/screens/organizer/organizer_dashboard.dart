import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/event_provider.dart';
import '../../models/event_model.dart';
import '../../utils/helpers.dart';
import '../../utils/theme.dart';

class OrganizerDashboard extends StatefulWidget {
  const OrganizerDashboard({super.key});
  @override State<OrganizerDashboard> createState() => _OrganizerDashboardState();
}

class _OrganizerDashboardState extends State<OrganizerDashboard> {

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final uid = context.watch<AuthProvider>().user?.uid;

    if (uid != null) {
      context.read<EventProvider>().listenToOrganizerEvents(uid);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user  = context.watch<AuthProvider>().user;
    final prov  = context.watch<EventProvider>();
    final events = prov.allEvents;

    final pending   = events.where((e) => e.status == EventStatus.pending).length;
    final approved  = events.where((e) => e.status == EventStatus.approved || e.status == EventStatus.live).length;
    final totalReg  = events.fold(0, (s, e) => s + e.registeredCount);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      // ── ADDED FLOATING ACTION BUTTON ──────────────────────
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/organizer/create'),
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text('Create Event', style: TextStyle(fontWeight: FontWeight.w800, color: Colors.white)),
      ),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GestureDetector(
                      onTap: () => context.push('/organizer/profile'),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.accent.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(100),
                              border: Border.all(color: AppColors.accent.withOpacity(0.3))),
                            child: const Text('🏆  ORGANIZER PANEL',
                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800,
                                  color: AppColors.accent, letterSpacing: 1.5))),
                          const SizedBox(height: 8),
                          Text(user?.name ?? 'Club Name',
                            style: const TextStyle(fontSize: 22,
                                fontWeight: FontWeight.w900, letterSpacing: -0.5)),
                          Text(user?.department.isEmpty == true
                              ? 'Event Organizer' : (user?.department ?? ''),
                            style: TextStyle(
                                fontSize: 12, color: Theme.of(context).textTheme.bodySmall?.color)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                Row(children: [
                  _stat('${events.length}', 'Total Events', AppColors.primary),
                  const SizedBox(width: 10),
                  _stat('$approved',  'Active',     AppColors.accent),
                  const SizedBox(width: 10),
                  _stat('$totalReg',  'Registrations', AppColors.accentOrange),
                ]),
                const SizedBox(height: 20),

                const Text('Quick Actions',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                GridView.count(
                  crossAxisCount: 2, shrinkWrap: true, childAspectRatio: 2.4,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 10, mainAxisSpacing: 10,
                  children: [

                    _action('📋', 'Manage Events', AppColors.accent,
                        () => context.push('/organizer/manage')),
                    _action('📢', 'Announcements', AppColors.secondary,
                        () => context.push('/organizer/announce')),
                    _action('📊', 'Analytics', AppColors.accentOrange,
                        () => events.isNotEmpty
                            ? context.push('/organizer/analytics/${events.first.id}')
                            : null),
                  ]),
                const SizedBox(height: 20),

                if (pending > 0)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.accentOrange.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: AppColors.accentOrange.withOpacity(0.3))),
                    child: Row(children: [
                      const Text('⏳', style: TextStyle(fontSize: 22)),
                      const SizedBox(width: 12),
                      Expanded(child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('$pending event${pending > 1 ? 's' : ''} pending review',
                          style: const TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w700,
                              color: AppColors.accentOrange)),
                        const Text('Waiting for Staff/Admin approval',
                          style: TextStyle(
                              fontSize: 10, color: AppColors.textDim)),
                      ])),
                      const Icon(Icons.arrow_forward_ios_rounded,
                          color: AppColors.accentOrange, size: 14),
                    ])),

                const SizedBox(height: 20),

                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  const Text('Recent Events',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                  GestureDetector(
                    onTap: () => context.push('/organizer/manage'),
                    child: const Text('See all',
                      style: TextStyle(fontSize: 12,
                          color: AppColors.primary, fontWeight: FontWeight.w700))),
                ]),
                const SizedBox(height: 10),
              ]),
            )),

            events.isEmpty
                ? SliverToBoxAdapter(child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Center(child: Column(children: [
                      const Text('📋', style: TextStyle(fontSize: 44)),
                      const SizedBox(height: 12),
                      const Text('No events yet',
                        style: TextStyle(color: AppColors.textDim,
                            fontSize: 15, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 10),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Create Your First Event'),
                        onPressed: () => context.push('/organizer/create')),
                    ]))))
                : SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (_, i) => _EventRow(event: events[i], 
                        onTap: () => context.push('/organizer/participants/${events[i].id}')),
                      childCount: events.length > 5 ? 5 : events.length)),

            const SliverPadding(padding: EdgeInsets.only(bottom: 80)), // Extra padding for FAB
          ],
        ),
      ),
    );
  }

  Widget _stat(String num, String label, Color color) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.25))),
      child: Column(children: [
        Text(num, style: TextStyle(
            fontSize: 20, fontWeight: FontWeight.w900, color: color)),
        Text(label, style: TextStyle(
            fontSize: 9, color: Theme.of(context).textTheme.bodySmall?.color), textAlign: TextAlign.center),
      ])));

  Widget _action(String icon, String label, Color color,
      VoidCallback? onTap) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1))),
          child: Row(children: [
            Container(
              width: 34, height: 34,
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10)),
              child: Center(child: Text(icon,
                  style: const TextStyle(fontSize: 16)))),
            const SizedBox(width: 10),
            Text(label, style: const TextStyle(
                fontSize: 12, fontWeight: FontWeight.w700)),
          ])));
}

class _EventRow extends StatelessWidget {
  final EventModel event;
  final VoidCallback onTap;
  const _EventRow({required this.event, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      margin: const EdgeInsets.fromLTRB(24, 0, 24, 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1))),
      child: Row(children: [
        Container(
          width: 46, height: 46,
          decoration: BoxDecoration(
            color: AppHelpers.categoryColor(event.category.name)
                .withOpacity(0.15),
            borderRadius: BorderRadius.circular(12)),
          child: Center(child: Text(
            AppHelpers.categoryIcon(event.category.name),
            style: const TextStyle(fontSize: 22)))),
        const SizedBox(width: 12),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(event.title, style: const TextStyle(
              fontSize: 13, fontWeight: FontWeight.w700),
              maxLines: 1, overflow: TextOverflow.ellipsis),
          Text('👥 ${event.registeredCount} · 📅 '
              '${AppHelpers.formatDate(event.eventDate)}',
            style: TextStyle(fontSize: 10, color: Theme.of(context).textTheme.bodySmall?.color)),
        ])),
        _statusPill(event.status),
      ]),
    ),
  );

  Widget _statusPill(EventStatus s) {
    final (label, color) = switch (s) {
      EventStatus.pending       => ('⏳', AppColors.accentOrange),
      EventStatus.staffReviewed => ('👩', AppColors.primary),
      EventStatus.approved      => ('✅', AppColors.accent),
      EventStatus.rejected      => ('✗',  AppColors.secondary),
      EventStatus.live          => ('🔴', AppColors.secondary),
      EventStatus.completed     => ('🏁', AppColors.textDim),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(8)),
      child: Text(label,
          style: TextStyle(fontSize: 12, color: color)));
  }
}
