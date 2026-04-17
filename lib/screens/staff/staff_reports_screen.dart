// ============================================================
// SCREEN: StaffReportsScreen
// ROLE  : Staff
// Shows: event performance, attendance stats, feedback summary
// ============================================================
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../utils/helpers.dart';
import '../../utils/theme.dart';

class StaffReportsScreen extends StatelessWidget {
  const StaffReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('Reports & Analytics 📊')),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('events')
            .where('status', whereIn: ['approved','completed','live'])
            .orderBy('eventDate', descending: true)
            .snapshots(),
        builder: (ctx, snap) {
          final docs = snap.data?.docs ?? [];

          // Aggregate totals
          int   totalEvents     = docs.length;
          int   totalReg        = 0;
          int   totalAttended   = 0;
          double avgRating      = 0;
          int   ratingEvents    = 0;

          for (final d in docs) {
            final data = d.data() as Map<String, dynamic>;
            totalReg     += (data['registeredCount'] ?? 0) as int;
            totalAttended+= (data['attendedCount']   ?? 0) as int;
            final r = (data['rating'] ?? 0.0) as double;
            if (r > 0) { avgRating += r; ratingEvents++; }
          }
          if (ratingEvents > 0) avgRating /= ratingEvents;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

              // Summary cards
              GridView.count(
                crossAxisCount: 2, shrinkWrap: true,
                childAspectRatio: 1.6, crossAxisSpacing: 10, mainAxisSpacing: 10,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _kpiCard(context, '$totalEvents', 'Events',    AppColors.primary,  Icons.event_rounded),
                  _kpiCard(context, '$totalReg',   'Registered', AppColors.secondary,Icons.people_rounded),
                  _kpiCard(context, '$totalAttended','Attended', AppColors.accent,   Icons.how_to_reg_rounded),
                  _kpiCard(context, '${avgRating.toStringAsFixed(1)}★',
                      'Avg Rating', AppColors.accentOrange, Icons.star_rounded),
                ],
              ),
              const SizedBox(height: 24),

              // Attendance rate
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [
                    AppColors.primary.withOpacity(0.1),
                    AppColors.accent.withOpacity(0.05)]),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.primary.withOpacity(0.2))),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Overall Attendance Rate',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: totalReg > 0 ? totalAttended / totalReg : 0,
                        minHeight: 10, color: AppColors.accent,
                        backgroundColor: Theme.of(context).dividerColor.withOpacity(0.05)),
                    )),
                    const SizedBox(width: 12),
                    Text(
                      totalReg > 0
                          ? '${((totalAttended / totalReg) * 100).toInt()}%'
                          : '0%',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w900,
                          color: AppColors.accent)),
                  ]),
                ]),
              ),
              const SizedBox(height: 24),

              // Event list with stats
              const Text('Event Breakdown',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),

              if (docs.isEmpty)
                const Center(child: Text('No events yet',
                    style: TextStyle(color: AppColors.textDim)))
              else
                ...docs.map((doc) {
                  final data     = doc.data() as Map<String, dynamic>;
                  final title    = data['title'] ?? '';
                  final reg      = data['registeredCount'] ?? 0;
                  final attended = data['attendedCount'] ?? 0;
                  final rating   = (data['rating'] ?? 0.0) as double;
                  final cat      = data['category'] ?? 'workshop';

                  DateTime? date;
                  if (data['eventDate'] != null) {
                    date = (data['eventDate'] as Timestamp).toDate();
                  }

                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1))),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Text(AppHelpers.categoryIcon(cat),
                            style: const TextStyle(fontSize: 20)),
                        const SizedBox(width: 10),
                        Expanded(child: Text(title,
                            style: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w700),
                            maxLines: 1, overflow: TextOverflow.ellipsis)),
                        if (rating > 0)
                          Row(children: [
                            const Icon(Icons.star_rounded,
                                size: 12, color: AppColors.accentOrange),
                            const SizedBox(width: 2),
                            Text(rating.toStringAsFixed(1),
                                style: const TextStyle(
                                    fontSize: 11, fontWeight: FontWeight.w700,
                                    color: AppColors.accentOrange)),
                          ]),
                      ]),
                      if (date != null) ...[
                        const SizedBox(height: 4),
                        Text(AppHelpers.formatDate(date),
                            style: TextStyle(
                                fontSize: 10, color: Theme.of(context).textTheme.bodySmall?.color)),
                      ],
                      const SizedBox(height: 10),
                      Row(children: [
                        _pill('👥 $reg reg.', AppColors.primary),
                        const SizedBox(width: 8),
                        _pill('✓ $attended attended', AppColors.accent),
                        const SizedBox(width: 8),
                        if (reg > 0)
                          _pill(
                            '${((attended / reg) * 100).toInt()}% rate',
                            AppColors.accentOrange),
                      ]),
                    ]),
                  );
                }),
            ]),
          );
        },
      ),
    );
  }

  Widget _kpiCard(BuildContext context, String val, String label, Color color, IconData icon) =>
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: color, size: 20),
          const Spacer(),
          Text(val, style: TextStyle(
              fontSize: 20, fontWeight: FontWeight.w900, color: color)),
          Text(label, style: TextStyle(
              fontSize: 10, color: Theme.of(context).textTheme.bodySmall?.color)),
        ]),
      );

  Widget _pill(String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color.withOpacity(0.12),
      borderRadius: BorderRadius.circular(6)),
    child: Text(label, style: TextStyle(
        fontSize: 10, fontWeight: FontWeight.w700, color: color)),
  );
}
