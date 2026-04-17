import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../utils/theme.dart';
import '../../models/user_model.dart';
class AnalyticsDashboard extends StatelessWidget {
  const AnalyticsDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Analytics 📊'),
        actions: [
          IconButton(icon: const Icon(Icons.ios_share_rounded), onPressed: () {}),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

          // Date range picker strip
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              for (final r in ['This Week','This Month','3 Months','This Year'])
                _rangeChip(context, r, r == 'This Month'),
            ]),
          ),
          const SizedBox(height: 24),

          // Registration trend chart
          const Text('Registration Trend', style: TextStyle(
              fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          _lineChartCard(context),
          const SizedBox(height: 24),

          // Category distribution
          const Text('Events by Category', style: TextStyle(
              fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          ...[
            ['💻 Hackathon',  0.30, AppColors.primary],
            ['🛠 Workshop',   0.25, AppColors.accent],
            ['🎤 Seminar',    0.18, AppColors.accentOrange],
            ['🏛 Conference', 0.15, AppColors.secondary],
            ['🎭 Club',       0.12, const Color(0xFF38BDF8)],
          ].map((d) => _categoryBar(context, d[0] as String, d[1] as double, d[2] as Color)),
          const SizedBox(height: 24),

          // Top clubs leaderboard
          const Text('🏆 Top Clubs', style: TextStyle(
              fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          ...[
            ['1', 'ACM Student Chapter',   '12 events', '847 students', AppColors.accentOrange],
            ['2', 'IEEE Student Branch',   '9 events',  '612 students', AppColors.textMuted],
            ['3', 'E-Cell',                '7 events',  '498 students', const Color(0xFFCD7F32)],
            ['4', 'Cultural Club',         '6 events',  '390 students', AppColors.primary],
            ['5', 'OWASP Club',            '5 events',  '280 students', AppColors.accent],
          ].asMap().entries.map((e) => _leaderboardRow(
              context,
              e.value[0].toString(),
              e.value[1].toString(),
              e.value[2].toString(),
              e.value[3].toString(),
              e.value[4] as Color, e.key)),
          const SizedBox(height: 24),

          // Engagement heatmap grid (simplified)
          const Text('Student Engagement', style: TextStyle(
              fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          _engagementStats(context),
        ]),
      ),
    );
  }

  Widget _rangeChip(BuildContext context, String label, bool isSelected) => AnimatedContainer(
    duration: const Duration(milliseconds: 180),
    margin: const EdgeInsets.only(right: 8),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
    decoration: BoxDecoration(
      gradient: isSelected
          ? const LinearGradient(colors: [AppColors.primary, AppColors.primaryDark])
          : null,
      color: isSelected ? null : Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(100),
      border: Border.all(
          color: isSelected ? Colors.transparent : Theme.of(context).dividerColor.withOpacity(0.1))),
    child: Text(label, style: TextStyle(
        fontSize: 11, fontWeight: FontWeight.w700,
        color: isSelected ? Colors.white : Theme.of(context).textTheme.bodySmall?.color)),
  );

  Widget _lineChartCard(BuildContext context) => Container(
    height: 140,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1))),
    child: Column(children: [
      Row(children: [
        Container(width: 8, height: 8, decoration: const BoxDecoration(
            shape: BoxShape.circle, color: AppColors.primary)),
        const SizedBox(width: 6),
        Text('Registrations', style: TextStyle(
            fontSize: 10, color: Theme.of(context).textTheme.bodySmall?.color, fontWeight: FontWeight.w600)),
        const SizedBox(width: 14),
        Container(width: 8, height: 8, decoration: const BoxDecoration(
            shape: BoxShape.circle, color: AppColors.secondary)),
        const SizedBox(width: 6),
        Text('Attendance', style: TextStyle(
            fontSize: 10, color: Theme.of(context).textTheme.bodySmall?.color, fontWeight: FontWeight.w600)),
      ]),
      const SizedBox(height: 12),
      Expanded(
        child: CustomPaint(
          painter: _SimpleLinePainter(),
          child: const SizedBox(width: double.infinity)),
      ),
      const SizedBox(height: 6),
      Row(mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: ['Jan','Feb','Mar','Apr','May','Jun','Jul'].map((m) =>
          Text(m, style: TextStyle(
              fontSize: 9, color: Theme.of(context).textTheme.bodySmall?.color))).toList()),
    ]),
  );

  Widget _categoryBar(BuildContext context, String label, double pct, Color color) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text(label, style: const TextStyle(
            fontSize: 12, fontWeight: FontWeight.w600))),
        Text('${(pct * 100).toInt()}%', style: TextStyle(
            fontSize: 11, fontWeight: FontWeight.w800, color: color)),
      ]),
      const SizedBox(height: 5),
      ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: LinearProgressIndicator(
          value: pct, minHeight: 7,
          backgroundColor: Theme.of(context).dividerColor.withOpacity(0.05), color: color)),
    ]),
  );

  Widget _leaderboardRow(BuildContext context, String rank, String name, String events,
      String students, Color rankColor, int index) =>
      Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: index == 0
              ? AppColors.accentOrange.withOpacity(0.06) : Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: index == 0
                ? AppColors.accentOrange.withOpacity(0.3) : Theme.of(context).dividerColor.withOpacity(0.1))),
        child: Row(children: [
          Container(
            width: 32, height: 32,
            decoration: BoxDecoration(
              color: rankColor.withOpacity(0.15),
              shape: BoxShape.circle),
            child: Center(child: Text('#$rank',
              style: TextStyle(
                  fontSize: 11, fontWeight: FontWeight.w900, color: rankColor)))),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, style: const TextStyle(
                fontSize: 12, fontWeight: FontWeight.w700)),
            Text('$events · $students', style: TextStyle(
                fontSize: 10, color: Theme.of(context).textTheme.bodySmall?.color)),
          ])),
          if (index == 0) const Text('🏆', style: TextStyle(fontSize: 18)),
        ]),
      );

  Widget _engagementStats(BuildContext context) => GridView.count(
    crossAxisCount: 2, shrinkWrap: true, childAspectRatio: 1.8,
    physics: const NeverScrollableScrollPhysics(),
    crossAxisSpacing: 10, mainAxisSpacing: 10,
    children: [
      _engBox(context, '83%', 'Avg Attendance Rate', AppColors.accent),
      _engBox(context, '4.6★', 'Avg Event Rating',   AppColors.accentOrange),
      _engBox(context, '2.3',  'Events Per Student',  AppColors.primary),
      _engBox(context, '67%',  'Repeat Participants', AppColors.secondary),
    ],
  );

  Widget _engBox(BuildContext context, String value, String label, Color color) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1)),
    ),
    child: Column(mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(value, style: TextStyle(
          fontSize: 22, fontWeight: FontWeight.w900, color: color)),
      const SizedBox(height: 3),
      Text(label, style: TextStyle(
          fontSize: 10, color: Theme.of(context).textTheme.bodySmall?.color, height: 1.3)),
    ]),
  );
}

class _SimpleLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final regPts = [0.2, 0.4, 0.55, 0.8, 0.6, 0.9, 0.75];
    final attPts = [0.1, 0.3, 0.45, 0.65, 0.5, 0.7, 0.6];

    void drawLine(List<double> pts, Color color) {
      final paint = Paint()
        ..color = color
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      final path = Path();
      for (int i = 0; i < pts.length; i++) {
        final x = (i / (pts.length - 1)) * size.width;
        final y = size.height - (pts[i] * size.height);
        if (i == 0) path.moveTo(x, y); else path.lineTo(x, y);
      }
      canvas.drawPath(path, paint);
      // dots
      final dot = Paint()..color = color..style = PaintingStyle.fill;
      for (int i = 0; i < pts.length; i++) {
        final x = (i / (pts.length - 1)) * size.width;
        final y = size.height - (pts[i] * size.height);
        canvas.drawCircle(Offset(x, y), 3, dot);
      }
    }

    drawLine(regPts, AppColors.primary);
    drawLine(attPts, AppColors.secondary);
  }

  @override
  bool shouldRepaint(_) => false;
}
