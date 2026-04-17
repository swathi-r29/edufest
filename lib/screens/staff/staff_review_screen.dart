// ============================================================
// SCREEN: StaffReviewScreen
// ROLE  : Staff
// FLOW  : Review pending events → approve / reject / forward
// ============================================================
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../models/event_model.dart';
import '../../providers/auth_provider.dart';
import '../../utils/helpers.dart';
import '../../utils/theme.dart';

class StaffReviewScreen extends StatefulWidget {
  const StaffReviewScreen({super.key});
  @override State<StaffReviewScreen> createState() => _StaffReviewScreenState();
}

class _StaffReviewScreenState extends State<StaffReviewScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() { _tab.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Event Review 📋'),
        bottom: TabBar(
          controller: _tab,
          labelColor: AppColors.accentOrange,
          unselectedLabelColor: Theme.of(context).textTheme.bodySmall?.color,
          indicatorColor: AppColors.accentOrange,
          tabs: const [
            Tab(text: '⏳ Pending Review'),
            Tab(text: '✅ Processed'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tab,
        children: [
          _EventReviewList(
              statusFilter: ['pending'],
              showActions: true,
              department: user?.department ?? '',
              assignedClub: user?.assignedClub),
          _EventReviewList(
              statusFilter: ['approved', 'rejected'],
              showActions: false,
              department: user?.department ?? '',
              assignedClub: user?.assignedClub),
        ],
      ),
    );
  }
}

class _EventReviewList extends StatelessWidget {

  final List<String> statusFilter;
  final bool showActions;
  final String department;
  final String? assignedClub;
  const _EventReviewList({
    required this.statusFilter,
    required this.showActions,
    required this.department,
    this.assignedClub,
  });

  @override
  Widget build(BuildContext context) {
    Query<Map<String, dynamic>> query = FirebaseFirestore.instance
        .collection('events')
        .where('status', whereIn: statusFilter);

    if (assignedClub != null && assignedClub!.isNotEmpty && assignedClub != 'Other') {
      query = query.where('clubName', isEqualTo: assignedClub);
    } else if (department.isNotEmpty) {
      query = query.where('organizerDepartment', isEqualTo: department);
    }

    // Always sort by newest
    query = query.orderBy('createdAt', descending: true);

    return StreamBuilder<QuerySnapshot>(
      stream: query.snapshots(),
      builder: (ctx, snap) {
        if (snap.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text('❌ Firestore Error: ${snap.error}',
                style: const TextStyle(color: Colors.red, fontSize: 13),
                textAlign: TextAlign.center),
            ),
          );
        }
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) {
          return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(showActions ? '🎉' : '📋',
                style: const TextStyle(fontSize: 48)),
            const SizedBox(height: 12),
            Text(showActions ? 'All caught up!' : 'Nothing here yet',
                style: TextStyle(
                    color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 16,
                    fontWeight: FontWeight.w700)),
          ]));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (_, i) => _ReviewCard(
              doc: docs[i], showActions: showActions),
        );
      },
    );
  }
}

class _ReviewCard extends StatefulWidget {
  final QueryDocumentSnapshot doc;
  final bool showActions;
  const _ReviewCard({required this.doc, required this.showActions});

  @override State<_ReviewCard> createState() => _ReviewCardState();
}

class _ReviewCardState extends State<_ReviewCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final d      = widget.doc.data() as Map<String, dynamic>;
    final title  = d['title'] ?? '';
    final org    = d['organizerName'] ?? '';
    final cat    = d['category'] ?? 'workshop';
    final desc   = d['description'] ?? '';
    final rules  = d['rules'] ?? '';
    final venue  = d['venue'] ?? '';
    final status = d['status'] ?? 'pending';
    final clubName = d['clubName'] ?? ''; // Added
    final forwarded = d['forwardedByStaff'] ?? false;

    DateTime? eventDate;
    if (d['eventDate'] != null) {
      eventDate = (d['eventDate'] as Timestamp).toDate();
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: status == 'pending'
              ? AppColors.accentOrange.withOpacity(0.4)
              : status == 'approved'
                  ? AppColors.accent.withOpacity(0.3)
                  : AppColors.secondary.withOpacity(0.3))),
      child: Column(children: [
        // Header
        InkWell(
          onTap: () => setState(() => _expanded = !_expanded),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Container(
                width: 48, height: 48,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [AppColors.primary, AppColors.secondary]),
                  borderRadius: BorderRadius.circular(12)),
                child: Center(child: Text(
                    AppHelpers.categoryIcon(cat),
                    style: const TextStyle(fontSize: 22)))),
              const SizedBox(width: 12),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w800),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text('$org · ${cat.toUpperCase()}',
                    style: TextStyle(
                        fontSize: 10, color: Theme.of(context).textTheme.bodySmall?.color)),
                if (eventDate != null) ...[
                  const SizedBox(height: 2),
                   Text('📅 ${AppHelpers.formatDate(eventDate)}  '
                       '📍 $venue',
                      style: TextStyle(
                          fontSize: 10, color: Theme.of(context).textTheme.bodySmall?.color),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ])),
              Column(children: [
                _statusBadge(status),
                if (forwarded) ...[
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(4)),
                    child: const Text('→ Admin',
                      style: TextStyle(fontSize: 8,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700))),
                ],
                Icon(_expanded
                    ? Icons.expand_less : Icons.expand_more,
                    color: Theme.of(context).textTheme.bodySmall?.color, size: 18),
              ]),
            ]),
          ),
        ),

        // Assigned Club Badge (if not in charge)
        _inChargeCheck(context, clubName, status),

        // Expanded details
        if (_expanded) Container(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Divider(),
            const SizedBox(height: 8),
            const Text('Description', style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(desc.isEmpty ? 'No description provided.' : desc,
                style: TextStyle(
                    fontSize: 12, color: Theme.of(context).textTheme.bodySmall?.color, height: 1.6)),
            if (rules.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text('Rules & Guidelines', style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(rules, style: TextStyle(
                  fontSize: 12, color: Theme.of(context).textTheme.bodySmall?.color, height: 1.6)),
            ],
          ]),
        ),

        // Actions (staff only for pending and in-charge)
        if (widget.showActions && status == 'pending' && _isUserInCharge(context, clubName))
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: Row(children: [
              Expanded(child: _actionButton('✓ Approve',
                  AppColors.accent, () => _approve(context))),
              const SizedBox(width: 8),
              Expanded(child: _actionButton('→ Forward',
                  AppColors.primary, () => _forward(context))),
              const SizedBox(width: 8),
              Expanded(child: _actionButton('✗ Reject',
                  AppColors.secondary, () => _showRejectDialog(context))),
            ]),
          ),
      ]),
    );
  }

  bool _isUserInCharge(BuildContext context, String eventClub) {
    final user = context.read<AuthProvider>().user;
    if (user == null) return false;
    if (user.isAdmin) return true;
    
    // If staff has a specific club, they must match it
    if (user.assignedClub != null && user.assignedClub != '' && user.assignedClub != 'Other') {
      return user.assignedClub!.trim().toLowerCase() == eventClub.trim().toLowerCase();
    }
    
    // Otherwise, they are in charge of their department's events
    // (Note: This assumes we trust the filtering logic to only show relevant department events)
    return true; 
  }

  Widget _inChargeCheck(BuildContext context, String eventClub, String status) {
    if (status != 'pending' || !widget.showActions) return const SizedBox.shrink();
    
    final isInCharge = _isUserInCharge(context, eventClub);
    if (isInCharge) return const SizedBox.shrink();

    final user = context.read<AuthProvider>().user;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1))),
      child: Row(children: [
        Icon(Icons.info_outline, color: Theme.of(context).textTheme.bodySmall?.color, size: 16),
        const SizedBox(width: 8),
        Expanded(child: Text(
          'View Only. Only staff assigned to "$eventClub" can approve.',
          style: TextStyle(fontSize: 10, color: Theme.of(context).textTheme.bodySmall?.color))),
      ]),
    );
  }

  Future<void> _approve(BuildContext ctx) async {
    await FirebaseFirestore.instance
        .collection('events').doc(widget.doc.id)
        .update({'status': 'approved'});
    if (ctx.mounted) AppHelpers.showSnackBar(ctx, '✅ Event approved!');
  }

  Future<void> _forward(BuildContext ctx) async {
    await FirebaseFirestore.instance
        .collection('events').doc(widget.doc.id)
        .update({'forwardedByStaff': true});
    if (ctx.mounted) AppHelpers.showSnackBar(ctx, '→ Forwarded to Admin');
  }

  void _showRejectDialog(BuildContext ctx) {
    final ctrl = TextEditingController();
    showDialog(
      context: ctx,
      builder: (_) => AlertDialog(
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: const Text('Reject Event', style: TextStyle(fontWeight: FontWeight.w800)),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('Provide a reason for rejection:',
            style: TextStyle(fontSize: 13, color: Theme.of(context).textTheme.bodySmall?.color)),
          const SizedBox(height: 12),
          TextField(controller: ctrl, maxLines: 3,
              decoration: const InputDecoration(
                  hintText: 'e.g. Incomplete information, date conflict...')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.secondary),
            onPressed: () async {
              await FirebaseFirestore.instance
                  .collection('events').doc(widget.doc.id)
                  .update({
                'status': 'rejected',
                'rejectionReason': ctrl.text.trim(),
              });
              if (ctx.mounted) {
                Navigator.pop(ctx);
                AppHelpers.showSnackBar(ctx, '✗ Event rejected');
              }
            },
            child: const Text('Reject'),
          ),
        ],
      ),
    );
  }

  Widget _statusBadge(String status) {
    final map = {
      'pending':  [AppColors.accentOrange, '⏳ Pending'],
      'approved': [AppColors.accent,       '✅ Approved'],
      'rejected': [AppColors.secondary,    '✗ Rejected'],
    };
    final d = map[status] ?? [AppColors.textDim, status];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: AppColors.primary.withOpacity(0.2))),
      child: Text(d[1] as String,
          style: TextStyle(fontSize: 9,
              fontWeight: FontWeight.w800, color: d[0] as Color)),
    );
  }

  Widget _actionButton(String label, Color color, VoidCallback onTap) =>
      ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: color.withOpacity(0.12),
          foregroundColor: color, elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(color: color.withOpacity(0.35))),
        ),
        onPressed: onTap,
        child: Text(label,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
      );
}
