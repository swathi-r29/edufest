import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/event_provider.dart';
import '../../models/registration_model.dart';
import '../../utils/helpers.dart';
import '../../utils/theme.dart';

class MyEventsScreen extends StatelessWidget {
  const MyEventsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final regs = context.watch<EventProvider>().myRegistrations;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('My Events')),
      body: regs.isEmpty
          ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('🎫', style: TextStyle(fontSize: 56)),
              const SizedBox(height: 12),
              Text('No registrations yet', style: TextStyle(
                  color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              const Text('Explore events and register!',
                style: TextStyle(color: AppColors.textDim, fontSize: 13)),
            ]))
          : ListView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: regs.length,
              itemBuilder: (_, i) => _RegCard(reg: regs[i]),
            ),
    );
  }
}

class _RegCard extends StatelessWidget {
  final RegistrationModel reg;
  const _RegCard({required this.reg});

  @override
  Widget build(BuildContext context) {
    final isAttended = reg.status == RegistrationStatus.attended;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(reg.eventTitle, style: const TextStyle(
              fontSize: 15, fontWeight: FontWeight.w800))),
          _statusBadge(reg.status),
        ]),
        const SizedBox(height: 8),
        Text('Ticket: ${reg.ticketId}', style: const TextStyle(
            fontSize: 11, color: AppColors.textDim, letterSpacing: 0.5)),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: OutlinedButton.icon(
            icon: const Icon(Icons.qr_code_2_rounded, size: 16),
            label: const Text('View Ticket'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.primary),
              padding: const EdgeInsets.symmetric(vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () => context.push('/student/ticket/${reg.id}'),
          )),
          if (isAttended) ...[
            const SizedBox(width: 10),
            Expanded(child: ElevatedButton.icon(
              icon: const Icon(Icons.star_outline_rounded, size: 16),
              label: const Text('Rate Event'),
              style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
              onPressed: () => context.push('/student/feedback/${reg.eventId}'),
            )),
          ],
        ]),
      ]),
    );
  }

  Widget _statusBadge(RegistrationStatus status) {
    switch (status) {
      case RegistrationStatus.attended:
        return _badge('✓ Attended', AppColors.accent);
      case RegistrationStatus.cancelled:
        return _badge('Cancelled', AppColors.secondary);
      default:
        return _badge('Registered', AppColors.primary);
    }
  }

  Widget _badge(String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(8),
      border: Border.all(color: color.withOpacity(0.3))),
    child: Text(text, style: TextStyle(
        fontSize: 10, fontWeight: FontWeight.w800, color: color)),
  );
}
