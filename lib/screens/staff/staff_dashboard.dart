import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../providers/auth_provider.dart';
import '../../utils/helpers.dart';
import '../../utils/theme.dart';

class StaffDashboard extends StatelessWidget {
  const StaffDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: CustomScrollView(slivers: [
          SliverToBoxAdapter(child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.accentOrange.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(100),
                            border: Border.all(color: AppColors.accentOrange.withOpacity(0.3))),
                          child: const Text('👩‍🏫  FACULTY COORDINATOR',
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800,
                                color: AppColors.accentOrange, letterSpacing: 1.5))),
                        const SizedBox(height: 8),
                        Text(user?.name ?? 'Faculty',
                          style: const TextStyle(fontSize: 22,
                              fontWeight: FontWeight.w900, letterSpacing: -0.5)),
                        Text(user?.department ?? 'Department',
                          style: TextStyle(fontSize: 12, color: Theme.of(context).textTheme.bodySmall?.color)),
                      ],
                    ),
                    IconButton(
                      onPressed: () => _showLogoutDialog(context),
                      icon: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.secondary.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.logout_rounded, color: AppColors.secondary, size: 20),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
            ]),
          )),

          // Live stats
          SliverToBoxAdapter(child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: StreamBuilder<QuerySnapshot>(
              stream: user?.assignedClub != null && user!.assignedClub!.isNotEmpty && user.assignedClub != 'Other'
                  ? FirebaseFirestore.instance
                      .collection('events')
                      .where('clubName', isEqualTo: user.assignedClub)
                      .snapshots()
                  : FirebaseFirestore.instance
                      .collection('events')
                      .where('organizerDepartment', isEqualTo: user?.department)
                      .snapshots(),
              builder: (ctx, snap) {
                final docs      = snap.data?.docs ?? [];
                final pending   = docs.where((d) =>
                    (d.data() as Map)['status'] == 'pending').length;
                final approved  = docs.where((d) =>
                    (d.data() as Map)['status'] == 'approved').length;
                final completed = docs.where((d) =>
                    (d.data() as Map)['status'] == 'completed').length;
                
                return StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('users')
                      .where('role', isEqualTo: 'organizer')
                      .where('isApproved', isEqualTo: false)
                      .where('assignedClub', isEqualTo: user?.assignedClub)
                      .orderBy('createdAt', descending: true)
                      .snapshots(),
                  builder: (ctx, userSnap) {
                    if (userSnap.hasError) {
                      return Row(children: [
                        _statPill(context, '$pending',   'Events', AppColors.accentOrange),
                        const SizedBox(width: 8),
                        _statPill(context, '⌛', 'Syncing', AppColors.primary),
                        const SizedBox(width: 8),
                        _statPill(context, '$approved',  'Approved',    AppColors.accent),
                        const SizedBox(width: 8),
                        _statPill(context, '$completed', 'Done',   AppColors.textDim),
                      ]);
                    }
                    final pendingUsers = userSnap.data?.docs.length ?? 0;
                    return Row(children: [
                      _statPill(context, '$pending',   'Events', AppColors.accentOrange),
                      const SizedBox(width: 8),
                      _statPill(context, '$pendingUsers', 'Seekers', AppColors.primary),
                      const SizedBox(width: 8),
                      _statPill(context, '$approved',  'Approved',    AppColors.accent),
                      const SizedBox(width: 8),
                      _statPill(context, '$completed', 'Done',   AppColors.textDim),
                    ]);
                  }
                );
              }),
          )),
          const SliverPadding(padding: EdgeInsets.only(top: 20)),

          // Navigation cards
          SliverToBoxAdapter(child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Actions',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              GridView.count(
                crossAxisCount: 2, shrinkWrap: true, childAspectRatio: 1.8,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10, mainAxisSpacing: 10,
                children: [
                  _navCard(context, '📋', 'Review Events',
                      'Approve or reject', AppColors.accentOrange,
                      () => context.push('/staff/review')),
                  _navCard(context, '📊', 'Reports',
                      'View stats & attendance', AppColors.primary,
                      () => context.push('/staff/reports')),
                  _navCard(context, '🔴', 'Live Events',
                      'Monitor ongoing events', AppColors.secondary,
                      () => context.push('/staff/live')),
                  _navCard(context, '👥', 'Participants',
                      'View all registrations', AppColors.accent,
                      () => context.push('/staff/directory')),
                  _navCard(context, '🎭', 'Manage Club',
                      'Review join requests', AppColors.accentOrange,
                      () => context.push('/staff/clubs')),
                ]),
            ]),
          )),

          // Forwarded events (need admin approval)
          SliverToBoxAdapter(child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 10),
            child: Row(children: [
              const Expanded(child: Text('⏳ Awaiting Your Review',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800))),
              GestureDetector(
                onTap: () => context.push('/staff/review'),
                child: const Text('View all',
                  style: TextStyle(fontSize: 12,
                      color: AppColors.primary, fontWeight: FontWeight.w700))),
            ]),
          )),

          StreamBuilder<QuerySnapshot>(
            stream: user?.assignedClub != null && user!.assignedClub!.isNotEmpty && user.assignedClub != 'Other'
                ? FirebaseFirestore.instance
                    .collection('events')
                    .where('status', isEqualTo: 'pending')
                    .where('clubName', isEqualTo: user.assignedClub)
                    .orderBy('createdAt', descending: true)
                    .limit(5)
                    .snapshots()
                : FirebaseFirestore.instance
                    .collection('events')
                    .where('status', isEqualTo: 'pending')
                    .where('organizerDepartment', isEqualTo: user?.department)
                    .orderBy('createdAt', descending: true)
                    .limit(5)
                    .snapshots(),
            builder: (ctx, snap) {
              final docs = snap.data?.docs ?? [];
              if (docs.isEmpty) {
                return const SliverToBoxAdapter(child: SizedBox.shrink());
              }
              return SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, i) => _PendingRow(doc: docs[i]),
                  childCount: docs.length));
            }),

          // Organizer requests
          SliverToBoxAdapter(child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 10),
            child: Row(children: [
              const Expanded(child: Text('🎖️ Organizer Requests',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800))),
              GestureDetector(
                onTap: () => context.push('/staff/clubs'),
                child: const Text('Manage',
                  style: TextStyle(fontSize: 12,
                      color: AppColors.primary, fontWeight: FontWeight.w700))),
            ]),
          )),

          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .where('role', isEqualTo: 'organizer')
                .where('isApproved', isEqualTo: false)
                .where('assignedClub', isEqualTo: user?.assignedClub)
                .orderBy('createdAt', descending: true)
                .limit(5)
                .snapshots(),
            builder: (ctx, snap) {
              if (snap.hasError) {
                return SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text('⚙️ Waiting for Firestore index...',
                      style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 11))));
              }
              final docs = snap.data?.docs ?? [];
              if (docs.isEmpty) {
                return SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                    child: Text('No pending organizers',
                      style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 12))));
              }
              return SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, i) => _PendingUserRow(doc: docs[i]),
                  childCount: docs.length));
            }),

          const SliverPadding(padding: EdgeInsets.only(bottom: 24)),
        ]),
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('Logout', style: TextStyle(fontWeight: FontWeight.w900)),
      content: const Text('Are you sure you want to sign out?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text('Cancel', style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color)),
        ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await context.read<AuthProvider>().signOut();
              if (context.mounted) context.go('/welcome');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.secondary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }

  Widget _statPill(BuildContext context, String num, String label, Color color) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.25))),
      child: Column(children: [
        Text(num, style: TextStyle(fontSize: 20,
            fontWeight: FontWeight.w900, color: color)),
        Text(label, style: TextStyle(
            fontSize: 9, color: Theme.of(context).textTheme.bodySmall?.color), textAlign: TextAlign.center),
      ])));

  Widget _navCard(BuildContext context, String icon, String title, String sub,
      Color color, VoidCallback onTap) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1))),
          child: Row(children: [
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10)),
              child: Center(child: Text(icon,
                  style: const TextStyle(fontSize: 16)))),
            const SizedBox(width: 10),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(title, style: const TextStyle(
                  fontSize: 11, fontWeight: FontWeight.w800)),
              Text(sub, style: TextStyle(
                  fontSize: 9, color: Theme.of(context).textTheme.bodySmall?.color)),
            ])),
          ])));
}

class _PendingRow extends StatelessWidget {
  final QueryDocumentSnapshot doc;
  const _PendingRow({required this.doc});

  @override
  Widget build(BuildContext context) {
    final d     = doc.data() as Map<String, dynamic>;
    final title = d['title'] ?? '';
    final org   = d['organizerName'] ?? '';
    final cat   = d['category'] ?? 'workshop';

    return Container(
      margin: const EdgeInsets.fromLTRB(24, 0, 24, 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: AppColors.accentOrange.withOpacity(0.2))),
      child: Row(children: [
        Container(
          width: 42, height: 42,
          decoration: BoxDecoration(
            color: AppColors.accentOrange.withOpacity(0.12),
            borderRadius: BorderRadius.circular(11)),
          child: Center(child: Text(
            AppHelpers.categoryIcon(cat),
            style: const TextStyle(fontSize: 20)))),
        const SizedBox(width: 12),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(
              fontSize: 12, fontWeight: FontWeight.w700),
              maxLines: 1, overflow: TextOverflow.ellipsis),
          Text(org, style: TextStyle(
              fontSize: 10, color: Theme.of(context).textTheme.bodySmall?.color)),
        ])),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 8),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10))),
          onPressed: () => context.push('/staff/review'),
          child: const Text('Review',
              style: TextStyle(fontSize: 11))),
      ]),
    );
  }
}

class _PendingUserRow extends StatelessWidget {
  final QueryDocumentSnapshot doc;
  const _PendingUserRow({required this.doc});

  @override
  Widget build(BuildContext context) {
    final d     = doc.data() as Map<String, dynamic>;
    final name  = d['name'] ?? '';
    final email = d['email'] ?? '';
    final dept  = d['department'] ?? '';

    return Container(
      margin: const EdgeInsets.fromLTRB(24, 0, 24, 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: AppColors.primary.withOpacity(0.2))),
      child: Row(children: [
        CircleAvatar(
          radius: 20,
          backgroundColor: AppColors.primary.withOpacity(0.1),
          child: Text(name.isNotEmpty ? name[0] : '?',
            style: const TextStyle(color: AppColors.primary,
                fontWeight: FontWeight.bold, fontSize: 16)),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name, style: const TextStyle(
              fontSize: 12, fontWeight: FontWeight.w700),
              maxLines: 1, overflow: TextOverflow.ellipsis),
          Text(dept, style: TextStyle(
              fontSize: 10, color: Theme.of(context).textTheme.bodySmall?.color)),
        ])),
        Row(children: [
          IconButton(
            icon: const Icon(Icons.check_circle_outline, color: AppColors.accent, size: 22),
            onPressed: () => context.read<AuthProvider>().updateUserApproval(doc.id, true),
          ),
          IconButton(
            icon: const Icon(Icons.cancel_outlined, color: AppColors.secondary, size: 22),
            onPressed: () => context.read<AuthProvider>().updateUserApproval(doc.id, false),
          ),
        ]),
      ]),
    );
  }
}
