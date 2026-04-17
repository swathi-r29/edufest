import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/registration_model.dart';
import '../../widgets/qr_code_widget.dart';
import '../../services/certificate_service.dart';
import '../../utils/theme.dart';
import '../../services/ticket_pdf_service.dart';

class TicketScreen extends StatelessWidget {
  final String registrationId;
  const TicketScreen({super.key, required this.registrationId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('My Ticket 🎫'),
        actions: [
          StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance.collection('registrations').doc(registrationId).snapshots(),
            builder: (context, snap) {
              if (!snap.hasData || !snap.data!.exists) return const SizedBox();
              final reg = RegistrationModel.fromFirestore(snap.data!);
              return IconButton(
                icon: const Icon(Icons.share_outlined), 
                onPressed: () => TicketPdfService.shareTicket(reg),
              );
            },
          ),
        ]),
      body: FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance
            .collection('registrations').doc(registrationId).get(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snap.hasData || !snap.data!.exists) {
            return const Center(child: Text('Ticket not found'));
          }
          final reg = RegistrationModel.fromFirestore(snap.data!);
          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(children: [
              // Success badge
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.accent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.accent.withOpacity(0.25))),
                child: const Row(children: [
                  Icon(Icons.check_circle_outline, color: AppColors.accent),
                  SizedBox(width: 10),
                  Text('Registration Confirmed!',
                    style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.w700)),
                ]),
              ),
              const SizedBox(height: 24),

              // Ticket card
              Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1))),
                child: Column(children: [
                  // Top section
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppColors.primary.withOpacity(0.15),
                            AppColors.secondary.withOpacity(0.08)]),
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(24))),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(reg.eventTitle, style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: -0.3)),
                      const SizedBox(height: 4),
                      Text(reg.userDepartment, style: TextStyle(
                          fontSize: 12, color: Theme.of(context).textTheme.bodySmall?.color)),
                      const SizedBox(height: 14),
                      Row(children: [
                        _infoCol(context, 'Name', reg.userName),
                        _infoCol(context, 'Year', reg.userYear),
                        _infoCol(context, 'Status', reg.isPaid ? 'Paid ✓' : 'Free'),
                      ]),
                    ]),
                  ),
                  // Dashed divider
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(height: 1,
                        margin: const EdgeInsets.symmetric(horizontal: 20),
                        color: Theme.of(context).dividerColor.withOpacity(0.1)),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _notch(context, isLeft: true),
                          _notch(context, isLeft: false),
                        ],
                      ),
                    ],
                  ),
                  // QR section
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(children: [
                      QrCodeWidget(data: reg.qrData, size: 180, ticketId: reg.ticketId),
                      const SizedBox(height: 12),
                      Text(reg.userName, style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text('Show this QR at the event entry',
                        style: TextStyle(fontSize: 11, color: Theme.of(context).textTheme.bodySmall?.color)),
                    ]),
                  ),
                ]),
              ),
              const SizedBox(height: 24),

              // Action buttons
              Row(children: [
                Expanded(child: OutlinedButton.icon(
                  icon: const Icon(Icons.share_outlined),
                  label: const Text('Share'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Theme.of(context).textTheme.bodySmall?.color,
                    side: BorderSide(color: Theme.of(context).dividerColor.withOpacity(0.1)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  onPressed: () => TicketPdfService.shareTicket(reg),
                )),
                const SizedBox(width: 12),
                Expanded(child: ElevatedButton.icon(
                  icon: const Icon(Icons.download_rounded),
                  label: const Text('Download'),
                  onPressed: () => TicketPdfService.printTicket(reg),
                )),
              ]),
            ]),
          );
        },
      ),
    );
  }

  Widget _infoCol(BuildContext context, String label, String value) => Expanded(
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: TextStyle(
          fontSize: 9, color: Theme.of(context).textTheme.bodySmall?.color, letterSpacing: 0.5)),
      const SizedBox(height: 2),
      Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
    ]),
  );

  Widget _notch(BuildContext context, {required bool isLeft}) => Container(
    width: 24, height: 24,
    decoration: BoxDecoration(
      color: Theme.of(context).scaffoldBackgroundColor, shape: BoxShape.circle,
      border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1))),
    transform: Matrix4.translationValues(isLeft ? -12 : 12, 0, 0),
  );
}
