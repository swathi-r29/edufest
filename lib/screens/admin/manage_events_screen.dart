// ============================================================
// SCREEN: AdminManageEventsScreen
// ROLE  : Admin (Final Approval Authority)
// FLOW  : All events, 5 tabs, approve/reject with reason
// ============================================================
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../utils/helpers.dart';
import '../../utils/theme.dart';

class AdminManageEventsScreen extends StatefulWidget {
  const AdminManageEventsScreen({super.key});

  @override State<AdminManageEventsScreen> createState() =>
      _AdminManageEventsScreenState();
}

class _AdminManageEventsScreenState extends State<AdminManageEventsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;

  @override
  void initState() { super.initState(); _tab = TabController(length: 5, vsync: this); }

  @override
  void dispose() { _tab.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('All Events'),
        bottom: TabBar(
          controller: _tab,
          isScrollable: true,
          labelColor: AppColors.secondary,
          unselectedLabelColor: Theme.of(context).textTheme.bodySmall?.color,
          indicatorColor: AppColors.secondary,
          labelStyle: const TextStyle(
              fontWeight: FontWeight.w700, fontSize: 11),
          tabs: const [
            Tab(text: '⏳ Pending'),
            Tab(text: '👩 Staff Rev.'),
            Tab(text: '✅ Approved'),
            Tab(text: '✗ Rejected'),
            Tab(text: '🏁 Done'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tab,
        children: [
          _AdminEventList(statusFilter: ['pending'],        canAct: true),
          _AdminEventList(statusFilter: ['staffReviewed'],  canAct: true, highlight: true),
          _AdminEventList(statusFilter: ['approved','live'],canAct: false),
          _AdminEventList(statusFilter: ['rejected'],       canAct: true),
          _AdminEventList(statusFilter: ['completed'],      canAct: false),
        ],
      ),
    );
  }
}

class _AdminEventList extends StatelessWidget {
  final List<String> statusFilter;
  final bool canAct;
  final bool highlight;
  const _AdminEventList({
    required this.statusFilter,
    required this.canAct,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('events')
          .where('status', whereIn: statusFilter)
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (ctx, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) {
          return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('📋', style: TextStyle(fontSize: 44)),
            const SizedBox(height: 12),
            Text('No ${statusFilter.first} events',
              style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color,
                  fontSize: 15, fontWeight: FontWeight.w700)),
          ]));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (_, i) => _AdminEventCard(
              doc: docs[i], canAct: canAct, highlight: highlight));
      },
    );
  }
}

class _AdminEventCard extends StatefulWidget {
  final QueryDocumentSnapshot doc;
  final bool canAct;
  final bool highlight;
  const _AdminEventCard({required this.doc, required this.canAct,
      this.highlight = false});

  @override State<_AdminEventCard> createState() => _AdminEventCardState();
}

class _AdminEventCardState extends State<_AdminEventCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final d = widget.doc.data() as Map<String, dynamic>;
    final title    = d['title'] ?? '';
    final org      = d['organizerName'] ?? '';
    final club     = d['clubName'] ?? '';
    final cat      = d['category'] ?? 'workshop';
    final venue    = d['venue'] ?? '';
    final desc     = d['description'] ?? '';
    final rules    = d['rules'] ?? '';
    final isPaid   = d['isPaid'] ?? false;
    final fee      = (d['fee'] ?? 0).toDouble();
    final status   = d['status'] ?? 'pending';
    final fwdStaff = d['forwardedByStaff'] ?? false;
    final maxP     = d['maxParticipants'] ?? 100;
    final regCount = d['registeredCount'] ?? 0;

    DateTime? date;
    if (d['eventDate'] != null) {
      date = (d['eventDate'] as Timestamp).toDate();
    }

    final borderColor = widget.highlight
        ? AppColors.accentOrange.withOpacity(0.5)
        : AppColors.surface3;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
        boxShadow: widget.highlight ? [
          BoxShadow(color: AppColors.accentOrange.withOpacity(0.1),
              blurRadius: 12)
        ] : null),
      child: Column(children: [
        // Header (tappable to expand)
        InkWell(
          onTap: () => setState(() => _expanded = !_expanded),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                width: 50, height: 50,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.secondary]),
                  borderRadius: BorderRadius.circular(13)),
                child: Center(child: Text(
                  AppHelpers.categoryIcon(cat),
                  style: const TextStyle(fontSize: 22)))),
              const SizedBox(width: 12),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w800),
                    maxLines: 2, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text('$org${club.isNotEmpty ? ' · $club' : ''}',
                  style: TextStyle(
                      fontSize: 10, color: Theme.of(context).textTheme.bodySmall?.color)),
                if (date != null) ...[
                  const SizedBox(height: 2),
                  Text('📅 ${AppHelpers.formatDate(date)}  📍 $venue',
                    style: TextStyle(
                        fontSize: 10, color: Theme.of(context).textTheme.bodySmall?.color),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
                const SizedBox(height: 6),
                Wrap(spacing: 6, runSpacing: 4, children: [
                  _tag(cat.toUpperCase(),
                      AppHelpers.categoryColor(cat)),
                  _tag(isPaid
                      ? '₹${fee.toInt()}' : 'FREE',
                      isPaid ? AppColors.accentOrange : AppColors.accent),
                  _tag('👥 $regCount/$maxP', AppColors.primary),
                  if (fwdStaff)
                    _tag('✓ Staff Review', AppColors.accentOrange),
                ]),
              ])),
              Column(children: [
                _statusDot(status),
                const SizedBox(height: 4),
                Icon(_expanded
                    ? Icons.expand_less : Icons.expand_more,
                    color: Theme.of(context).textTheme.bodySmall?.color, size: 16),
              ]),
            ]),
          ),
        ),

        // Expanded: description + rules
        if (_expanded) Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Divider(),
            const SizedBox(height: 8),
            if (desc.isNotEmpty) ...[
              const Text('Description',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(desc, style: TextStyle(
                  fontSize: 11, color: Theme.of(context).textTheme.bodySmall?.color, height: 1.6)),
              const SizedBox(height: 10),
            ],
            if (rules.isNotEmpty) ...[
              const Text('Rules',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(rules, style: TextStyle(
                  fontSize: 11, color: Theme.of(context).textTheme.bodySmall?.color, height: 1.6)),
            ],
          ]),
        ),

        // Action buttons
        if (widget.canAct && status != 'completed')
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: Row(children: [
              Expanded(child: _actionBtn('✓ Approve', AppColors.accent,
                  () => _approve(context))),
              const SizedBox(width: 8),
              Expanded(child: _actionBtn('✗ Reject', AppColors.secondary,
                  () => _rejectDialog(context))),
            ]),
          ),
      ]),
    );
  }

  Future<void> _approve(BuildContext ctx) async {
    await FirebaseFirestore.instance
        .collection('events').doc(widget.doc.id)
        .update({'status': 'approved'});
    if (ctx.mounted) AppHelpers.showSnackBar(ctx, '✅ Event approved!');
  }

  void _rejectDialog(BuildContext ctx) {
    final ctrl = TextEditingController();
    showDialog(
      context: ctx,
      builder: (_) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: const Text('Reject Event',
            style: TextStyle(fontWeight: FontWeight.w800)),
        content: TextField(
          controller: ctrl, maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Reason for rejection...'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.secondary),
            onPressed: () {
              FirebaseFirestore.instance
                  .collection('events').doc(widget.doc.id)
                  .update({
                'status': 'rejected',
                'rejectionReason': ctrl.text.trim(),
              });
              Navigator.pop(ctx);
              AppHelpers.showSnackBar(ctx, 'Event rejected');
            },
            child: const Text('Reject')),
        ],
      ),
    );
  }

  Widget _tag(String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
    decoration: BoxDecoration(
      color: color.withOpacity(0.12),
      borderRadius: BorderRadius.circular(5)),
    child: Text(text, style: TextStyle(
        fontSize: 9, fontWeight: FontWeight.w800, color: color)));

  Widget _statusDot(String status) {
    final color = switch (status) {
      'approved'      => AppColors.accent,
      'rejected'      => AppColors.secondary,
      'staffReviewed' => AppColors.accentOrange,
      'live'          => AppColors.secondary,
      'completed'     => AppColors.textDim,
      _               => AppColors.primary,
    };
    return Container(
      width: 10, height: 10,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color,
          boxShadow: [BoxShadow(color: color.withOpacity(0.5),
              blurRadius: 6)]));
  }

  Widget _actionBtn(String label, Color color, VoidCallback onTap) =>
      ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: color.withOpacity(0.12),
          foregroundColor: color, elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(color: color.withOpacity(0.35))),
        ),
        onPressed: onTap,
        child: Text(label,
            style: const TextStyle(
                fontSize: 12, fontWeight: FontWeight.w800)));
}
