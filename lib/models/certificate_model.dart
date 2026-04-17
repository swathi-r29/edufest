import 'package:cloud_firestore/cloud_firestore.dart';

class CertificateModel {
  final String id;
  final String userId;
  final String userName;
  final String eventId;
  final String eventName;
  final String organizerName;
  final DateTime eventDate;
  final String? pdfUrl;
  final DateTime issuedAt;

  const CertificateModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.eventId,
    required this.eventName,
    required this.organizerName,
    required this.eventDate,
    this.pdfUrl,
    required this.issuedAt,
  });

  factory CertificateModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return CertificateModel(
      id: doc.id,
      userId: d['userId'] ?? '',
      userName: d['userName'] ?? '',
      eventId: d['eventId'] ?? '',
      eventName: d['eventName'] ?? '',
      organizerName: d['organizerName'] ?? '',
      eventDate: (d['eventDate'] as Timestamp).toDate(),
      pdfUrl: d['pdfUrl'],
      issuedAt: (d['issuedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'userId': userId, 'userName': userName,
    'eventId': eventId, 'eventName': eventName,
    'organizerName': organizerName,
    'eventDate': Timestamp.fromDate(eventDate),
    'pdfUrl': pdfUrl,
    'issuedAt': Timestamp.fromDate(issuedAt),
  };
}
