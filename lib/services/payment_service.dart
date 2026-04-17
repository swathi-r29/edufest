import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/payment_model.dart';

class PaymentService {
  static const String _razorpayKey = 'YOUR_RAZORPAY_KEY_HERE';
  final Razorpay _razorpay = Razorpay();
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Function(PaymentSuccessResponse)? onSuccess;
  Function(PaymentFailureResponse)? onFailure;

  void init({
    required Function(PaymentSuccessResponse) onSuccess,
    required Function(PaymentFailureResponse) onFailure,
  }) {
    this.onSuccess = onSuccess;
    this.onFailure = onFailure;
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handleSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handleError);
  }

  void openPayment({
    required double amount,
    required String eventName,
    required String userName,
    required String userEmail,
    required String userPhone,
    required String orderId,
  }) {
    final options = {
      'key': _razorpayKey,
      'amount': (amount * 100).toInt(),
      'currency': 'INR',
      'name': 'EduFest',
      'description': 'Registration: $eventName',
      'order_id': orderId,
      'prefill': {
        'name': userName,
        'email': userEmail,
        'contact': userPhone,
      },
      'theme': {'color': '#6C63FF'},
      'send_sms_hash': true,
    };
    _razorpay.open(options);
  }

  void _handleSuccess(PaymentSuccessResponse response) => onSuccess?.call(response);
  void _handleError(PaymentFailureResponse response) => onFailure?.call(response);

  Future<void> savePayment(PaymentModel payment) =>
      _db.collection('payments').add(payment.toFirestore());

  Future<List<PaymentModel>> getAllPayments() async {
    final snap = await _db.collection('payments')
        .orderBy('createdAt', descending: true).get();
    return snap.docs.map(PaymentModel.fromFirestore).toList();
  }

  void dispose() => _razorpay.clear();
}
