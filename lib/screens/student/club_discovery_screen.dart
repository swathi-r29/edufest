import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/club_model.dart';
import '../../services/club_service.dart';
import '../../providers/auth_provider.dart';
import '../../utils/theme.dart';

class ClubDiscoveryScreen extends StatefulWidget {
  const ClubDiscoveryScreen({super.key});

  @override
  State<ClubDiscoveryScreen> createState() => _ClubDiscoveryScreenState();
}

class _ClubDiscoveryScreenState extends State<ClubDiscoveryScreen> {
  final _svc = ClubService();

  @override
  void initState() {
    super.initState();
    // Auto-seed clubs if empty for demo
    _svc.seedClubs();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Discover Clubs', 
          style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: StreamBuilder<List<ClubModel>>(
        stream: _svc.getClubs(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}', 
              style: const TextStyle(color: Colors.white)));
          }

          final clubs = snapshot.data ?? [];
          if (clubs.isEmpty) {
            return Center(child: Text('No clubs found.', 
              style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color)));
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            itemCount: clubs.length,
            itemBuilder: (context, i) {
              final club = clubs[i];
              final isMember = user?.memberOfClubs.contains(club.name) ?? false;

              return Container(
                margin: const EdgeInsets.only(bottom: 24),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.08)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.15),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 64, height: 64,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    AppColors.primary,
                                    AppColors.primary.withOpacity(0.6),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primary.withOpacity(0.3),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: const Icon(Icons.groups_rounded, 
                                color: Colors.white, size: 30),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(club.name, 
                                    style: const TextStyle(
                                      fontSize: 20, 
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -0.5
                                    )),
                                  const SizedBox(height: 6),
                                  Text(club.description,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Theme.of(context).textTheme.bodySmall?.color, 
                                      fontSize: 13,
                                      height: 1.4,
                                    )),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                        decoration: BoxDecoration(
                          color: Theme.of(context).dividerColor.withOpacity(0.03),
                          border: Border(top: BorderSide(color: Theme.of(context).dividerColor.withOpacity(0.05))),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.person_outline_rounded, size: 14, color: AppColors.secondary),
                                    const SizedBox(width: 4),
                                    Text('${club.currentMemberCount} / ${club.maxSlots}',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.secondary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(club.isFull ? 'Waitlist Open' : '${club.remainingSlots} slots available',
                                  style: TextStyle(
                                    fontSize: 11, 
                                    fontWeight: FontWeight.w600,
                                    color: Theme.of(context).textTheme.bodySmall?.color
                                  )),
                              ],
                            ),
                            _JoinButton(
                              club: club,
                              isMember: isMember,
                              onJoin: () => _handleJoin(club.name),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _handleJoin(String clubName) async {
    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    try {
      await _svc.requestToJoin(user, clubName);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Join request for $clubName sent successfully!'),
            backgroundColor: AppColors.accent,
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
}

class _JoinButton extends StatelessWidget {
  final ClubModel club;
  final bool isMember;
  final VoidCallback onJoin;

  const _JoinButton({
    required this.club,
    required this.isMember,
    required this.onJoin,
  });

  @override
  Widget build(BuildContext context) {
    if (isMember) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.accent.withOpacity(0.12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.accent.withOpacity(0.3)),
        ),
        child: const Text('Member', 
          style: TextStyle(color: AppColors.accent, fontSize: 13, fontWeight: FontWeight.w600)),
      );
    }

    if (club.isFull) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.secondary.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Text('Full', 
          style: TextStyle(color: AppColors.secondary, fontSize: 13, fontWeight: FontWeight.w600)),
      );
    }

    return ElevatedButton(
      onPressed: onJoin,
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: const Text('Join Club', 
        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
    );
  }
}
