import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../utils/theme.dart';

class PaymentSuccessScreen extends StatelessWidget {
  final dynamic extra;
  const PaymentSuccessScreen({super.key, this.extra});

  @override
  Widget build(BuildContext context) {
    final data = extra as Map<String, dynamic>?;
    final registrationId = data?['registrationId'] ?? '';
    final txnId = data?['txnId'] ?? '';

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Animated checkmark
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 800),
                curve: Curves.elasticOut,
                builder: (_, v, child) => Transform.scale(scale: v, child: child),
                child: Container(
                  width: 100, height: 100,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.accent, Color(0xFF38F9D7)]),
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(
                      color: AppColors.accent.withOpacity(0.4),
                      blurRadius: 30, offset: const Offset(0, 12))]),
                  child: const Icon(Icons.check_rounded, color: Colors.white, size: 50),
                ),
              ),
              const SizedBox(height: 32),
              const Text('Payment Successful! 🎉',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: -0.5),
                textAlign: TextAlign.center),
              const SizedBox(height: 12),
              Text('Your registration is confirmed.\nCheck your QR ticket below.',
                style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 14, height: 1.6),
                textAlign: TextAlign.center),
              const SizedBox(height: 24),
              if (txnId.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1))),
                  child: Text('Txn ID: $txnId',
                    style: TextStyle(fontSize: 12, color: Theme.of(context).textTheme.bodySmall?.color,
                        fontWeight: FontWeight.w600, letterSpacing: 1)),
                ),
              const SizedBox(height: 48),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.qr_code_2_rounded),
                  label: const Text('View QR Ticket'),
                  onPressed: () => context.go('/student/ticket/$registrationId'),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Theme.of(context).textTheme.bodySmall?.color,
                    side: BorderSide(color: Theme.of(context).dividerColor.withOpacity(0.1)),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                  onPressed: () => context.go('/student'),
                  child: const Text('Back to Home'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
