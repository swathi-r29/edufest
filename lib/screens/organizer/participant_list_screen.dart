import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/event_service.dart';
import '../../models/registration_model.dart';
import '../../utils/theme.dart';

class ParticipantListScreen extends StatelessWidget {
  final String eventId;
  const ParticipantListScreen({super.key, required this.eventId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('Participants')),
      body: StreamBuilder<List<RegistrationModel>>(
        stream: EventService().getEventRegistrations(eventId),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final regs = snap.data ?? [];
          return Column(children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(children: [
                _badge(context, 'Total', '${regs.length}', AppColors.primary),
                const SizedBox(width: 10),
                _badge(context, 'Attended', '${regs.where((r) => r.status == RegistrationStatus.attended).length}', AppColors.accent),
                const SizedBox(width: 10),
                _badge(context, 'Pending', '${regs.where((r) => r.status == RegistrationStatus.registered).length}', AppColors.accentOrange),
              ]),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: regs.length,
                itemBuilder: (_, i) {
                  final r = regs[i];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1))),
                    child: Row(children: [
                      CircleAvatar(
                        radius: 20, backgroundColor: AppColors.primary,
                        child: Text(r.userName.isNotEmpty ? r.userName[0] : '?',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800))),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(r.userName, style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w700)),
                        Text('${r.userDepartment} · ${r.userYear}',
                          style: TextStyle(fontSize: 11, color: Theme.of(context).textTheme.bodySmall?.color)),
                      ])),
                      _statusDot(r.status),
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

  Widget _badge(BuildContext context, String label, String count, Color color) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2))),
      child: Column(children: [
        Text(count, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: color)),
        Text(label, style: TextStyle(fontSize: 10, color: Theme.of(context).textTheme.bodySmall?.color)),
      ]),
    ),
  );

  Widget _statusDot(RegistrationStatus status) {
    final color = status == RegistrationStatus.attended
        ? AppColors.accent : AppColors.accentOrange;
    return Container(
      width: 10, height: 10,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color,
          boxShadow: [BoxShadow(color: color.withOpacity(0.4), blurRadius: 6)]));
  }
}
