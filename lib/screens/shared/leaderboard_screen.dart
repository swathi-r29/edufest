import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../utils/theme.dart';

class LeaderboardScreen extends StatelessWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('🏆 Leaderboard')),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('registrations')
            .snapshots(),
        builder: (ctx, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // Aggregate points per user from attendance
          final Map<String, Map<String, dynamic>> scores = {};
          for (final doc in snap.data?.docs ?? []) {
            final d   = doc.data() as Map<String, dynamic>;
            final uid = d['userId'] as String? ?? '';
            final status = d['status'] as String? ?? '';
            if (uid.isEmpty) continue;

            scores.putIfAbsent(uid, () => {
              'name': d['userName'] ?? 'Unknown',
              'dept': d['userDepartment'] ?? '',
              'points': 0, 'events': 0, 'attended': 0,
            });
            scores[uid]!['events'] = (scores[uid]!['events'] as int) + 1;
            if (status == 'attended') {
              scores[uid]!['attended'] = (scores[uid]!['attended'] as int) + 1;
              scores[uid]!['points']   = (scores[uid]!['points'] as int) + 10;
            } else {
              scores[uid]!['points'] = (scores[uid]!['points'] as int) + 2;
            }
          }

          final sorted = scores.entries.toList()
            ..sort((a, b) => (b.value['points'] as int)
                .compareTo(a.value['points'] as int));

          if (sorted.isEmpty) {
            return Center(
              child: Text('No data yet',
                style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color)));
          }

          return Column(children: [
            // Top 3 podium
            if (sorted.length >= 3) _Podium(top3: sorted.take(3).toList()),
            const SizedBox(height: 8),

            // Rest of the list
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: sorted.length > 3 ? sorted.length - 3 : 0,
                itemBuilder: (_, i) {
                  final rank = i + 4;
                  final entry = sorted[i + 3];
                  final pts   = entry.value['points'] as int;
                  final name  = entry.value['name'] as String;
                  final dept  = entry.value['dept'] as String;
                  final att   = entry.value['attended'] as int;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1))),
                    child: Row(children: [
                      Text('#$rank', style: TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w800,
                          color: Theme.of(context).textTheme.bodySmall?.color)),
                      const SizedBox(width: 14),
                      CircleAvatar(radius: 20,
                        backgroundColor: AppColors.primary.withOpacity(0.2),
                        child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?',
                          style: const TextStyle(color: AppColors.primary,
                              fontWeight: FontWeight.w800))),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(name, style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w700)),
                        Text(dept, style: TextStyle(
                            fontSize: 10, color: Theme.of(context).textTheme.bodySmall?.color)),
                      ])),
                      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Text('$pts pts', style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w900,
                            color: AppColors.primary)),
                        Text('$att events', style: TextStyle(
                            fontSize: 10, color: Theme.of(context).textTheme.bodySmall?.color)),
                      ]),
                    ]),
                  );
                },
              ),
            ),
          ]);
        },
      ),
    );
  }
}

class _Podium extends StatelessWidget {
  final List<MapEntry<String, Map<String, dynamic>>> top3;
  const _Podium({required this.top3});

  @override
  Widget build(BuildContext context) {
    final colors = [AppColors.accentOrange, AppColors.textMuted, const Color(0xFFCD7F32)];
    final labels = ['🥇 1st', '🥈 2nd', '🥉 3rd'];
    final order  = [1, 0, 2]; // visual order: 2nd | 1st | 3rd

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [
          AppColors.primary.withOpacity(0.1),
          AppColors.secondary.withOpacity(0.05)]),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primary.withOpacity(0.2))),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: order.map((i) {
          if (i >= top3.length) return const SizedBox();
          final entry = top3[i];
          final name  = entry.value['name'] as String;
          final pts   = entry.value['points'] as int;
          final color = colors[i];
          final isFirst = i == 0;

          return Expanded(child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (isFirst) const Text('👑', style: TextStyle(fontSize: 20)),
              CircleAvatar(
                radius: isFirst ? 30 : 24,
                backgroundColor: color.withOpacity(0.2),
                child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?',
                  style: TextStyle(
                    color: color, fontWeight: FontWeight.w900,
                    fontSize: isFirst ? 20 : 16))),
              const SizedBox(height: 6),
              Text(name.split(' ').first,
                style: TextStyle(fontSize: isFirst ? 13 : 11,
                    fontWeight: FontWeight.w800),
                maxLines: 1, overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center),
              Text('$pts pts', style: TextStyle(
                  fontSize: 11, color: color, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Container(
                width: double.infinity,
                height: isFirst ? 60 : i == 1 ? 44 : 32,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                  border: Border.all(color: color.withOpacity(0.3))),
                child: Center(child: Text(labels[i],
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: color))),
              ),
            ],
          ));
        }).toList(),
      ),
    );
  }
}
