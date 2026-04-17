import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/club_model.dart';
import '../../models/club_request_model.dart';
import '../../services/club_service.dart';
import '../../providers/auth_provider.dart';
import '../../utils/theme.dart';

class ClubManagementScreen extends StatefulWidget {
  const ClubManagementScreen({super.key});

  @override
  State<ClubManagementScreen> createState() => _ClubManagementScreenState();
}

class _ClubManagementScreenState extends State<ClubManagementScreen> {
  final _svc = ClubService();

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final clubName = user?.assignedClub;

    if (clubName == null || clubName.isEmpty || clubName == 'Other') {
      return Scaffold(
        backgroundColor: AppColors.bgDark,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: AppColors.secondary),
              const SizedBox(height: 16),
              const Text('No Club Assigned', 
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text('Please contact your administrator.',
                style: TextStyle(color: AppColors.textDim)),
            ],
          ),
        ),
      );
    }

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.bgDark,
        appBar: AppBar(
          title: Text('Manage $clubName', 
            style: const TextStyle(fontWeight: FontWeight.bold)),
          backgroundColor: Colors.transparent,
          elevation: 0,
          bottom: TabBar(
            indicatorColor: AppColors.primary,
            labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.normal, fontSize: 13),
            tabs: [
              _buildBadgedTab('Students', _svc.getPendingRequests(clubName).map((list) => list.length)),
              _buildBadgedTab('Organizers', FirebaseFirestore.instance
                  .collection('users')
                  .where('role', isEqualTo: 'organizer')
                  .where('isApproved', isEqualTo: false)
                  .where('assignedClub', isEqualTo: clubName)
                  .snapshots()
                  .map((snap) => snap.docs.length)),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _studentRequestsTab(clubName),
            _organizerRequestsTab(clubName),
          ],
        ),
      ),
    );
  }

  Widget _studentRequestsTab(String clubName) {
    return StreamBuilder<List<ClubRequestModel>>(
      stream: _svc.getPendingRequests(clubName),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final requests = snapshot.data ?? [];

        return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: FutureBuilder<ClubModel?>(
                future: _svc.getClubByName(clubName),
                builder: (context, clubSnap) {
                  final club = clubSnap.data;
                  if (club == null) return const SizedBox.shrink();

                  return Container(
                    margin: const EdgeInsets.all(16),
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.primary, AppColors.primaryDark],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withOpacity(0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Club Engagement', 
                          style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('${club.currentMemberCount} / ${club.maxSlots}',
                              style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800)),
                            const Icon(Icons.groups_rounded, color: Colors.white24, size: 48),
                          ],
                        ),
                        const SizedBox(height: 12),
                        LinearProgressIndicator(
                          value: club.currentMemberCount / club.maxSlots,
                          backgroundColor: Colors.white24,
                          valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            // --- PENDING REQUESTS SECTION ---
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 24, 16, 12),
                child: Text('Pending Requests ⏳', 
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
            if (requests.isEmpty)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(
                    child: Text('All caught up! No student requests.', 
                      style: TextStyle(color: AppColors.textDim, fontSize: 13)),
                  ),
                ),
              )
            else
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, i) {
                    final req = requests[i];
                    return _requestRow(req);
                  },
                  childCount: requests.length,
                ),
              ),
            // --- ACTIVE MEMBERS SECTION ---
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 32, 16, 12),
                child: Text('Active Members 👥', 
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .where('memberOfClubs', arrayContains: clubName)
                  .snapshots(),
              builder: (context, memberSnap) {
                final members = memberSnap.data?.docs ?? [];
                if (members.isEmpty) {
                  return const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: Text('No active members yet.', 
                        style: TextStyle(color: AppColors.textDim, fontSize: 13))),
                    ),
                  );
                }
                return SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, i) {
                      final data = members[i].data() as Map<String, dynamic>;
                      return _userListTile(data, showActions: false);
                    },
                    childCount: members.length,
                  ),
                );
              },
            ),
            const SliverPadding(padding: EdgeInsets.only(bottom: 40)),
          ],
        );
      },
    );
  }

  Widget _organizerRequestsTab(String clubName) {
    return CustomScrollView(
      slivers: [
        // --- ORGANIZER STATS CARD ---
        SliverToBoxAdapter(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .where('role', isEqualTo: 'organizer')
                .where('isApproved', isEqualTo: true)
                .where('assignedClub', isEqualTo: clubName)
                .snapshots(),
            builder: (context, snapshot) {
              final approvedCount = snapshot.data?.docs.length ?? 0;
              const maxOrganizers = 10; // Soft limit for the progress bar

              return Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.secondary, Color(0xFFE55B77)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.secondary.withOpacity(0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Club Coordinators', 
                      style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('$approvedCount / $maxOrganizers',
                          style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800)),
                        const Icon(Icons.stars_rounded, color: Colors.white24, size: 48),
                      ],
                    ),
                    const SizedBox(height: 12),
                    LinearProgressIndicator(
                      value: approvedCount / maxOrganizers,
                      backgroundColor: Colors.white24,
                      valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        // --- PENDING ORGANIZERS ---
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 24, 16, 12),
            child: Text('Pending Approval ⏳', 
              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          ),
        ),
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .where('role', isEqualTo: 'organizer')
              .where('isApproved', isEqualTo: false)
              .where('assignedClub', isEqualTo: clubName)
              .orderBy('createdAt', descending: true)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const SliverToBoxAdapter(
                child: Center(child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text('⚙️ Firestore index is building...', style: TextStyle(color: AppColors.textDim)),
                )),
              );
            }
            final docs = snapshot.data?.docs ?? [];
            if (docs.isEmpty) {
              return const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: Text('No pending requests.', style: TextStyle(color: AppColors.textDim))),
                ),
              );
            }
            return SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, i) {
                  final data = docs[i].data() as Map<String, dynamic>;
                  return _userListTile(data, 
                    id: docs[i].id,
                    showActions: true,
                    onApprove: () => context.read<AuthProvider>().updateUserApproval(docs[i].id, true),
                    onReject: () => context.read<AuthProvider>().updateUserApproval(docs[i].id, false),
                  );
                },
                childCount: docs.length,
              ),
            );
          },
        ),
        // --- ACTIVE ORGANIZERS ---
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 32, 16, 12),
            child: Text('Active Organizers 🏆', 
              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          ),
        ),
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .where('role', isEqualTo: 'organizer')
              .where('isApproved', isEqualTo: true)
              .where('assignedClub', isEqualTo: clubName)
              .snapshots(),
          builder: (context, snapshot) {
            final docs = snapshot.data?.docs ?? [];
            if (docs.isEmpty) {
              return const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: Text('No active organizers.', style: TextStyle(color: AppColors.textDim))),
                ),
              );
            }
            return SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, i) {
                  final data = docs[i].data() as Map<String, dynamic>;
                  return _userListTile(data, showActions: false);
                },
                childCount: docs.length,
              ),
            );
          },
        ),
        const SliverPadding(padding: EdgeInsets.only(bottom: 40)),
      ],
    );
  }

  Widget _userListTile(Map<String, dynamic> data, {
    String? id,
    bool showActions = false,
    VoidCallback? onApprove,
    VoidCallback? onReject,
  }) {
    final name = data['name'] ?? '';
    final email = data['email'] ?? '';
    final dept = data['department'] ?? '';
    final year = data['year'] ?? '';

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.surface3),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: CircleAvatar(
          backgroundColor: AppColors.primary.withOpacity(0.1),
          child: Text(name.isNotEmpty ? name.substring(0, 1) : '?', 
            style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
        ),
        title: Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        subtitle: Text('${year.isNotEmpty ? "$year | " : ""}$dept\n$email', 
          style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
        trailing: showActions ? Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.close_rounded, color: AppColors.secondary, size: 20),
              onPressed: onReject,
            ),
            IconButton(
              icon: const Icon(Icons.check_rounded, color: AppColors.accent, size: 20),
              onPressed: onApprove,
            ),
          ],
        ) : null,
      ),
    );
  }

  Widget _requestRow(ClubRequestModel req) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.surface3),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: CircleAvatar(
          backgroundColor: AppColors.primary.withOpacity(0.1),
          child: Text(req.userName.substring(0, 1), 
            style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
        ),
        title: Text(req.userName, 
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(req.userEmail, 
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
            const SizedBox(height: 4),
            Text('Requested: ${req.requestedAt.day}/${req.requestedAt.month}/${req.requestedAt.year}', 
              style: const TextStyle(color: AppColors.textDim, fontSize: 11)),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.close_rounded, color: AppColors.secondary),
              onPressed: () => _handleAction(req.id, false),
            ),
            IconButton(
              icon: const Icon(Icons.check_rounded, color: AppColors.accent),
              onPressed: () => _handleAction(req.id, true),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleAction(String requestId, bool approve) async {
    try {
      await _svc.processRequest(requestId, approve);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(approve ? 'Member Approved!' : 'Request Rejected.'),
            backgroundColor: approve ? AppColors.accent : AppColors.secondary,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: AppColors.secondary,
          ),
        );
      }
    }
  }

  Widget _buildBadgedTab(String label, Stream<int> countStream) {
    return Tab(
      child: StreamBuilder<int>(
        stream: countStream,
        builder: (context, snapshot) {
          final count = snapshot.data ?? 0;
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label),
              if (count > 0) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.secondary,
                    borderRadius: BorderRadius.circular(100),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.secondary.withOpacity(0.3),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    '$count',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      height: 1,
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
