// ============================================================
// SCREEN: ManageEventsScreen
// ROLE  : Organizer
// FLOW  : View own events, edit, view participants, scan QR
// ============================================================
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/event_provider.dart';
import '../../models/event_model.dart';
import '../../utils/helpers.dart';
import '../../utils/theme.dart';

class ManageEventsScreen extends StatefulWidget {
  const ManageEventsScreen({super.key});

  @override State<ManageEventsScreen> createState() => _ManageEventsScreenState();
}

class _ManageEventsScreenState extends State<ManageEventsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 4, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final uid = context.read<AuthProvider>().user?.uid;
      if (uid != null) {
        context.read<EventProvider>().listenToOrganizerEvents(uid);
      }
    });
  }

  @override
  void dispose() { _tab.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('My Events'),
        bottom: TabBar(
          controller: _tab,
          isScrollable: true,
          labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11),
          labelColor: Theme.of(context).colorScheme.primary,
          unselectedLabelColor: Theme.of(context).textTheme.bodySmall?.color,
          indicatorColor: Theme.of(context).colorScheme.primary,
          tabs: const [
            Tab(text: '⏳ Pending'),
            Tab(text: '✅ Approved'),
            Tab(text: '🔴 Live'),
            Tab(text: '🏁 Done'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Event',
            style: TextStyle(fontWeight: FontWeight.w700)),
        onPressed: () => context.push('/organizer/create'),
      ),
      body: Consumer<EventProvider>(
        builder: (ctx, prov, _) {
          final all = prov.allEvents;
          return TabBarView(
            controller: _tab,
            children: [
              _EventTab(events: all.where((e) =>
                  e.status == EventStatus.pending ||
                  e.status == EventStatus.staffReviewed).toList()),
              _EventTab(events: all.where((e) =>
                  e.status == EventStatus.approved).toList()),
              _EventTab(events: all.where((e) =>
                  e.status == EventStatus.live).toList()),
              _EventTab(events: all.where((e) =>
                  e.status == EventStatus.completed ||
                  e.status == EventStatus.rejected).toList()),
            ],
          );
        },
      ),
    );
  }
}

class _EventTab extends StatelessWidget {
  final List<EventModel> events;
  const _EventTab({required this.events});

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) {
      return Center(child: Column(
        mainAxisSize: MainAxisSize.min, children: [
        const Text('📋', style: TextStyle(fontSize: 48)),
        const SizedBox(height: 10),
        Text('No events here', style: TextStyle(
            color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 15,
            fontWeight: FontWeight.w700)),
      ]));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: events.length,
      itemBuilder: (_, i) => _OrgEventCard(event: events[i]));
  }
}

class _OrgEventCard extends StatelessWidget {
  final EventModel event;
  const _OrgEventCard({required this.event});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1))),
      child: Column(children: [
        // Main info
        Padding(
          padding: const EdgeInsets.all(14),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 54, height: 54,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.secondary]),
                borderRadius: BorderRadius.circular(14)),
              child: Center(child: Text(
                AppHelpers.categoryIcon(event.category.name),
                style: const TextStyle(fontSize: 24)))),
            const SizedBox(width: 12),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(event.title, style: const TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w800),
                  maxLines: 2, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 3),
              Text('${AppHelpers.formatDate(event.eventDate)} · ${event.venue}',
                style: TextStyle(
                    fontSize: 10, color: Theme.of(context).textTheme.bodySmall?.color),
                maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 4, children: [
                _pill('👥 ${event.registeredCount}/${event.maxParticipants}',
                    AppColors.primary),
                _pill(event.isPaid
                    ? AppHelpers.formatCurrency(event.fee) : 'Free',
                    event.isPaid ? AppColors.accentOrange : AppColors.accent),
                if (event.forwardedByStaff)
                  _pill('→ Admin', AppColors.accentOrange),
                if (event.rejectionReason != null)
                  _pill('✗ Rejected', AppColors.secondary),
              ]),
            ])),
            _StatusBadge(status: event.status),
          ]),
        ),

        // Rejection reason
        if (event.rejectionReason != null &&
            event.rejectionReason!.isNotEmpty)
          Container(
            margin: const EdgeInsets.fromLTRB(14, 0, 14, 10),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.secondary.withOpacity(0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                  color: AppColors.secondary.withOpacity(0.25))),
            child: Row(children: [
              const Icon(Icons.info_outline_rounded,
                  color: AppColors.secondary, size: 14),
              const SizedBox(width: 8),
              Expanded(child: Text(
                'Rejected: ${event.rejectionReason}',
                style: const TextStyle(
                    fontSize: 11, color: AppColors.secondary,
                    height: 1.4))),
            ])),

        // Action bar
        Container(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          child: Row(children: [
            // Edit (only if pending)
            if (event.status == EventStatus.pending ||
                event.status == EventStatus.rejected)
              _iconAction(Icons.edit_outlined, 'Edit',
                  AppColors.primary, () => context.push(
                    '/organizer/create', extra: event)),

            // Participants
            _iconAction(Icons.people_outline, 'Participants',
                AppColors.accent, () => context.push(
                  '/organizer/participants/${event.id}')),

            // Scanner (only approved/live)
            if (event.status == EventStatus.approved ||
                event.status == EventStatus.live)
              _iconAction(Icons.qr_code_scanner, 'Scan',
                  AppColors.secondary, () => context.push(
                    '/organizer/attendance/${event.id}',
                    extra: event.title)),

            // Analytics
            if (event.status == EventStatus.completed)
              _iconAction(Icons.bar_chart_rounded, 'Analytics',
                  AppColors.accentOrange, () => context.push(
                    '/organizer/analytics/${event.id}')),

            // Chat
            _iconAction(Icons.chat_bubble_outline_rounded, 'Chat',
                Theme.of(context).textTheme.bodySmall?.color ?? AppColors.textMuted, () => context.push(
                  '/organizer/chat/${event.id}', extra: event.title)),
          ]),
        ),
      ]),
    );
  }

  Widget _pill(String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color.withOpacity(0.12),
      borderRadius: BorderRadius.circular(6)),
    child: Text(text, style: TextStyle(
        fontSize: 10, fontWeight: FontWeight.w700, color: color)));

  Widget _iconAction(IconData icon, String label,
      Color color, VoidCallback onTap) =>
      Expanded(child: GestureDetector(
        onTap: onTap,
        child: Column(children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: color, size: 18)),
          const SizedBox(height: 3),
          Text(label, style: TextStyle(
              fontSize: 9, color: color, fontWeight: FontWeight.w600)),
        ]),
      ));
}

class _StatusBadge extends StatelessWidget {
  final EventStatus status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      EventStatus.pending       => ('⏳ Pending',  AppColors.accentOrange),
      EventStatus.staffReviewed => ('👩 Reviewed', AppColors.primary),
      EventStatus.approved      => ('✅ Approved', AppColors.accent),
      EventStatus.rejected      => ('✗ Rejected',  AppColors.secondary),
      EventStatus.live          => ('🔴 Live',      AppColors.secondary),
      EventStatus.completed     => ('🏁 Done',      AppColors.textDim),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.35))),
      child: Text(label, style: TextStyle(
          fontSize: 9, fontWeight: FontWeight.w800, color: color)));
  }
}
