import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../utils/helpers.dart';
import '../../utils/theme.dart';

/// Shows live status of ongoing events with real-time counters
class LiveEventScreen extends StatelessWidget {
  const LiveEventScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Row(children: [
          Container(width: 8, height: 8,
            decoration: const BoxDecoration(
              shape: BoxShape.circle, color: AppColors.secondary)),
          const SizedBox(width: 8),
          const Text('Live Events'),
        ]),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('events')
            .where('status', isEqualTo: 'approved')
            .snapshots(),
        builder: (ctx, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final now  = DateTime.now();
          final docs = snap.data?.docs ?? [];

          // Classify events
          final ongoing  = <QueryDocumentSnapshot>[];
          final upcoming = <QueryDocumentSnapshot>[];
          final ended    = <QueryDocumentSnapshot>[];

          for (final d in docs) {
            final data = d.data() as Map<String, dynamic>;
            if (data['eventDate'] == null) continue;
            final date = (data['eventDate'] as Timestamp).toDate();
            final diff = date.difference(now);
            if (diff.isNegative && diff.inHours.abs() < 4) {
              ongoing.add(d);
            } else if (!diff.isNegative && diff.inDays < 3) {
              upcoming.add(d);
            } else if (diff.isNegative) {
              ended.add(d);
            }
          }

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (ongoing.isNotEmpty) ...[
                _sectionHeader('🔴 Happening Now', AppColors.secondary),
                ...ongoing.map((d) => _LiveCard(doc: d, type: 'ongoing')),
                const SizedBox(height: 16),
              ],
              if (upcoming.isNotEmpty) ...[
                _sectionHeader('🟡 Starting Soon (within 3 days)', AppColors.accentOrange),
                ...upcoming.map((d) => _LiveCard(doc: d, type: 'upcoming')),
                const SizedBox(height: 16),
              ],
              if (ended.isNotEmpty) ...[
                _sectionHeader('✅ Recently Ended', Theme.of(context).textTheme.bodySmall?.color ?? AppColors.textDim),
                ...ended.take(5).map((d) => _LiveCard(doc: d, type: 'ended')),
              ],
              if (ongoing.isEmpty && upcoming.isEmpty) ...[
                const SizedBox(height: 60),
                Center(child: Column(children: [
                  const Text('📅', style: TextStyle(fontSize: 52)),
                  const SizedBox(height: 12),
                  Text('No live events right now',
                    style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 16,
                        fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Text('Check upcoming events',
                    style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 13)),
                ])),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _sectionHeader(String text, Color color) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(children: [
      Container(width: 3, height: 14,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
      const SizedBox(width: 8),
      Text(text, style: TextStyle(
          fontSize: 13, fontWeight: FontWeight.w800, color: color)),
    ]),
  );
}

class _LiveCard extends StatefulWidget {
  final QueryDocumentSnapshot doc;
  final String type; // ongoing | upcoming | ended
  const _LiveCard({required this.doc, required this.type});

  @override
  State<_LiveCard> createState() => _LiveCardState();
}

class _LiveCardState extends State<_LiveCard> {
  late Timer _timer;
  Duration _diff = Duration.zero;

  @override
  void initState() {
    super.initState();
    _update();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _update());
  }

  void _update() {
    final data    = widget.doc.data() as Map<String, dynamic>;
    final date    = (data['eventDate'] as Timestamp).toDate();
    final newDiff = date.difference(DateTime.now());
    if (mounted) setState(() => _diff = newDiff);
  }

  @override
  void dispose() { _timer.cancel(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final data     = widget.doc.data() as Map<String, dynamic>;
    final title    = data['title'] ?? '';
    final org      = data['organizerName'] ?? '';
    final cat      = data['category'] ?? 'workshop';
    final regCount = data['registeredCount'] ?? 0;

    final isOngoing  = widget.type == 'ongoing';
    final isUpcoming = widget.type == 'upcoming';

    final borderColor = isOngoing
        ? AppColors.secondary
        : isUpcoming ? AppColors.accentOrange : AppColors.surface3;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor.withOpacity(isOngoing ? 0.5 : 0.3))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          // Status indicator
          if (isOngoing) ...[
            _pulseDot(AppColors.secondary),
            const SizedBox(width: 6),
            const Text('LIVE', style: TextStyle(
                fontSize: 9, fontWeight: FontWeight.w900,
                color: AppColors.secondary, letterSpacing: 1.5)),
            const SizedBox(width: 12),
          ],
          Expanded(child: Text(title, style: const TextStyle(
              fontSize: 14, fontWeight: FontWeight.w800),
              maxLines: 1, overflow: TextOverflow.ellipsis)),
          if (!isOngoing && !_diff.isNegative)
            _timeChip(),
        ]),
        const SizedBox(height: 6),
        Text('$org · ${cat.toUpperCase()}',
          style: TextStyle(fontSize: 11, color: Theme.of(context).textTheme.bodySmall?.color)),
        const SizedBox(height: 10),
        Row(children: [
          _infoChip(Icons.people_outline, '$regCount registered'),
          const SizedBox(width: 8),
          if (isOngoing)
            _infoChip(Icons.access_time, _formatElapsed()),
          if (isUpcoming)
            _infoChip(Icons.schedule_rounded, _formatCountdown()),
        ]),
      ]),
    );
  }

  String _formatElapsed() {
    final elapsed = _diff.isNegative ? _diff.abs() : Duration.zero;
    final h = elapsed.inHours;
    final m = elapsed.inMinutes.remainder(60);
    final s = elapsed.inSeconds.remainder(60);
    return '${h > 0 ? '${h}h ' : ''}${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  String _formatCountdown() {
    if (_diff.isNegative) return 'Started';
    final d = _diff.inDays;
    final h = _diff.inHours.remainder(24);
    final m = _diff.inMinutes.remainder(60);
    if (d > 0) return 'In ${d}d ${h}h';
    if (h > 0) return 'In ${h}h ${m}m';
    return 'In ${m}m';
  }

  Widget _pulseDot(Color color) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0.4, end: 1.0),
    duration: const Duration(milliseconds: 800),
    builder: (_, v, child) => Opacity(opacity: v, child: child),
    child: Container(width: 8, height: 8,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color,
          boxShadow: [BoxShadow(color: color.withOpacity(0.5), blurRadius: 6)])),
  );

  Widget _timeChip() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: AppColors.accentOrange.withOpacity(0.12),
      borderRadius: BorderRadius.circular(8)),
    child: Text(_formatCountdown(),
      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800,
          color: AppColors.accentOrange)),
  );

  Widget _infoChip(IconData icon, String text) => Row(children: [
    Icon(icon, size: 12, color: Theme.of(context).textTheme.bodySmall?.color),
    const SizedBox(width: 4),
    Text(text, style: TextStyle(fontSize: 11, color: Theme.of(context).textTheme.bodySmall?.color)),
  ]);
}
