import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import '../../providers/auth_provider.dart';
import '../../models/event_model.dart';
import '../../models/payment_model.dart';
import '../../services/payment_service.dart';
import '../../utils/helpers.dart';
import '../../utils/theme.dart';

class PaymentScreen extends StatefulWidget {
  final String registrationId;
  final dynamic extra; // EventModel
  const PaymentScreen({super.key, required this.registrationId, this.extra});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final PaymentService _paymentService = PaymentService();
  int _selectedMethod = 0; // 0=UPI, 1=Card, 2=Netbanking

  @override
  void initState() {
    super.initState();
    _paymentService.init(
      onSuccess: _onSuccess,
      onFailure: _onFailure,
    );
  }

  void _onSuccess(PaymentSuccessResponse response) {
    if (!mounted) return;
    context.go('/student/payment-success',
        extra: {'registrationId': widget.registrationId, 'txnId': response.paymentId});
  }

  void _onFailure(PaymentFailureResponse response) {
    if (!mounted) return;
    AppHelpers.showSnackBar(context, 'Payment failed: ${response.message}', isError: true);
  }

  void _pay() {
    final event = widget.extra as EventModel?;
    final user  = context.read<AuthProvider>().user!;
    _paymentService.openPayment(
      amount:     event?.fee ?? 0,
      eventName:  event?.title ?? '',
      userName:   user.name,
      userEmail:  user.email,
      userPhone:  user.phone,
      orderId:    widget.registrationId,
    );
  }

  @override
  void dispose() { _paymentService.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final event = widget.extra as EventModel?;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('Payment')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Amount card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Theme.of(context).colorScheme.surface, Theme.of(context).colorScheme.surface.withOpacity(0.8)]),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1))),
            child: Column(children: [
              const Text('Amount Due', style: TextStyle(
                  fontSize: 12, color: AppColors.textDim, letterSpacing: 1)),
              const SizedBox(height: 8),
              Text(AppHelpers.formatCurrency(event?.fee ?? 0),
                style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w900,
                    color: AppColors.accentOrange)),
              const SizedBox(height: 4),
              Text(event?.title ?? '', textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Theme.of(context).textTheme.bodySmall?.color)),
            ]),
          ),
          const SizedBox(height: 28),

          const Text('Payment Method', style: TextStyle(
              fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),

          // Method cards
          ...[
            {'icon': '📲', 'title': 'UPI', 'sub': 'GPay, PhonePe, Paytm'},
            {'icon': '💳', 'title': 'Credit / Debit Card', 'sub': 'Visa, Mastercard, RuPay'},
            {'icon': '🏦', 'title': 'Net Banking', 'sub': 'All major banks supported'},
          ].asMap().entries.map((e) => GestureDetector(
            onTap: () => setState(() => _selectedMethod = e.key),
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _selectedMethod == e.key
                    ? AppColors.primary.withOpacity(0.08) : Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _selectedMethod == e.key ? AppColors.primary : Theme.of(context).dividerColor.withOpacity(0.1),
                  width: _selectedMethod == e.key ? 1.5 : 1)),
              child: Row(children: [
                Text(e.value['icon']!, style: const TextStyle(fontSize: 24)),
                const SizedBox(width: 14),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(e.value['title']!, style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700)),
                    Text(e.value['sub']!, style: TextStyle(
                        fontSize: 11, color: Theme.of(context).textTheme.bodySmall?.color)),
                  ],
                )),
                Icon(_selectedMethod == e.key
                    ? Icons.radio_button_checked : Icons.radio_button_off,
                    color: _selectedMethod == e.key ? AppColors.primary : AppColors.textDim),
              ]),
            ),
          )),
          const SizedBox(height: 24),

          // Secure badge
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary.withOpacity(0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Theme.of(context).colorScheme.primary.withOpacity(0.2))),
            child: Row(children: [
              Icon(Icons.lock_rounded, color: Theme.of(context).colorScheme.primary, size: 16),
              const SizedBox(width: 8),
              Text('Secured by Razorpay · 256-bit encryption',
                style: TextStyle(fontSize: 11, color: Theme.of(context).textTheme.bodySmall?.color)),
            ]),
          ),
          const SizedBox(height: 24),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.payment_rounded),
              label: Text('Pay ${AppHelpers.formatCurrency(event?.fee ?? 0)} Now'),
              onPressed: _pay,
            ),
          ),
        ]),
      ),
    );
  }
}
