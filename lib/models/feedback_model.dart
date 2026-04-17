import 'package:cloud_firestore/cloud_firestore.dart';

class FeedbackModel {
  final String id;
  final String userId;
  final String userName;
  final String eventId;
  final String eventName;
  final double overallRating;
  final double organizationRating;
  final double contentRating;
  final double venueRating;
  final double speakerRating;
  final String? comment;
  final DateTime submittedAt;

  const FeedbackModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.eventId,
    required this.eventName,
    required this.overallRating,
    this.organizationRating = 0,
    this.contentRating = 0,
    this.venueRating = 0,
    this.speakerRating = 0,
    this.comment,
    required this.submittedAt,
  });

  factory FeedbackModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return FeedbackModel(
      id: doc.id,
      userId: d['userId'] ?? '',
      userName: d['userName'] ?? '',
      eventId: d['eventId'] ?? '',
      eventName: d['eventName'] ?? '',
      overallRating: (d['overallRating'] ?? 0).toDouble(),
      organizationRating: (d['organizationRating'] ?? 0).toDouble(),
      contentRating: (d['contentRating'] ?? 0).toDouble(),
      venueRating: (d['venueRating'] ?? 0).toDouble(),
      speakerRating: (d['speakerRating'] ?? 0).toDouble(),
      comment: d['comment'],
      submittedAt: (d['submittedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'userId': userId, 'userName': userName,
    'eventId': eventId, 'eventName': eventName,
    'overallRating': overallRating, 'organizationRating': organizationRating,
    'contentRating': contentRating, 'venueRating': venueRating,
    'speakerRating': speakerRating, 'comment': comment,
    'submittedAt': Timestamp.fromDate(submittedAt),
  };
}
