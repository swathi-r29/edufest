import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/registration_model.dart';
import '../../utils/helpers.dart';
import '../../utils/theme.dart';

class PaymentHistoryScreen extends StatelessWidget {
  const PaymentHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = context.watch<AuthProvider>().user?.uid ?? '';

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('Payment History')),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('registrations')
            .where('userId', isEqualTo: uid)
            .where('isPaid', isEqualTo: true)
            .orderBy('registeredAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('💸', style: TextStyle(fontSize: 64)),
              const SizedBox(height: 16),
              const Text('No payments yet', 
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text('Your successful transactions will appear here.', 
                style: TextStyle(color: AppColors.textDim, fontSize: 13)),
            ]));
          }

          return ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: docs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final reg = RegistrationModel.fromFirestore(docs[index]);
              return _PaymentCard(reg: reg);
            },
          );
        },
      ),
    );
  }
}

class _PaymentCard extends StatelessWidget {
  final RegistrationModel reg;
  const _PaymentCard({required this.reg});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.05)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10, offset: const Offset(0, 4))
        ],
      ),
      child: Row(children: [
        Container(
          width: 48, height: 48,
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12)),
          child: const Icon(Icons.receipt_long_rounded, color: AppColors.primary),
        ),
        const SizedBox(width: 16),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(reg.eventTitle, 
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
            maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          Text(AppHelpers.formatDate(reg.registeredAt), 
            style: TextStyle(fontSize: 11, color: AppColors.textDim)),
          const SizedBox(height: 4),
          Text('ID: ${reg.transactionId ?? "N/A"}', 
            style: TextStyle(fontSize: 9, fontFeatures: const [FontFeature.tabularFigures()], color: AppColors.textDim.withOpacity(0.7))),
        ])),
        Text('FREE', // In this app, fee might be 0 if not specified, or we can fetch fee from event.
            // For now, let's show "Paid" status if isPaid is true.
            style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.accent, fontSize: 14)),
      ]),
    );
  }
}
