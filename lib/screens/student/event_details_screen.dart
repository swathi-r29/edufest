// ============================================================
// SCREEN: EventDetailsScreen
// ROLE  : Student
// Shows: Full event info, countdown, rules, organizer, register
// ============================================================
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../providers/auth_provider.dart';
import '../../providers/event_provider.dart';
import '../../models/event_model.dart';
import '../../models/user_model.dart';
import '../../widgets/countdown_timer.dart';
import '../../utils/helpers.dart';
import '../../utils/theme.dart';

class EventDetailsScreen extends StatefulWidget {
  final String eventId;
  const EventDetailsScreen({super.key, required this.eventId});

  @override State<EventDetailsScreen> createState() => _EventDetailsScreenState();
}

class _EventDetailsScreenState extends State<EventDetailsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  bool _isRegistered = false;
  bool _loadingReg   = false;
  String? _myRegId;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  Future<void> _init() async {
    final prov = context.read<EventProvider>();
    await prov.loadEvent(widget.eventId);
    final uid = context.read<AuthProvider>().user?.uid;
    if (uid != null) {
      final reg = await prov.getMyRegistration(uid, widget.eventId);
      if (mounted) {
        setState(() {
          _isRegistered = reg != null && reg.status.name != 'cancelled';
          _myRegId = reg?.id;
        });
      }
    }
  }

  @override
  void dispose() { _tab.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final event = context.watch<EventProvider>().selectedEvent;
    final user  = context.watch<AuthProvider>().user;

    if (event == null) return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Center(child: CircularProgressIndicator()));

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Stack(children: [
        CustomScrollView(slivers: [
          _buildHero(event),
          SliverToBoxAdapter(child: _buildContent(event)),
        ]),
        _buildBottomBar(event, user),
      ]),
    );
  }

  Widget _buildHero(EventModel event) {
    final catColor = AppHelpers.categoryColor(event.category.name);
    return SliverAppBar(
      expandedHeight: 260,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      pinned: true,
      leading: IconButton(
        icon: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.black45, borderRadius: BorderRadius.circular(10)),
          child: const Icon(Icons.arrow_back_rounded, size: 20)),
        onPressed: () => context.pop(),
      ),
      actions: [
        IconButton(
          icon: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.black45, borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.chat_bubble_outline_rounded, size: 20)),
          onPressed: () => context.push(
            '/student/chat/${event.id}', extra: event.title),
        ),
        IconButton(
          icon: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.black45, borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.share_outlined, size: 20)),
          onPressed: () {},
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(fit: StackFit.expand, children: [
          event.posterUrl != null
              ? CachedNetworkImage(
                  imageUrl: event.posterUrl!, fit: BoxFit.cover)
              : Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [
                      catColor.withOpacity(0.5), Theme.of(context).scaffoldBackgroundColor])),
                  child: Center(child: Text(
                    AppHelpers.categoryIcon(event.category.name),
                    style: const TextStyle(fontSize: 80)))),
          Container(decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter, end: Alignment.bottomCenter,
              colors: [Colors.transparent, Theme.of(context).scaffoldBackgroundColor],
              stops: const [0.4, 1.0]))),
        ]),
      ),
    );
  }

  Widget _buildContent(EventModel event) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 110),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

        // Category + status row
        Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppHelpers.categoryColor(event.category.name)
                  .withOpacity(0.15),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                  color: AppHelpers.categoryColor(event.category.name)
                      .withOpacity(0.4))),
            child: Text(event.category.name.toUpperCase(),
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800,
                  color: AppHelpers.categoryColor(event.category.name),
                  letterSpacing: 1.5)),
          ),
          const SizedBox(width: 8),
          if (event.isLive)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.secondary.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8)),
              child: const Row(children: [
                Icon(Icons.circle, size: 8, color: AppColors.secondary),
                SizedBox(width: 4),
                Text('LIVE', style: TextStyle(
                    fontSize: 10, fontWeight: FontWeight.w900,
                    color: AppColors.secondary, letterSpacing: 1.5)),
              ])),
          if (event.isClubOnly) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.accentOrange.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.accentOrange.withOpacity(0.4))),
              child: const Row(children: [
                Icon(Icons.lock_person_rounded, size: 10, color: AppColors.accentOrange),
                SizedBox(width: 4),
                Text('CLUB ONLY', style: TextStyle(
                    fontSize: 10, fontWeight: FontWeight.w900,
                    color: AppColors.accentOrange, letterSpacing: 1)),
              ])),
          ],
          const Spacer(),
          if (event.isPaid)
            Text(AppHelpers.formatCurrency(event.fee),
              style: const TextStyle(
                  fontSize: 20, fontWeight: FontWeight.w900,
                  color: AppColors.accentOrange))
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.accent.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8)),
              child: const Text('FREE', style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w900,
                  color: AppColors.accent))),
        ]),
        const SizedBox(height: 12),

        // Title
        Text(event.title, style: const TextStyle(
            fontSize: 22, fontWeight: FontWeight.w900,
            letterSpacing: -0.5, height: 1.2)),
        const SizedBox(height: 12),

        // Seats progress
        if (event.maxParticipants > 0) ...[
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('Seats: ${event.seatsLeft} left / ${event.maxParticipants}',
                style: TextStyle(fontSize: 11, color: Theme.of(context).textTheme.bodySmall?.color)),
            Text('${event.registeredCount} registered',
                style: const TextStyle(
                    fontSize: 11, color: AppColors.textDim)),
          ]),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: event.maxParticipants > 0
                  ? event.registeredCount / event.maxParticipants : 0,
              minHeight: 5,
              backgroundColor: Theme.of(context).dividerColor.withOpacity(0.05),
              color: event.isFull ? AppColors.secondary : Theme.of(context).colorScheme.primary)),
          const SizedBox(height: 16),
        ],

        // Meta grid
        GridView.count(
          crossAxisCount: 2, shrinkWrap: true,
          childAspectRatio: 3.2,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 10, mainAxisSpacing: 10,
          children: [
            _metaItem('📅', 'Date',
                AppHelpers.formatDate(event.eventDate), AppColors.primary),
            _metaItem('⏰', 'Time',
                AppHelpers.formatTime(event.eventDate), AppColors.accent),
            _metaItem('📍', 'Venue', event.venue, AppColors.secondary),
            _metaItem('🏛', 'Club',
                event.clubName.isEmpty ? event.organizerName : event.clubName,
                AppColors.accentOrange),
          ],
        ),
        const SizedBox(height: 16),

        // Registration deadline
        if (event.registrationDeadline.isAfter(DateTime.now()))
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.accentOrange.withOpacity(0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                  color: AppColors.accentOrange.withOpacity(0.25))),
            child: Row(children: [
              const Icon(Icons.schedule_rounded,
                  color: AppColors.accentOrange, size: 16),
              const SizedBox(width: 8),
              Text('Registration closes: '
                   '${AppHelpers.formatDate(event.registrationDeadline)}',
                style: const TextStyle(
                    fontSize: 11, color: AppColors.accentOrange,
                    fontWeight: FontWeight.w600)),
            ]),
          ),

        const SizedBox(height: 16),

        // Countdown
        if (event.isUpcoming) CountdownTimer(eventDate: event.eventDate),
        const SizedBox(height: 20),

        // Organizer card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1))),
          child: Row(children: [
            Container(
              width: 46, height: 46,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, AppColors.secondary]),
                borderRadius: BorderRadius.circular(12)),
              child: Center(child: Text(
                AppHelpers.categoryIcon(event.category.name),
                style: const TextStyle(fontSize: 20)))),
            const SizedBox(width: 12),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(event.organizerName, style: const TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w800)),
              Text(event.clubName.isEmpty
                  ? 'Organizer' : event.clubName,
                style: const TextStyle(
                    fontSize: 11, color: AppColors.textDim)),
              if (event.ratingCount > 0)
                Row(children: [
                  const Icon(Icons.star_rounded, size: 12,
                      color: AppColors.accentOrange),
                  const SizedBox(width: 3),
                  Text('${event.rating.toStringAsFixed(1)} '
                      '(${event.ratingCount} reviews)',
                    style: const TextStyle(
                        fontSize: 10, color: AppColors.textMuted)),
                ]),
            ])),
            GestureDetector(
              onTap: () => context.push(
                  '/student/chat/${event.id}', extra: event.title),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: AppColors.primary.withOpacity(0.3))),
                child: const Row(children: [
                  Icon(Icons.chat_outlined,
                      color: AppColors.primary, size: 14),
                  SizedBox(width: 4),
                  Text('Ask', style: TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w700,
                      color: AppColors.primary)),
                ]))),
          ]),
        ),
        const SizedBox(height: 20),

        // Tabbed content: About | Rules | Reviews
        Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1))),
          child: Column(children: [
            TabBar(
              controller: _tab,
              labelColor: AppColors.primary,
              unselectedLabelColor: AppColors.textDim,
              indicatorColor: AppColors.primary,
              labelStyle: const TextStyle(
                  fontWeight: FontWeight.w700, fontSize: 12),
              tabs: const [
                Tab(text: 'About'),
                Tab(text: 'Rules'),
                Tab(text: 'Reviews'),
              ],
            ),
            SizedBox(
              height: 180,
              child: TabBarView(
                controller: _tab,
                children: [
                  // About
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: SingleChildScrollView(
                      child: Text(
                        event.description.isEmpty
                            ? 'No description provided.'
                            : event.description,
                        style: const TextStyle(
                            fontSize: 13, color: AppColors.textMuted,
                            height: 1.7)),
                    ),
                  ),
                  // Rules
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: SingleChildScrollView(
                      child: Text(
                        event.rules.isEmpty
                            ? 'No specific rules mentioned.'
                            : event.rules,
                        style: const TextStyle(
                            fontSize: 13, color: AppColors.textMuted,
                            height: 1.7)),
                    ),
                  ),
                  // Reviews
                  Center(
                    child: event.ratingCount == 0
                        ? const Text('No reviews yet.',
                            style: TextStyle(color: AppColors.textDim))
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                            Text(event.rating.toStringAsFixed(1),
                              style: const TextStyle(
                                  fontSize: 36, fontWeight: FontWeight.w900,
                                  color: AppColors.accentOrange)),
                            const Icon(Icons.star_rounded, size: 20,
                                color: AppColors.accentOrange),
                            Text('Based on ${event.ratingCount} reviews',
                              style: const TextStyle(
                                  fontSize: 11, color: AppColors.textDim)),
                          ]),
                  ),
                ],
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _buildBottomBar(EventModel event, UserModel? user) => Positioned(
    bottom: 0, left: 0, right: 0,
    child: Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [Colors.transparent, Theme.of(context).scaffoldBackgroundColor.withOpacity(0.98)])),
      child: _shouldShowStaffActions(event, user)
          ? _buildStaffActions(event)
          : Row(children: [
              if (_isRegistered && _myRegId != null) ...[
                Expanded(
                    child: ElevatedButton.icon(
                  icon: const Icon(Icons.qr_code_2_rounded),
                  label: const Text('View Ticket'),
                  onPressed: () => context.push('/student/ticket/$_myRegId'),
                )),
                const SizedBox(width: 10),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                      foregroundColor: Theme.of(context).textTheme.bodySmall?.color,
                      side: BorderSide(color: Theme.of(context).dividerColor.withOpacity(0.1)),
                      padding: const EdgeInsets.symmetric(
                          vertical: 16, horizontal: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14))),
                  onPressed: () =>
                      context.push('/student/feedback/${event.id}'),
                  child: const Text('Rate'),
                ),
              ] else ...[
                if (event.isPaid)
                  Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(AppHelpers.formatCurrency(event.fee),
                            style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                color: AppColors.accentOrange)),
                        const Text('Entry fee',
                            style: TextStyle(
                                fontSize: 10, color: AppColors.textDim)),
                      ]),
                if (event.isPaid) const SizedBox(width: 14),
                Expanded(
                    child: ElevatedButton(
                  onPressed: (!event.isOpen || _loadingReg || !_canStudentAttend(event, user))
                      ? null
                      : () => context.push('/student/register/${event.id}'),
                  style: ElevatedButton.styleFrom(
                      disabledBackgroundColor: Theme.of(context).dividerColor.withOpacity(0.1),
                      disabledForegroundColor: AppColors.textDim),
                  child: _loadingReg
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : Text(_getRegistrationButtonText(event, user)),
                )),
              ],
            ]),
    ),
  );

  String _getRegistrationButtonText(EventModel event, UserModel? user) {
    if (event.isClubOnly && user != null && !_canStudentAttend(event, user)) {
      return 'Members Only 🔒';
    }

    if (event.isFull) return 'Event Full 🚫';
    
    final now = DateTime.now();
    if (event.registrationDeadline.isBefore(now)) return 'Registration Closed';
    
    if (event.status == EventStatus.pending || event.status == EventStatus.staffReviewed) {
      return 'Coming Soon ⏳';
    }
    
    if (event.status == EventStatus.approved || event.status == EventStatus.live) {
      return event.isPaid ? 'Register & Pay →' : 'Register Free →';
    }
    
    return 'Registration Closed';
  }

  bool _canStudentAttend(EventModel event, UserModel? user) {
    if (!event.isClubOnly) return true;
    if (user == null || user.isAdmin || user.role == UserRole.staff) return true;
    
    // Check if the student's assigned club or joined clubs matches the event club
    final eventClub = event.clubName.trim().toLowerCase();
    
    // 1. Check assigned club (for organizers/staff logged in as students for testing)
    if (user.assignedClub?.trim().toLowerCase() == eventClub) return true;
    
    // 2. Check membership list
    return user.memberOfClubs.any((c) => c.trim().toLowerCase() == eventClub);
  }

  Widget _metaItem(String icon, String label, String value, Color color) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1))),
        child: Row(children: [
          Container(
            width: 28, height: 28,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8)),
            child: Center(
                child: Text(icon, style: const TextStyle(fontSize: 13)))),
          const SizedBox(width: 8),
          Expanded(
              child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(label,
                  style: const TextStyle(
                      fontSize: 8,
                      color: AppColors.textDim,
                      letterSpacing: 0.5,
                      fontWeight: FontWeight.w600)),
              Text(value,
                  style: const TextStyle(
                      fontSize: 11, fontWeight: FontWeight.w700),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
            ],
          )),
        ]),
      );

  bool _shouldShowStaffActions(EventModel event, UserModel? user) {
    if (user == null) return false;
    final status = event.status;

    // Admin can act on pending or staff-reviewed events
    if (user.isAdmin) {
      return status == EventStatus.pending || status == EventStatus.staffReviewed;
    }

    // Staff can act on pending events
    if (user.isStaff && status == EventStatus.pending) {
      final assigned = user.assignedClub?.trim().toLowerCase();
      final eventClub = event.clubName.trim().toLowerCase();

      // 1. Club match (priority)
      if (assigned != null && assigned.isNotEmpty && assigned != 'other') {
        if (assigned == eventClub) return true;
      }

      // 2. Department match (fallback or for department-wide events)
      if (user.department.trim().toLowerCase() ==
          event.organizerDepartment.trim().toLowerCase()) {
        return true;
      }
    }
    return false;
  }

  Widget _buildStaffActions(EventModel event) => Row(children: [
        Expanded(
            child: _actionButton('✓ Approve', AppColors.accent,
                () => _approve(event))),
        const SizedBox(width: 8),
        Expanded(
            child: _actionButton('→ Forward', AppColors.primary,
                () => _forward(event))),
        const SizedBox(width: 8),
        Expanded(
            child: _actionButton('✗ Reject', AppColors.secondary,
                () => _showRejectDialog(context, event))),
      ]);

  Widget _actionButton(String label, Color color, VoidCallback onTap) =>
      ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: color.withOpacity(0.12),
          foregroundColor: color,
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: color.withOpacity(0.35))),
        ),
        onPressed: onTap,
        child: Text(label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
      );

  Future<void> _approve(EventModel event) async {
    final ok = await context.read<EventProvider>().updateEventStatus(
        event.id, EventStatus.approved);
    if (ok && mounted) AppHelpers.showSnackBar(context, '✅ Event approved!');
  }

  Future<void> _forward(EventModel event) async {
    final ok = await context.read<EventProvider>().forwardToAdmin(event.id);
    if (ok && mounted) AppHelpers.showSnackBar(context, '→ Forwarded to Admin');
  }

  void _showRejectDialog(BuildContext ctx, EventModel event) {
    final ctrl = TextEditingController();
    showDialog(
      context: ctx,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Reject Event', style: TextStyle(fontWeight: FontWeight.w800)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Provide a reason for rejection:',
              style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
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
              final ok = await context.read<EventProvider>().updateEventStatus(
                  event.id, EventStatus.rejected, rejectionReason: ctrl.text.trim());
              if (ok && ctx.mounted) {
                Navigator.pop(ctx);
                AppHelpers.showSnackBar(context, '✗ Event rejected');
              }
            },
            child: const Text('Reject'),
          ),
        ],
      ),
    );
  }
}
