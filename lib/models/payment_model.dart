import 'package:cloud_firestore/cloud_firestore.dart';

enum PaymentStatus { pending, success, failed, refunded }
enum PaymentGateway { razorpay, stripe }
enum PaymentMethod { upi, card, netbanking, wallet }

class PaymentModel {
  final String id;
  final String userId;
  final String eventId;
  final String registrationId;
  final double amount;
  final String currency;
  final PaymentGateway gateway;
  final PaymentMethod? method;
  final PaymentStatus status;
  final String? gatewayOrderId;
  final String? gatewayPaymentId;
  final String? gatewaySignature;
  final DateTime createdAt;

  const PaymentModel({
    required this.id,
    required this.userId,
    required this.eventId,
    required this.registrationId,
    required this.amount,
    this.currency = 'INR',
    required this.gateway,
    this.method,
    required this.status,
    this.gatewayOrderId,
    this.gatewayPaymentId,
    this.gatewaySignature,
    required this.createdAt,
  });

  factory PaymentModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return PaymentModel(
      id: doc.id,
      userId: d['userId'] ?? '',
      eventId: d['eventId'] ?? '',
      registrationId: d['registrationId'] ?? '',
      amount: (d['amount'] ?? 0).toDouble(),
      currency: d['currency'] ?? 'INR',
      gateway: PaymentGateway.values.firstWhere(
        (g) => g.name == d['gateway'], orElse: () => PaymentGateway.razorpay),
      status: PaymentStatus.values.firstWhere(
        (s) => s.name == d['status'], orElse: () => PaymentStatus.pending),
      gatewayOrderId: d['gatewayOrderId'],
      gatewayPaymentId: d['gatewayPaymentId'],
      gatewaySignature: d['gatewaySignature'],
      createdAt: (d['createdAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'userId': userId, 'eventId': eventId, 'registrationId': registrationId,
    'amount': amount, 'currency': currency, 'gateway': gateway.name,
    'method': method?.name, 'status': status.name,
    'gatewayOrderId': gatewayOrderId, 'gatewayPaymentId': gatewayPaymentId,
    'gatewaySignature': gatewaySignature,
    'createdAt': Timestamp.fromDate(createdAt),
  };
}
