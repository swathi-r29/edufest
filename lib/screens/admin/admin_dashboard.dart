import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../providers/auth_provider.dart';
import '../../utils/theme.dart';
import '../../utils/helpers.dart';

class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key});

  @override
  Widget build(BuildContext context) {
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
                            color: AppColors.secondary.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(100),
                            border: Border.all(color: AppColors.secondary.withOpacity(0.3))),
                          child: const Text('⚙️  ADMIN PANEL',
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800,
                                color: AppColors.secondary, letterSpacing: 1.5))),
                        const SizedBox(height: 10),
                        const Text('System Overview',
                          style: TextStyle(fontSize: 22,
                              fontWeight: FontWeight.w900, letterSpacing: -0.5)),
                        const SizedBox(height: 4),
                        Text('College Event Management Dashboard',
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

          // Live stats from Firestore
          SliverToBoxAdapter(child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('events').snapshots(),
              builder: (ctx, evSnap) {
                return StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('users').snapshots(),
                  builder: (ctx2, usSnap) {
                    final events = evSnap.data?.docs ?? [];
                    final users  = usSnap.data?.docs ?? [];

                    final pending  = events.where((d) =>
                        (d.data() as Map)['status'] == 'pending').length;
                    final approved = events.where((d) =>
                        ['approved','live'].contains(
                            (d.data() as Map)['status'])).length;
                    final students = users.where((d) =>
                        (d.data() as Map)['role'] == 'student').length;
                    final totalReg = events.fold(0, (s, d) =>
                        s + ((d.data() as Map)['registeredCount'] ?? 0) as int);

                    return GridView.count(
                      crossAxisCount: 2, shrinkWrap: true, childAspectRatio: 1.5,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 10, mainAxisSpacing: 10,
                      children: [
                        _kpi(context, '$students', 'Students',    AppColors.primary,     Icons.school_rounded),
                        _kpi(context, '$approved', 'Live Events', AppColors.accent,      Icons.event_available_rounded),
                        _kpi(context, '$pending',  'Pending',     AppColors.accentOrange,Icons.pending_actions_rounded),
                        _kpi(context, '$totalReg', 'Registrations',AppColors.secondary,  Icons.how_to_reg_rounded),
                      ]);
                  });
              }),
          )),

          // Quick nav
          SliverToBoxAdapter(child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Admin Actions',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              GridView.count(
                crossAxisCount: 3, shrinkWrap: true, childAspectRatio: 1.1,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10, mainAxisSpacing: 10,
                children: [
                  _navBtn(context, '📋', 'Events',    AppColors.primary,
                      () => context.push('/admin/events')),
                  _navBtn(context, '👥', 'Users',     AppColors.accent,
                      () => context.push('/admin/users')),
                  _navBtn(context, '💰', 'Payments',  AppColors.accentOrange,
                      () => context.push('/admin/payments')),
                  _navBtn(context, '📊', 'Analytics', AppColors.secondary,
                      () => context.push('/admin/analytics')),
                  _navBtn(context, '📢', 'Announce',  AppColors.primary,
                      () => context.push('/admin/announce')),
                  _navBtn(context, '🏆', 'Leaderboard',AppColors.accentOrange,
                      () => context.push('/admin/leaderboard')),
                ]),
            ]),
          )),

          // Pending events for quick approval
          SliverToBoxAdapter(child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
            child: Row(children: [
              const Expanded(child: Text('⏳ Pending Approval',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800))),
              GestureDetector(
                onTap: () => context.push('/admin/events'),
                child: const Text('View all',
                  style: TextStyle(fontSize: 12,
                      color: AppColors.primary, fontWeight: FontWeight.w700))),
            ]),
          )),

          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('events')
                .where('status', whereIn: ['pending','staffReviewed'])
                .orderBy('createdAt', descending: true)
                .limit(5)
                .snapshots(),
            builder: (ctx, snap) {
              final docs = snap.data?.docs ?? [];
              if (docs.isEmpty) {
                return const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: Text('✅ No pending events!',
                      style: TextStyle(color: AppColors.accent,
                          fontWeight: FontWeight.w700)))));
              }
              return SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, i) => _PendingCard(doc: docs[i]),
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

  Widget _kpi(BuildContext context, String val, String label, Color color, IconData icon) =>
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(width: 34, height: 34,
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: color, size: 18)),
          const Spacer(),
          Text(val, style: TextStyle(fontSize: 22,
              fontWeight: FontWeight.w900, color: color)),
          Text(label, style: TextStyle(
              fontSize: 10, color: Theme.of(context).textTheme.bodySmall?.color)),
        ]));

  Widget _navBtn(BuildContext context, String icon, String label, Color color, VoidCallback onTap) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1))),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12)),
              child: Center(child: Text(icon,
                  style: const TextStyle(fontSize: 18)))),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(
                fontSize: 10, fontWeight: FontWeight.w700)),
          ])));
}

class _PendingCard extends StatelessWidget {
  final QueryDocumentSnapshot doc;
  const _PendingCard({required this.doc});

  @override
  Widget build(BuildContext context) {
    final d     = doc.data() as Map<String, dynamic>;
    final title = d['title'] ?? '';
    final org   = d['organizerName'] ?? '';
    final cat   = d['category'] ?? 'workshop';
    final fwd   = d['forwardedByStaff'] ?? false;

    return Container(
      margin: const EdgeInsets.fromLTRB(24, 0, 24, 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: fwd
            ? AppColors.accentOrange.withOpacity(0.05) : Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: fwd
              ? AppColors.accentOrange.withOpacity(0.4) : Theme.of(context).dividerColor.withOpacity(0.1))),
      child: Row(children: [
        Container(
          width: 44, height: 44,
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.12),
            borderRadius: BorderRadius.circular(12)),
          child: Center(child: Text(
            AppHelpers.categoryIcon(cat),
            style: const TextStyle(fontSize: 20)))),
        const SizedBox(width: 12),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(title, style: const TextStyle(
                fontSize: 13, fontWeight: FontWeight.w700),
                maxLines: 1, overflow: TextOverflow.ellipsis)),
            if (fwd)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.accentOrange.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(6)),
                child: const Text('✓ Staff', style: TextStyle(
                    fontSize: 9, fontWeight: FontWeight.w800,
                    color: AppColors.accentOrange))),
          ]),
          Text(org, style: TextStyle(
              fontSize: 10, color: Theme.of(context).textTheme.bodySmall?.color)),
        ])),
        const SizedBox(width: 8),
        _btn('✓', AppColors.accent, () => _approve(doc.id)),
        const SizedBox(width: 6),
        _btn('✗', AppColors.secondary, () => _reject(doc.id)),
      ]),
    );
  }

  Future<void> _approve(String id) => FirebaseFirestore.instance
      .collection('events').doc(id).update({'status': 'approved'});

  Future<void> _reject(String id) => FirebaseFirestore.instance
      .collection('events').doc(id).update({'status': 'rejected'});

  Widget _btn(String label, Color color, VoidCallback onTap) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          width: 34, height: 34,
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withOpacity(0.3))),
          child: Center(child: Text(label,
            style: TextStyle(color: color,
                fontWeight: FontWeight.w900, fontSize: 14)))));
}
