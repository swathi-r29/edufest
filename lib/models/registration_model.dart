import 'package:cloud_firestore/cloud_firestore.dart';

enum RegistrationStatus { registered, attended, cancelled }

class RegistrationModel {
  final String id;
  final String userId;
  final String userName;
  final String userEmail;
  final String userPhone;
  final String userDepartment;
  final String userYear;
  final String eventId;
  final String eventTitle;
  final String ticketId;
  final String qrData;
  final RegistrationStatus status;
  final bool isPaid;
  final String? transactionId;
  final DateTime registeredAt;

  const RegistrationModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userEmail,
    required this.userPhone,
    required this.userDepartment,
    required this.userYear,
    required this.eventId,
    required this.eventTitle,
    required this.ticketId,
    required this.qrData,
    required this.status,
    required this.isPaid,
    this.transactionId,
    required this.registeredAt,
  });

  RegistrationModel copyWith({
    String? id,
    String? userId,
    String? userName,
    String? userEmail,
    String? userPhone,
    String? userDepartment,
    String? userYear,
    String? eventId,
    String? eventTitle,
    String? ticketId,
    String? qrData,
    RegistrationStatus? status,
    bool? isPaid,
    String? transactionId,
    DateTime? registeredAt,
  }) =>
      RegistrationModel(
        id: id ?? this.id,
        userId: userId ?? this.userId,
        userName: userName ?? this.userName,
        userEmail: userEmail ?? this.userEmail,
        userPhone: userPhone ?? this.userPhone,
        userDepartment: userDepartment ?? this.userDepartment,
        userYear: userYear ?? this.userYear,
        eventId: eventId ?? this.eventId,
        eventTitle: eventTitle ?? this.eventTitle,
        ticketId: ticketId ?? this.ticketId,
        qrData: qrData ?? this.qrData,
        status: status ?? this.status,
        isPaid: isPaid ?? this.isPaid,
        transactionId: transactionId ?? this.transactionId,
        registeredAt: registeredAt ?? this.registeredAt,
      );

  factory RegistrationModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return RegistrationModel(
      id: doc.id,
      userId: d['userId'] ?? '',
      userName: d['userName'] ?? '',
      userEmail: d['userEmail'] ?? '',
      userPhone: d['userPhone'] ?? '',
      userDepartment: d['userDepartment'] ?? '',
      userYear: d['userYear'] ?? '',
      eventId: d['eventId'] ?? '',
      eventTitle: d['eventTitle'] ?? '',
      ticketId: d['ticketId'] ?? '',
      qrData: d['qrData'] ?? '',
      status: RegistrationStatus.values.firstWhere(
        (s) => s.name == d['status'], orElse: () => RegistrationStatus.registered),
      isPaid: d['isPaid'] ?? false,
      transactionId: d['transactionId'],
      registeredAt: (d['registeredAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'userId': userId, 'userName': userName, 'userEmail': userEmail,
    'userPhone': userPhone, 'userDepartment': userDepartment, 'userYear': userYear,
    'eventId': eventId, 'eventTitle': eventTitle, 'ticketId': ticketId,
    'qrData': qrData, 'status': status.name, 'isPaid': isPaid,
    'transactionId': transactionId,
    'registeredAt': Timestamp.fromDate(registeredAt),
  };
}
