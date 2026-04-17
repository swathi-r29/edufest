import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../utils/helpers.dart';
import '../../utils/theme.dart';

class PaymentReportsScreen extends StatelessWidget {
  const PaymentReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Payment Reports 💰'),
        actions: [
          IconButton(icon: const Icon(Icons.download_rounded), onPressed: () {}),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('payments')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (ctx, snap) {
          final payments = snap.data?.docs ?? [];

          // Compute totals
          double totalRevenue = 0;
          int successCount = 0;
          int refundCount  = 0;
          for (final p in payments) {
            final d = p.data() as Map<String, dynamic>;
            final amt = (d['amount'] ?? 0).toDouble();
            final st  = d['status'] ?? '';
            if (st == 'success')  { totalRevenue += amt; successCount++; }
            if (st == 'refunded') refundCount++;
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

              // Revenue hero card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [
                    AppColors.primary.withOpacity(0.2),
                    AppColors.accent.withOpacity(0.08)]),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.primary.withOpacity(0.25))),
                child: Column(children: [
                  Text('TOTAL REVENUE', style: TextStyle(
                      fontSize: 10, color: Theme.of(context).textTheme.bodySmall?.color,
                      fontWeight: FontWeight.w700, letterSpacing: 2)),
                  const SizedBox(height: 8),
                  ShaderMask(
                    shaderCallback: (b) => const LinearGradient(
                      colors: [AppColors.accent, AppColors.primary]).createShader(b),
                    child: Text('₹${(totalRevenue / 100000).toStringAsFixed(1)}L',
                      style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w900,
                          color: Colors.white)),
                  ),
                  const SizedBox(height: 16),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _heroStat(context, '$successCount', 'Transactions', AppColors.accent),
                      _heroStat(
                        context,
                        totalRevenue > 0 && successCount > 0
                            ? '₹${(totalRevenue / successCount).toStringAsFixed(0)}'
                            : '₹0',
                        'Avg. Value', AppColors.accentOrange),
                      _heroStat(context, '$refundCount', 'Refunds', AppColors.secondary),
                    ]),
                ]),
              ),
              const SizedBox(height: 24),

              // Donut-style summary
              Row(children: [
                _summaryPill(context, 'Cash', '0%', AppColors.accent),
                const SizedBox(width: 10),
                _summaryPill(context, 'UPI',  '68%', AppColors.primary),
                const SizedBox(width: 10),
                _summaryPill(context, 'Card', '32%', AppColors.secondary),
              ]),
              const SizedBox(height: 24),

              const Text('Recent Transactions',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),

              if (payments.isEmpty)
                Center(
                  child: Text('No transactions yet',
                    style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color)))
              else
                ...payments.take(30).map((doc) {
                  final d = doc.data() as Map<String, dynamic>;
                  return _TxnRow(data: d);
                }),
            ]),
          );
        },
      ),
    );
  }

  Widget _heroStat(BuildContext context, String val, String label, Color color) => Column(children: [
    Text(val, style: TextStyle(
        fontSize: 18, fontWeight: FontWeight.w900, color: color)),
    Text(label, style: TextStyle(
        fontSize: 10, color: Theme.of(context).textTheme.bodySmall?.color)),
  ]);

  Widget _summaryPill(BuildContext context, String label, String pct, Color color) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.25))),
      child: Column(children: [
        Text(pct, style: TextStyle(
            fontSize: 16, fontWeight: FontWeight.w900, color: color)),
        Text(label, style: TextStyle(
            fontSize: 10, color: Theme.of(context).textTheme.bodySmall?.color)),
      ]),
    ),
  );
}

class _TxnRow extends StatelessWidget {
  final Map<String, dynamic> data;
  const _TxnRow({required this.data});

  @override
  Widget build(BuildContext context) {
    final status = data['status'] ?? 'pending';
    final amount = (data['amount'] ?? 0).toDouble();
    final isRefund = status == 'refunded';
    final color = isRefund ? Theme.of(context).colorScheme.error : Theme.of(context).colorScheme.primary;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1))),
      child: Row(children: [
        Container(width: 38, height: 38,
          decoration: BoxDecoration(
            color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
          child: Icon(isRefund ? Icons.undo_rounded : Icons.credit_card_rounded,
              color: color, size: 18)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(data['userId'] ?? 'Unknown User', style: const TextStyle(
              fontSize: 12, fontWeight: FontWeight.w700), maxLines: 1,
              overflow: TextOverflow.ellipsis),
          Text('${data['gateway'] ?? 'razorpay'} · ${status.toUpperCase()}',
            style: TextStyle(fontSize: 10, color: Theme.of(context).textTheme.bodySmall?.color)),
        ])),
        Text('${isRefund ? '-' : '+'}₹${amount.toInt()}',
          style: TextStyle(
              fontSize: 14, fontWeight: FontWeight.w900, color: color)),
      ]),
    );
  }
}
