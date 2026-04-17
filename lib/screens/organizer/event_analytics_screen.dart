import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../models/event_model.dart';
import '../../models/registration_model.dart';
import '../../providers/event_provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/theme.dart';
import '../../utils/helpers.dart';

class EventAnalyticsScreen extends StatefulWidget {
  final String eventId;
  const EventAnalyticsScreen({super.key, required this.eventId});

  @override
  State<EventAnalyticsScreen> createState() => _EventAnalyticsScreenState();
}

class _EventAnalyticsScreenState extends State<EventAnalyticsScreen> {
  String? _selectedId;

  @override
  void initState() {
    super.initState();
    _selectedId = widget.eventId;
  }

  @override
  Widget build(BuildContext context) {
    final db = FirebaseFirestore.instance;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Event Analytics 📊'),
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
      body: Consumer2<EventProvider, AuthProvider>(
        builder: (context, prov, auth, _) {
          final uid = auth.user?.uid;
          final myEvents = prov.allEvents.where((e) => 
            (e.status == EventStatus.approved || e.status == EventStatus.live) &&
            (e.organizerId == uid || uid == null)
          ).toList();

          // Auto-select first event if currently on 'select'
          if (_selectedId == 'select' && myEvents.isNotEmpty) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) setState(() => _selectedId = myEvents.first.id);
            });
          }

          if (myEvents.isEmpty) {
            return Center(child: Text('No active events found 😕', style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color)));
          }

          return Column(
            children: [
              // Event Selector
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1))),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: myEvents.any((e) => e.id == _selectedId) ? _selectedId : null,
                      hint: Text('Select Event', style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 13)),
                      dropdownColor: Theme.of(context).colorScheme.surface,
                      isExpanded: true,
                      items: myEvents.map((e) => DropdownMenuItem(
                        value: e.id,
                        child: Text(e.title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      )).toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedId = val);
                      },
                    ),
                  ),
                ),
              ),

              Expanded(
                child: (_selectedId == null || _selectedId == 'select')
                  ? const Center(child: CircularProgressIndicator())
                  : StreamBuilder<DocumentSnapshot>(
                      stream: db.collection('events').doc(_selectedId).snapshots(),
                      builder: (context, eventSnap) {
                        if (eventSnap.connectionState == ConnectionState.waiting) {
                          return const Center(child: CircularProgressIndicator());
                        }
                        if (!eventSnap.hasData || !eventSnap.data!.exists) {
                          return Center(child: Text('Event details not found', style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color)));
                        }

                        final event = EventModel.fromFirestore(eventSnap.data!);

                        return StreamBuilder<QuerySnapshot>(
                          stream: db.collection('registrations')
                              .where('eventId', isEqualTo: _selectedId)
                              .snapshots(),
                          builder: (context, regSnap) {
                            if (regSnap.connectionState == ConnectionState.waiting) {
                              return const Center(child: CircularProgressIndicator());
                            }

                            final regs = (regSnap.data?.docs ?? [])
                                .map((d) => RegistrationModel.fromFirestore(d))
                                .toList();

                            // ── AGGREGATION LOGIC ─────────────────────────────
                            final registered = regs.length;
                            final checkedIn  = regs.where((r) => r.status == RegistrationStatus.attended).length;
                            final paidCount  = regs.where((r) => r.isPaid).length;
                            final revenue    = paidCount * event.fee;

                            // Daily Registrations (Last 7 Days)
                            final now = DateTime.now();
                            final last7Days = List.generate(8, (i) => 
                              DateTime(now.year, now.month, now.day).subtract(Duration(days: 7 - i)));
                            
                            final dailyCounts = <DateTime, int>{};
                            for (var date in last7Days) {
                              dailyCounts[date] = regs.where((r) {
                                final rd = r.registeredAt;
                                return rd.year == date.year && rd.month == date.month && rd.day == date.day;
                              }).length;
                            }

                            // Department Breakdown
                            final deptMap = <String, int>{};
                            for (var r in regs) {
                              final d = r.userDepartment.isEmpty ? 'Others' : r.userDepartment;
                              deptMap[d] = (deptMap[d] ?? 0) + 1;
                            }
                            final sortedDepts = deptMap.entries.toList()
                              ..sort((a, b) => b.value.compareTo(a.value));

                            return SingleChildScrollView(
                              padding: const EdgeInsets.all(24),
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                
                                // KPI cards
                                GridView.count(
                                  crossAxisCount: 2, shrinkWrap: true, childAspectRatio: 1.5,
                                  physics: const NeverScrollableScrollPhysics(),
                                  crossAxisSpacing: 12, mainAxisSpacing: 12,
                                  children: [
                                    _kpi('$registered', 'Registered', AppColors.primary, Icons.groups_rounded),
                                    _kpi('$checkedIn', 'Checked In', AppColors.accent, Icons.qr_code_scanner_rounded),
                                    _kpi('₹${_formatRevenue(revenue)}', 'Revenue', AppColors.accentOrange, Icons.currency_rupee_rounded),
                                    _kpi(event.rating.toStringAsFixed(1), 'Avg Rating', AppColors.secondary, Icons.star_rounded, suffix: ' ⭐'),
                                  ],
                                ),
                                
                                const SizedBox(height: 32),
                                const Text('Daily Registrations', style: TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
                                const SizedBox(height: 16),
                                
                                // Bar chart
                                _BarChart(counts: dailyCounts.values.toList()),

                                const SizedBox(height: 32),
                                const Text('Department Breakdown', style: TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
                                const SizedBox(height: 16),
                                
                                  if (regs.isEmpty)
                                   Center(child: Padding(
                                    padding: const EdgeInsets.all(20),
                                    child: Text('No registrations yet', style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 13)),
                                  ))
                                else
                                  for (var entry in sortedDepts) 
                                    _deptBar(entry.key, entry.value / registered, _getColorForDept(entry.key)),
                              ]),
                            );
                          },
                        );
                      },
                    ),
              ),
            ],
          );
        },
      ),
    );
  }

  String _formatRevenue(double rev) {
    if (rev >= 100000) return '${(rev / 100000).toStringAsFixed(2)}L';
    if (rev >= 1000)   return '${(rev / 1000).toStringAsFixed(1)}K';
    return rev.toStringAsFixed(0);
  }

  Color _getColorForDept(String dept) {
    final d = dept.toLowerCase();
    if (d.contains('comp') || d.contains('cs')) return AppColors.primary;
    if (d.contains('elect')) return AppColors.secondary;
    if (d.contains('mech')) return AppColors.accentOrange;
    if (d.contains('it')) return AppColors.accent;
    return AppColors.textDim;
  }

  Widget _kpi(String value, String label, Color color, IconData icon, {String? suffix}) =>
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1)),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(Theme.of(context).brightness == Brightness.dark ? 0.2 : 0.05), blurRadius: 10, offset: const Offset(0, 4)),
          ],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: color.withOpacity(0.7), size: 18),
          const Spacer(),
          RichText(
            text: TextSpan(children: [
              TextSpan(text: value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: color, letterSpacing: -1)),
              if (suffix != null) TextSpan(text: suffix, style: TextStyle(fontSize: 14, color: color)),
            ]),
          ),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 11, color: Theme.of(context).textTheme.bodySmall?.color, fontWeight: FontWeight.w600)),
        ]),
      );

  Widget _deptBar(String label, double pct, Color color) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700))),
        Text('${(pct * 100).toInt()}%', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: color)),
      ]),
      const SizedBox(height: 6),
      ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: LinearProgressIndicator(
          value: pct, minHeight: 8,
          backgroundColor: Theme.of(context).dividerColor.withOpacity(0.05), color: color,
        ),
      ),
    ]),
  );
}

class _BarChart extends StatelessWidget {
  final List<int> counts;
  const _BarChart({required this.counts});

  @override
  Widget build(BuildContext context) {
    if (counts.isEmpty) return const SizedBox.shrink();
    final maxCount = counts.fold<int>(1, (m, v) => v > m ? v : m);
    
    return Container(
      height: 180,
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1))),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: counts.map((c) {
          final h = (c / maxCount) * 110.0 + 5.0; // Min height 5px
          return Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              height: h,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter, end: Alignment.topCenter,
                  colors: [AppColors.primary, AppColors.primary.withOpacity(0.3)]),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
