import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/certificate_model.dart';
import '../../services/certificate_service.dart';
import '../../utils/helpers.dart';
import '../../utils/theme.dart';

class CertificateScreen extends StatelessWidget {
  const CertificateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = context.watch<AuthProvider>().user?.uid ?? '';

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('My Certificates 📜')),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('certificates')
            .where('userId', isEqualTo: uid)
            .orderBy('issuedAt', descending: true)
            .snapshots(),
        builder: (ctx, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snap.data?.docs ?? [];
          if (docs.isEmpty) {
            return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('📜', style: TextStyle(fontSize: 56)),
              const SizedBox(height: 12),
              Text('No certificates yet',
                style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 16,
                    fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Text('Attend events to earn certificates!',
                style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 13)),
            ]));
          }

          return GridView.builder(
            padding: const EdgeInsets.all(20),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12,
              childAspectRatio: 0.75),
            itemCount: docs.length,
            itemBuilder: (_, i) {
              final cert = CertificateModel.fromFirestore(docs[i]);
              return _CertCard(cert: cert);
            },
          );
        },
      ),
    );
  }
}

class _CertCard extends StatefulWidget {
  final CertificateModel cert;
  const _CertCard({required this.cert});

  @override
  State<_CertCard> createState() => _CertCardState();
}

class _CertCardState extends State<_CertCard> {
  bool _loading = false;

  Future<void> _download() async {
    setState(() => _loading = true);
    try {
      final svc   = CertificateService();
      final bytes = await svc.generateCertificate(widget.cert);
      await svc.shareCertificate(bytes, widget.cert.userName);
    } catch (e) {
      if (mounted) AppHelpers.showSnackBar(context, e.toString(), isError: true);
    }
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.accentOrange.withOpacity(0.3))),
      child: Column(children: [
        // Certificate preview area
        Expanded(
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft, end: Alignment.bottomRight,
                colors: [
                  AppColors.primary.withOpacity(0.15),
                  AppColors.accentOrange.withOpacity(0.1)]),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
              border: Border.all(color: AppColors.accentOrange.withOpacity(0.2))),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center, children: [
              const Text('🏅', style: TextStyle(fontSize: 36)),
              const SizedBox(height: 6),
              const Text('CERTIFICATE', style: TextStyle(
                  fontSize: 8, fontWeight: FontWeight.w900,
                  color: AppColors.accentOrange, letterSpacing: 2)),
              const SizedBox(height: 2),
              const Text('OF PARTICIPATION', style: TextStyle(
                  fontSize: 7, color: Colors.white70, letterSpacing: 1)),
            ]),
          ),
        ),

        // Info
        Padding(
          padding: const EdgeInsets.all(10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.cert.eventName,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
              maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 2),
            Text(AppHelpers.formatDate(widget.cert.issuedAt),
              style: TextStyle(fontSize: 9, color: Theme.of(context).textTheme.bodySmall?.color)),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _loading ? null : _download,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accentOrange,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10))),
                child: _loading
                    ? const SizedBox(width: 14, height: 14,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Text('⬇️ Download',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}
