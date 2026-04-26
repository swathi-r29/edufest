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
    final user = context.watch<AuthProvider>().user;
    final uid = user?.uid ?? '';

    if (uid.isEmpty) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        centerTitle: false,
        title: const Text('My Certificates',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('certificates')
            .where('userId', isEqualTo: uid)
            .orderBy('issuedAt', descending: true)
            .snapshots(),
        builder: (ctx, snap) {
          // 🛡️ OFFLINE PERSISTENCE: 
          // If we have data (even from a previous cache), show it! 
          // Only show the "Network issue" or "Loading" if we have absolutely nothing to show.
          if (snap.hasData && snap.data!.docs.isNotEmpty) {
            final docs = snap.data!.docs;
            return ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              itemCount: docs.length,
              itemBuilder: (_, i) {
                final cert = CertificateModel.fromFirestore(docs[i]);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 24),
                  child: _CertCard(cert: cert),
                );
              },
            );
          }

          if (snap.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off_rounded, color: Colors.redAccent, size: 48),
                    const SizedBox(height: 16),
                    const Text('Connection Problem', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                    const SizedBox(height: 8),
                    Text(snap.error.toString(), 
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 12)),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: () => (ctx as Element).markNeedsBuild(),
                      child: const Text('Retry Connection'),
                    ),
                  ],
                ),
              ),
            );
          }

          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snap.data?.docs ?? [];
          if (docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 140, height: 140,
                    decoration: BoxDecoration(
                      color: AppColors.accentOrange.withOpacity(0.05),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(color: AppColors.accentOrange.withOpacity(0.1), blurRadius: 40, spreadRadius: 0)
                      ]),
                    child: Center(
                      child: Text('📜', style: TextStyle(fontSize: 64, 
                          shadows: [Shadow(color: Colors.black.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4))]))),
                  ),
                  const SizedBox(height: 32),
                  const Text('No certificates yet',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 8),
                  Text('Attend events and participate to\nunlock your achievements.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Theme.of(context).textTheme.bodySmall?.color,
                      fontSize: 14, height: 1.5)),
                ],
              ),
            );
          }

          return const SizedBox.shrink();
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
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: AppColors.accentOrange.withOpacity(0.15)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 30,
            offset: const Offset(0, 15),
          )
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: Stack(
          children: [
            // Glassmorphic background accent
            Positioned(
              top: -50, right: -50,
              child: Container(
                width: 150, height: 150,
                decoration: BoxDecoration(
                  color: AppColors.accentOrange.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min, // Card height depends on content
                children: [
                  // Middle Section: Certificate Info
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.accentOrange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text('OFFICIAL CERTIFICATE',
                      style: TextStyle(
                        fontSize: 10, 
                        fontWeight: FontWeight.w900, 
                        color: AppColors.accentOrange,
                        letterSpacing: 2.5,
                      )),
                  ),
                  const SizedBox(height: 20),
                  Text(widget.cert.eventName,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.calendar_today_rounded, size: 16, color: Theme.of(context).textTheme.bodySmall?.color),
                      const SizedBox(width: 8),
                      Text(AppHelpers.formatDate(widget.cert.issuedAt),
                        style: TextStyle(
                          fontSize: 15, 
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).textTheme.bodySmall?.color,
                        )),
                    ],
                  ),
                  const SizedBox(height: 32),
                  
                  // Action Button
                  SizedBox(
                    height: 56,
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _loading ? null : _download,
                      icon: _loading 
                          ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white))
                          : const Icon(Icons.verified_user_rounded, size: 24, color: Colors.white),
                      label: Text(_loading ? 'GENERATING...' : 'VIEW CERTIFICATE', 
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: 1.2, color: Colors.white)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accentOrange,
                        foregroundColor: Colors.white,
                        elevation: 12,
                        shadowColor: AppColors.accentOrange.withOpacity(0.4),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
